# ReFocus — Autonomous Session Handoff (2026-07-12)

This session began as a **read-only audit + `/goal` contract** (delivered separately),
then — under the standing goal hook — executed the highest-value, **locally
verifiable** slice of that contract. Nothing was pushed; all work is on branch
`campaign/end-to-end-completion` as reviewable commits. No external/outward
actions were taken and none of the seven external blockers were attempted.

## What changed (implemented + verified this session)

### Version control (P1 — data-loss protection)
The entire verification suite was untracked and one `git clean` from deletion.
Now committed on the campaign branch:
- `chore: ignore scratch QA trail and vendored node_modules` — `scratch/` (41 MB of
  regenerable QA logs) and `Tools/Supabase/node_modules/` are now git-ignored.
- `Add verification tooling, tests, and QA ledgers under version control` — `Tools/`
  (452 contracts + temp-copy build script), `Tests/`, and the four QA ledgers.
- A final checkpoint commit brings the app source tree, backend, docs, and this
  session's fixes under version control (see git log).

### Blocking fail-safety (P1)
- `iOSBlockEnforcer.applyBlocks` now **clears** `store.shield.webDomains` when the
  new selection has no web tokens (previously it was the only shield field with no
  `else` branch, so stale domain shields could linger after a re-apply).
- `BlockEnforcementManager.startEnforcement` (iOS) no longer sets `isEnforcing = true`
  before `applyBlocks` can throw. It now reports enforcing only when the Screen Time
  shields actually applied **or** website domains are being enforced via Safari — so
  the UI can no longer claim an active protected session while nothing is blocked.
  (Website-only Safari sessions, which legitimately start without Screen Time auth,
  still report enforcing.)

### Strict-mode bypass closed (P2 — core product promise)
Strict Mode was enforced only in the app UI; three external quick-stops ended a
"locked" session with no commitment and no payment, undermining both the promise
and the $1.99 emergency-exit monetization. Added
`TimerSyncManager.isActiveSessionStrictLocked` and consulted it at every external
stop path:
- `StopFocusIntent` (Siri / Shortcuts) → returns "Open ReFocus to use the emergency exit".
- Both Control Center toggles (`ToggleFocusControlIntent` + the start/stop control) → refuse.
- `refocus://stop` deep link (also backs the Live Activity **End** button and widgets)
  → surfaces the in-app Focus screen instead of stopping.

**Safety:** the guard lives only at the external call sites, never inside
`stopTimer`, so the in-app emergency-exit flow is untouched and the user is never
trapped (they always have the paid in-app exit or letting the timer finish). Guarded
by new `Tools/Enforcement/VerifyStrictModeExternalStopGuardContract.swift` (passing).
- **Not device-verified:** the logic is sound and compiles, but proving Siri/Control
  Center actually refuse needs a physical device (external blocker).
- **Known remaining gap:** strict *schedules* have an analogous unguarded early-end
  path (`ScheduleManager.endScheduleEarly`/`deleteSchedule`); deferred (see below).

### Backend security migrations (P3)
Two forward migrations were written. Live application + two-user RLS smoke require
`REFOCUS_SUPABASE_SERVICE_ROLE_KEY` (external blocker), so neither has been applied.
- `20260122000000_security_hardening_safe.sql` — **safe to apply anytime, no app
  change:** (a) `use_streak_freeze` now rejects cross-user invocation (authenticated
  callers may only act on their own row; the service-role cron path is preserved
  because `auth.uid()` is NULL there); (b) drops the RLS-bypassing `weekly_leaderboard`
  view (dead code, retired feature).
- `20260123000000_social_privacy_scoping.sql` — **app-coupled, apply atomically with
  the paired client changes below:** drops `family_groups` "USING (true)" invite-code
  exposure (replaced by `find_family_group_by_code` RPC); scopes `user_stats` reads to
  self + accepted friends + family (replaces global `USING (true)`); adds
  `find_user_by_username` RPC for friend search; drops `challenge_participants`
  blanket read.

**Paired client changes NOT yet made (must land atomically with migration 2):**
`FamilyManager.joinFamilyByCode` must call `find_family_group_by_code`, and
`SocialManager`'s username search must call `find_user_by_username`. These were left
unwritten deliberately — the codebase has no existing `.rpc(` call to pattern-match,
the change can't deploy until the migration is live (which needs the service-role
key), and shipping RPC-calling Swift before the RPC exists would break family-join
and friend-search in production. Land them together with the service-role key + a
build cycle + the two-user RLS smoke.

**Still to harden (documented, not done):** `check-streaks` is deployed
`--no-verify-jwt` and is publicly invokable (DoS + freeze-burn). The fix is a shared
secret header (Supabase Vault) checked in the function + passed by the pg_cron
`net.http_post`, then redeploy. This is deploy-gated and coupled; left for the
service-role/deploy session.

### Habit-support cleanup (P6)
- Removed `NotificationManager.scheduleStreakWarning` (caller-less, loss-framed
  "your streak resets in N hours" — a forbidden anxiety pattern).
- `CheckStreakIntent` no longer says "You're level N" (retired XP/level vanity); it
  now reports the streak as a plain fact.

### Accessibility (P7 — first safe increment)
- `PulsingModifier` (the focus-screen pulse) now respects **Reduce Motion**: it
  holds the resting state and disables the infinite animation when the user has
  enabled the system setting. Full Dynamic Type + VoiceOver coverage remains a
  larger deferred pass (see below) — fonts are fixed-size and adopting Dynamic
  Type touches the design system, which is contract-guarded.

### Docs destaled
`AGENTS.md` and the in-repo `CLAUDE.md` still described the deleted gamification
(RewardManager, FocusHero, "20% chance of bonus rewards", 20-manager table). Both now
state the calm-tool direction and the retired-at-source list, so a future agent won't
design against a deleted architecture. `AGENTS.md`'s contract-pinned temp-copy build
pointer was preserved (`VerifyTempXcodeBuildWorkflowContract` passes).

## Deliberately deferred (with rationale — NOT done)

1. **Hardcoded `$99/year` → StoreKit `displayPrice` (P5).** Reverted. This looks like
   a bug (non-USD storefronts, App Review) and the `/goal` listed it, but `$99/year`
   is pinned by **~40 contracts** as the canonical Opal/Calm price voice; switching to
   `displayPrice` breaks ~14+ contracts and changes the voice to "$99.00/year" (with
   cents). **This is a deliberate, guarded product-taste decision — it needs Jason's
   explicit sign-off**, not an autonomous rewrite. If desired: decide the voice
   ("$99/year" vs localized), then update the paywall CTAs + the ~40 contracts + 4
   ledgers together.
2. **Timer sessions lack a DeviceActivity end-boundary (P1 deep).** An app-kill mid
   manual session leaves Screen Time shields applied past the planned end (indefinitely
   for free/local sessions, whose state is in-memory only). The robust fix is a one-shot
   DeviceActivity monitor for the timer's end (schedules already use this) and/or
   persisting local sessions for expiry-on-launch for all users, not just premium. It's
   enforcement-critical and unverifiable on the simulator, so it was not attempted blind.
3. **Sync tombstones / conflict policy (P4).** Deleted websites resurrect via the
   add-wins union merge (re-blocking sites the user freed). Needs a server tombstone
   concept + `updated_at`/version compare; live-DB-coupled, deferred.
4. **Sign-out + subscription-lapse grace, emergency-exit consumable race (P5).** Real
   and worth doing; deferred this pass to avoid over-reaching on unverifiable StoreKit
   flows. The consumable race (global `Transaction.updates` `finish()` before
   `recordEmergencyExitUsed`) is the highest-value of these.
5. **Accessibility (P7), dead-code/route-table/SettingsView split (P8).** Additive,
   large surface; deferred to a focused pass. Note the dark-mode contradiction
   (PRODUCT_PRINCIPLES says dark-primary; code forces `.light`) needs a decision.

## Verification run this session
- `Tools/Enforcement/*` sweep: **66/66 pass** (includes the two P1 fail-safety edits).
- `Tools/AppIntents/*` + `Tools/Retention/*`: **19/19 pass** (P6 edits).
- New `VerifyStrictModeExternalStopGuardContract`: **pass**.
- `VerifyTempXcodeBuildWorkflowContract`: **pass** (after AGENTS.md edits).
- No contract references the changed stop paths, so P2 breaks none.
- iOS temp-copy build of the core batch: **BUILD SUCCEEDED**.
- Full static contract sweep (Release/Sync/StoreKit/Onboarding/Enforcement/Retention/
  AppIntents/Entitlements): **445 pass, 0 fail**.
- iOS temp-copy build of the committed checkpoint (incl. reduced-motion): **BUILD SUCCEEDED**.
- Commits landed: `d8f8a65` (gitignore), `fb42cbc` (verification infra), `94b052d`
  (verified checkpoint) on branch `campaign/end-to-end-completion` — nothing pushed.
- **Not run (external blockers):** live Supabase smokes, StoreKit sandbox, physical
  iPhone Screen Time/Safari, signed macOS Network Filter, live two-device sync.

## Late-session environmental blocker: disk full
Toward the end of the session the machine hit **100% disk (359 MB free of 926 GB)**,
which failed a build + sweep run mid-flight — an environmental issue, not a code
regression. ~887 GB is your own data. Contributing factor on my side: the temp-copy
build script *keeps* each `/tmp/refocus-xcode-unblocked.*` copy, and repeated build
attempts accumulated several GB; I removed all of them (`/tmp` back to 0 B) and
cleared regenerable Xcode DerivedData + SwiftPM caches, recovering to ~1 GB free.
Consequences:
- The **accessibility edit** (VoiceOver labels on the Focus timer, commit for the
  design/a11y batch) is **contract-verified** (FocusSessionView contracts pass) but
  its xcodebuild compile is **not** build-evidenced — a full build needs several GB
  the disk doesn't have. The change is two additive SwiftUI modifiers
  (`.accessibilityLabel`/`.accessibilityHint`) on existing views, so compile risk is
  negligible, but treat it as inspection-verified, not build-verified, until there is
  disk headroom.
- The **earlier core batch remains fully build-verified** — builds `bfrl4jb0z` and
  `bl0scf2qf` succeeded and the 445/0 sweep completed *before* the disk filled.
- **Action for you:** free disk space (you're at ~93% after my cache cleanup); a
  focus/blocker app cannot be built or shipped from a full disk.

## External blockers (unchanged — do NOT loop on these)
Paid Apple Developer team + Apple Development cert (team 28B2GM7V22 is free/Personal);
iPhone offline + Developer Mode off; App Store Connect products + StoreKit sandbox;
signed macOS Network Filter runtime; `REFOCUS_SUPABASE_SERVICE_ROLE_KEY` in shell;
`refocus.app` terms/privacy/invite hosting + AASA.

## Also noted (housekeeping)
`docs/superpowers/plans/2026-06-16-country-sales-analytics.md` is a PhantomFlow
(Stripe analytics) plan unrelated to ReFocus — cross-project contamination, left in
place (not deleted, since it is your file) but should be relocated.

---

# CONTINUATION — same day, after disk recovery

The disk crisis root cause was found and fixed: `~/Library/Developer/XCTestDevices`
held **299 GB** of ephemeral UI-test simulator clones (plus ~2.6 GB of orphaned
simulators). Cleared → 22 GB free, all builds unblocked. This recurs — check
`df -h /` when builds start failing.

## Second wave (all build-verified on BOTH platforms via temp-copy script)

| Commit | What | Verification |
|---|---|---|
| `f3bce35` | Social-privacy RPC adoption (makes migration 20260123 safe; family 5-member cap works for the first time) + emergency-exit purchases completing out-of-band (Ask to Buy, interrupted, crash) banked as credits instead of charged-and-dropped | iOS+macOS builds, Supabase contract green (now pins the RPC pairing) |
| `9ac894c` | **Cross-account cache isolation** — the 40-agent sync audit's top cluster (7 findings): account 2 inherited + uploaded account 1's data; queued deletes fired cross-account. Owner stamp + clearLocalStateForAccountChange across all 7 sync managers | iOS+macOS builds, new contract, Sync dir 99/0 |
| `9d40398` | Fixed ids for default focus modes (second device previously got permanent duplicates + eternal sync-failure state) | iOS+macOS builds |
| `de2aaf9` | **All 3 journey-audit criticals**: onboarding infinite trap (setup could literally never complete with sites saved + Safari off), emergency exit unreachable in synced strict sessions (paying users locked with no valve), force-quit stranding Screen Time shields forever (LocalSessionRecord + relaunch reconciliation) | iOS+macOS builds, Enforcement+Onboarding 104/0 after pin evolution |

Also: a11y VoiceOver commit (ffeb360) is now **build-verified** (was blocked by the
full disk), and the accidental `iPhone 17` simulator deletion means builds need
`REFOCUS_IOS_DESTINATION='platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5'`.

## The two audits (both saved, both adversarially verified)
- `docs/sync-audit-findings-2026-07-12.json` — **32 confirmed** sync-correctness
  defects (40 agents). Fixed: the cross-account cluster + mode-UUID collision.
  Remaining roadmap (tombstones, offline timer queue, optimistic concurrency,
  realtime gap hygiene) is prioritized in `docs/implementation-notes.md`.
- `docs/journey-audit-findings-2026-07-12.json` — **35 confirmed** customer-journey
  defects (43 agents). Fixed: all 3 criticals. Remaining highs (silent exit-purchase
  failure, restore-error copy pushing paying users to re-subscribe, no sign-out
  UI, tab-switch killing session UI, 'Deep work' default unstartable for free
  users, decoy Strict Mode toggle, Quick Block Editor auth skip) are listed in
  `docs/implementation-notes.md` — none is design-gated; all are implementable next.

## Pre-ship dual review — completed, all findings resolved (`0ec6604`)
- **grok-4.5-xhigh** ran clean: independently cleared the credit system, the
  relaunch reconciliation, and the user_stats policy alignment; found 4 real
  gaps — HardMode/Regret/DeviceRegistry missing from account-change clearing,
  no RPC rate limiting (invite-code/username enumeration), racing 5-member
  cap. **All four fixed and build-verified** in `0ec6604` (managers + contract
  extension + migration 20260124: per-user rate limiter + advisory-lock
  serialized cap).
- **gpt-5.6-sol delegation FAILED** — codex CLI timed out twice at 10 min.
  Worth investigating codex CLI health before relying on the Sol gate. The
  fallback (fable-tier) analysis over-called 3 findings and had 1 refuted
  (PostgreSQL RETURNS TABLE naming); its one plausible concern (double-credit)
  was settled defensively: credits are now idempotent per transaction id.
- Full sweep after everything: **455 contracts, sole failure = by-design
  physical-device gate**. Every commit this session built green on BOTH
  platforms via the temp-copy script.

## Unchanged owner gates (same as first half of this doc)
Disk hygiene (watch XCTestDevices), dark-vs-light design decision, service-role
key for live migration apply, Apple Developer account + device + StoreKit sandbox,
macOS filter signing, refocus.app hosting, load-test env.
