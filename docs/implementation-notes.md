# Implementation notes — deviations & decisions log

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
