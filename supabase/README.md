# ReFocus Supabase Deployment

The iOS and macOS apps read the hosted project configured in
`ReFocus/Core/Managers/SupabaseManager.swift`. Local schema verification can pass
while the hosted project is still empty, so always run both checks before
claiming production sync works.

## Current hosted project state

- App URL: `https://trtysmntvmxawafvedyt.supabase.co`
- Public key type: Supabase publishable key
- Live schema status on 2026-06-07: hosted migrations through
  `20260121000000_device_registry_realtime_publication.sql` are applied and
  `swift Tools/Supabase/VerifySupabaseContract.swift --live` passes with
  table-level and app-critical column-level coverage.
- Live authenticated smoke status on 2026-06-07:
  `Tools/Supabase/SmokeTestSupabaseSync.swift` passes for authenticated
  `blocked_websites`, `timer_states`, `devices` with website policy fingerprints, `focus_modes`,
  `focus_schedules`, `user_settings`, app-shaped hard-mode `focus_sessions`,
  social profile reads, and accepted friend lookup writes/reads, hard-mode XP
  stats, RLS user isolation, and cleanup.
- Live realtime smoke status on 2026-06-07:
  `Tools/Supabase/SmokeTestSupabaseRealtime.mjs` passes for authenticated
  `blocked_websites` insert delivery, `timer_states` insert/update delivery,
  `focus_modes` insert delivery, `focus_schedules` insert delivery,
  `user_settings` insert/update delivery, `user_stats` insert delivery,
  `devices` insert/update delivery with website policy fingerprints, RLS
  isolation against a second user's private website/device listener, and
  cleanup.
- Account deletion smoke status on 2026-06-07:
  `Tools/Supabase/SmokeTestAccountDeletion.mjs` passes for a temporary
  authenticated user invoking the deployed `delete-account` Edge Function,
  deleting synced rows, social/family/accountability references, challenge
  participant arrays, and the Supabase auth user.
- Edge Function status on 2026-06-07: `check-streaks` is deployed. POST returns
  aggregate-only results; GET returns `405 Method not allowed`. `delete-account`
  is deployed with JWT verification enabled and must be invoked by the signed-in
  user whose account is being deleted.

The older project ref `hmqdcnxsbtfivyrdiolm` did not resolve from this machine.

## Deploy or repair the hosted backend

Use the intended ReFocus Supabase project. If `trtysmntvmxawafvedyt` is not the
right product project, create or identify the correct one first, then update
`SupabaseManager.swift`.

```bash
supabase link --project-ref trtysmntvmxawafvedyt
supabase db push --include-all
supabase functions deploy check-streaks --project-ref trtysmntvmxawafvedyt --use-api --no-verify-jwt
supabase functions deploy delete-account --project-ref trtysmntvmxawafvedyt
```

The CLI may ask for the database password. Do not use a service-role or secret
key in app code; iOS/macOS must only ship a public anon or publishable key.

`check-streaks` is deployed with JWT verification disabled because the current
`pg_cron` migration calls it from Postgres without an auth header. Keep the
function POST-only and aggregate-only unless the cron SQL is upgraded to pass a
private authorization header.

## Required proof before saying sync works

```bash
swift Tools/Supabase/VerifySupabaseContract.swift
swift Tools/Supabase/VerifySupabaseContract.swift --live
REFOCUS_SUPABASE_SERVICE_ROLE_KEY="$(supabase projects api-keys --project-ref trtysmntvmxawafvedyt -o json | jq -r '.[] | select(.name == "service_role") | (.api_key // .key)')" swift Tools/Supabase/SmokeTestSupabaseSync.swift
REFOCUS_SUPABASE_SERVICE_ROLE_KEY="$(supabase projects api-keys --project-ref trtysmntvmxawafvedyt -o json | jq -r '.[] | select(.name == "service_role") | (.api_key // .key)')" npm --prefix Tools/Supabase run smoke:realtime
REFOCUS_SUPABASE_SERVICE_ROLE_KEY="$(supabase projects api-keys --project-ref trtysmntvmxawafvedyt -o json | jq -r '.[] | select(.name == "service_role") | (.api_key // .key)')" npm --prefix Tools/Supabase run smoke:delete-account
```

The local verifier checks that Swift table, RPC, realtime references, hard-mode
reward math, and 208 app-critical columns are covered by migrations. The live verifier checks the
hosted REST schema with the configured public key and selects required column
sets, so missing hosted columns fail before app runtime. The smoke verifier
creates temporary confirmed auth users, exercises the sync-critical tables
through authenticated REST calls, proves app-shaped focus session metadata can be
inserted, confirms focus-mode, schedule, and settings sync payloads round-trip,
confirms the hard-mode XP multiplier, verifies connected-device website policy
fingerprint columns, verifies social profile and friend lookup reads, proves RLS
isolation for private website rows, and deletes its test rows/users. The realtime
smoke verifies hosted change delivery for website, timer, mode, schedule,
settings, stats, and device registry tables that power the paid sync promise,
including device policy-fingerprint INSERT/UPDATE delivery and cross-user
device-event isolation. The delete-account smoke verifies the App Store/account-trust deletion
path against the hosted Edge Function. After these pass, run a two-device test
with a real signed in iPhone and Mac:

1. Sign in with the same account on both devices.
2. Add a website on iPhone and confirm it appears on Mac without relaunch.
3. Start a focus session on Mac and confirm timer state updates on iPhone.
4. Confirm `devices.last_seen_at`, `website_policy_domain_count`,
   `website_policy_fingerprint`, and `website_policy_updated_at` update for both
   platforms after website edits.
5. Confirm local app selections remain device-local, while website domains sync
   and the UI only turns green after both devices report the same website policy
   fingerprint.

Only after that should production website sync be marked live-proven.
