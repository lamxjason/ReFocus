# ReFocus — Mobbin-Grounded Design Audit & Direction (2026-07-12)

Reference research done live via Mobbin against the two sanctioned references
(Opal, Calm). This audit is **read-only analysis + a direction decision** — the
beautiful redesign it points to cannot be implemented well until the one gating
decision in §1 is made, because nearly every surface depends on it.

## Reference patterns observed (with sources)

**Opal — focus is a place, not a form.**
- Active session ([mobbin](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)):
  full-bleed nature/gradient background, one floating dark-glass card with the
  session name + large monospace remaining time, a scrubber timeline with
  start/end, two side-by-side pill cards (Block List · Difficulty), a bold
  gradient primary action, and a quiet red "Leave Early" beneath it.
- Home/start ([mobbin](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)):
  a glowing gem/orb centerpiece over a dark field, a "Focus" sheet of grouped
  rows (Duration · Apps Blocked · Difficulty), gradient Start button.
- Onboarding ([flow](https://mobbin.com/flows/7b6dc8e9-56e3-4db3-a898-cfdddc9b1e8a)):
  23 dark screens, one question each, big title + short subtitle, tappable option
  list, single Continue; a dedicated **privacy explainer** ("Opal does NOT see…")
  *before* the Screen Time permission prompt; notification priming framed as value.
- Paywall ([timeline](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d),
  [sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)):
  a visual **trial timeline** (Today unlock → Day 5 reminder → Day 7 charged)
  above the native App Store sheet showing "$99.99 per year, 1-week free trial",
  plus a monthly down-sell ("Not ready for a year?").

**Calm — restraint and grouped quiet rows.**
- Settings ([mobbin](https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b)):
  quiet grouped rows, leading monoline icons, right-aligned toggles/chevrons,
  hairline dividers, generous vertical rhythm.
- Streaks ([mobbin](https://mobbin.com/screens/51215ad4-ec8a-4010-adcb-63d029150abc)):
  three stat columns (Total · Longest · Current), a month calendar with the
  streak days highlighted, a shareable streak card — factual, no anxiety.

## 1. The gating decision — dark vs light (OWNER CALL)

**This must be resolved before serious visual work.** Both the sanctioned
reference (Opal) and PRODUCT_PRINCIPLES.md ("Dark mode as the primary and
possibly only appearance", line 70) point to a **dark, atmospheric** app. The
current build does the opposite: `DesignSystem.swift` is a light "Paper Mode"
(#F6F7FB) with `.preferredColorScheme(.light)` forced at 11 call sites and legacy
color tokens remapped to neutral. So today the app contradicts both its own
principle and its reference.

- **Option A — go dark (Opal-aligned, principle-aligned).** Highest ceiling for
  "orders of magnitude more beautiful": a dark field lets a focus session become
  a calm *place* (gradient/atmosphere behind a glass timer card). But it is a
  large change touching the whole design system and **many UI contracts**, and it
  reverses a deliberate, recently-shipped Paper-Mode decision.
- **Option B — keep light Paper Mode, perfect it.** Lower risk, less contract
  churn, a distinctive non-Opal identity — but it walks away from the stated
  dark-primary principle and the reference, capping the "wow".
- **Option C — support both, dark as default.** The "correct" long answer
  (respects Dynamic Type/appearance too), but the most work: every hardcoded hex
  must become semantic/asset-catalog colors, and contracts that pin `.light` and
  specific hexes must be updated.

I did **not** pick one autonomously — it reverses a shipped decision and rewrites
the design system + its contracts. Recommendation if the goal is "orders of
magnitude better and beautiful": **Option C, dark-first**, funded as its own
milestone with the contract updates budgeted in.

## 2. Prioritized surface gaps (once §1 is decided)

1. **Focus session = a place.** Today it's a functional timer screen. Adopt the
   Opal shape: atmosphere behind a single glass card (session name · big mono
   time · scrubber · Block List/Difficulty pills · gradient primary · quiet
   destructive). ReFocus already has `RichGradients`/`PremiumVisuals` (currently
   dead code) that could supply the atmosphere.
2. **Onboarding permission education.** Add a privacy explainer *before* the
   Screen Time and Network-Extension prompts ("ReFocus never sees the sites or
   apps you open"), mirroring Opal — this measurably lifts permission grant
   rates, which is the make-or-break of a blocker's activation.
3. **Paywall value + trial.** ReFocus ships **no trial** and hardcodes the price.
   Opal's trial-timeline + native-sheet pattern is a proven converter. Adding a
   free-trial intro offer is an **owner + StoreKit decision** (the product
   deliberately shipped no trial); at minimum, adopt the "what you get today →
   what happens at renewal" timeline framing on the paywall.
4. **Activity as a calm receipt.** Calm's three-column streak + calendar is the
   right restraint level; ReFocus's Activity should read as protected-time
   receipts, not a dashboard (aligns with existing principles).
5. **Settings polish.** Already close to Calm; tighten icon vocabulary and row
   rhythm once tokens are finalized.

## 3. What is safe to implement now (independent of §1)

- **Accessibility** (Dynamic Type, VoiceOver labels, Reduce Motion — Reduce
  Motion already done this session). Additive; doesn't depend on dark/light.
- **Deleting orphaned view code** (MacSocialView, RegretPreventionView,
  most of PremiumVisuals/LiquidGlassModifiers) — but check each against contracts.
- **Unifying the 4 drifted deep-link route tables** and splitting the
  7,645-line SettingsView — structural, not visual.

## Boundary
A genuinely "beautiful, Opal-caliber" ReFocus is achievable, but it is a **design
milestone gated on the dark/light decision (§1)**, not a mechanical edit — and its
implementation must move through the ~40+ UI contracts consciously. This audit
grounds and frames that decision so it can be made; it does not pre-empt it.
