# Implementation notes — deviations & decisions log

> **Housekeeping flag (not deleted, your call):**
> `docs/superpowers/plans/2026-06-16-country-sales-analytics.md` is a
> PhantomFlow (Stripe sales analytics) plan stranded in this repo by a
> plugin run — wrong project. Untracked; move or delete it.

Running log of decisions made during autonomous implementation that Jason
should be able to review (and veto) quickly. Conservative option chosen on
every forced deviation, per working protocol.

## 2026-07-12

### Emergency-exit consumable: out-of-band completions now banked as credits
- **Found:** the `Transaction.updates` listener finished consumable
  transactions without crediting them. An emergency-exit purchase completing
  outside the inline flow — Ask to Buy approval (teen accounts are a core
  Screen Time demographic), interrupted purchase, or a crash between purchase
  and `finish()` — charged $1.99 and granted nothing.
- **Decision (conservative):** bank such completions as a UserDefaults-backed
  credit (`emergencyExitCreditCount`); `purchaseEmergencyExit()` consumes a
  credit before ever charging again. No UX change in the happy path; no
  session is auto-ended later when a delayed approval arrives (judged more
  startling than helpful). Alternative considered and rejected: auto-ending
  the active strict session whenever a delayed transaction lands.
- **Veto surface:** if you'd rather refund/ignore out-of-band exits or end
  sessions retroactively, the credit logic is isolated in
  `PremiumManager.emergencyExitCredits` + `handleVerifiedTransaction`.

### Supabase contract parser: schema-qualified function names
- `VerifySupabaseContract.swift` regexes didn't recognize
  `CREATE OR REPLACE FUNCTION public.<name>` (the schema-qualified form —
  best practice for SECURITY DEFINER + fixed search_path). Fixed the two
  regexes to accept an optional `public.` prefix. Parser correctness fix,
  not a contract-decision change; the contract now validates the new
  find_family_group_by_code / find_user_by_username RPC pairing.

### Sync-correctness audit (P4): 32 confirmed findings, 2 clusters fixed today
Full adversarially-verified findings: `docs/sync-audit-findings-2026-07-12.json`
(40-agent workflow; every finding carries file:line evidence + a refutation-
resistant verdict).

**Fixed this session (build- + contract-verified):**
1. Cross-account cache isolation (7 findings' shared root cause) — commit
   with `VerifyAccountChangeCacheClearingContract`.
2. Default-mode UUID collision (permanent duplicates + eternal sync failure
   on every second device) — fixed ids; safe with 0 users, no migration.

**Remaining, in dependency order (each needs a designed change, not a patch):**
1. **Server tombstones** (3 criticals — delete resurrection): `deleted_at`
   soft-delete on blocked_websites/focus_modes/focus_schedules + planner
   changes so local-only-push excludes tombstoned rows. Schema + client.
2. **Offline queue for timer/sessions** (1 critical, 2 mediums): stops and
   completed sessions written offline currently vanish; needs a durable
   outbound queue like websites/modes already have.
3. **Optimistic concurrency** (3 highs): guard updates with
   `updated_at`-conditional writes instead of blind full-row LWW.
4. **Realtime gap hygiene** (4 mediums): subscribe-then-fetch ordering +
   refetch-on-reconnect in every manager (currently fetch-then-subscribe).
5. Assorted: created_at/last_used_at round-trip clobber, content-blocker
   reload retry, clock-skew classification, replaced-session finalization.

### Customer-journey audit (P5): 35 confirmed findings, 3 criticals fixed today
Full adversarially-verified findings: `docs/journey-audit-findings-2026-07-12.json`
(43-agent workflow across onboarding/paywall/gating/account/first-session).

**Criticals fixed this session:**
1. **Onboarding infinite trap** — sites saved + Safari off made first-run
   setup impossible to complete (final step looped to Safari step, dismiss
   disabled, force-quit re-trapped). Added the "Skip for now" escape hatch on
   the final step, honest Settings path copy
   ("Settings > Apps > Safari > Extensions." — replaces the dead App-Prefs
   deep link that always fell through to the app's own settings page), and a
   scenePhase refresh so returning from Settings is noticed.
   *Contract-evolution note:* `VerifyOnboardingOpalCalmFirstRunSimplicityContract`
   pinned the old "Turn on ReFocus in Settings." copy; updated the pin with
   the fix since the misdirection was the defect (calm intent preserved).
2. **Emergency exit unreachable in synced strict sessions** — the promised
   $1.99 safety valve keyed on `localTimerStart`, which only the local
   fallback sets; paying signed-in users were locked for the full session.
   `sessionStartTime` now bridges both transports (also fixes the wrong
   focused-time figure fed to the exit sheet).
3. **Force-quit stranded Screen Time shields forever** — countdown lived in
   view state, shields persist across process death, and stopEnforcement's
   isEnforcing guard no-oped after relaunch. New `LocalSessionRecord`
   persisted at start/cleared at stop; on appear the Focus screen resumes a
   running session or credits the finished one and sweeps the timer store
   (schedule/regret stores untouched).
   New contract: `VerifyLocalSessionRelaunchReconciliationContract`.

**Remaining highs worth the next pass:** silent emergency-exit purchase
failure, restore-error copy pushing paying users to re-subscribe, no sign-out
anywhere, tab-switch destroying local session UI, free user with 'Deep work'
default unable to start, decoy Strict Mode master toggle, Quick Block Editor
skipping Screen Time authorization. Mediums/lows in the findings file.

### Pre-ship dual review (doctrine gate) — outcome
- **gpt-5.6-sol delegation FAILED** (codex CLI timed out twice at 10 min —
  check codex CLI health). The subagent's fallback analysis produced 4
  claims: 1 refuted (PostgreSQL `RETURNS TABLE` defines output column names,
  so the claimed RPC decode mismatch cannot occur), 2 judged
  theoretical/by-design, 1 (double-credit race) judged plausible-unconfirmed.
- **grok-4.5-xhigh ran clean** and independently cleared the credit system,
  the relaunch reconciliation, and the user_stats policy alignment — while
  finding four real gaps, all fixed in the hardening commit:
  1. HardModeManager + RegretPreventionManager global UserDefaults keys
     leaked exit history / strict config / regret windows across accounts →
     both now clear on account change (contract extended).
  2. DeviceRegistryManager cleared on the account-change path too
     (was unsubscribe-only).
  3. No rate limiting on the two definer RPCs (invite-code/username
     enumeration) → migration 20260124: per-user fixed-window limiter
     (30 calls/10 min) inside both functions.
  4. Family 5-member cap trigger raced (plain COUNT, no lock) → per-group
     `pg_advisory_xact_lock` serializes joins.
- Vendor disagreement on double-credit resolved per doctrine (Claude
  decides): credits are now idempotent per transaction id regardless of
  StoreKit re-delivery semantics — the question is moot.

### Brand coherence (P8) — one queued fix, one owner question
- **Queued (post-build):** Focus filter intent title says `ReFocus`
  (FocusFilterIntents.swift:27) while every in-app header says `Re:Focus`.
  Aligning to `Re:Focus` — pure string, not contract-pinned.
- **Owner question (added to decision list):** home-screen display name is
  `ReFocus Blocker` (pbxproj `CFBundleDisplayName`). Reads like an ASO
  keyword choice, so left alone. If the brand is `Re:Focus`, the home-screen
  is the single most-seen surface — worth an explicit call.
- Honest-scale check: zero fabricated scale/user-count claims in UI copy. ✓

### Social privacy migration 20260123: client halves implemented
- `FamilyManager.joinFamilyByCode` and
  `SocialManager.sendFriendRequestByUsername` now call the definer RPCs.
  Side effect: the family "group full" check works for the first time —
  the old client-side count ran under RLS, so a non-member always counted 0
  members and the 5-member cap could never fire on join.
- Call-site audit recorded in the migration header: every remaining direct
  read of `family_groups` / `user_stats` is within the new policy scopes;
  `challenge_participants` has zero Swift call sites.
