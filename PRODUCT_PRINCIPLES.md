# ReFocus Product Principles

> **North Star:** Restore human attention, reduce compulsive app and website usage, and help people focus on meaningful work, relationships, and purpose.

> **Experience bar:** Comparable to Opal or better — not on feature count, but
> on how it looks, how little it asks, and how it feels to start and stay
> protected. Beautiful, easy, native. The whole experience, not a settings
> app with a blocker attached.
>
> **Cross-device law:** A block is one decision. If Instagram is blocked on
> iPhone, Instagram and instagram.com must be blocked on Mac. The same in
> reverse. App and site are one identity across devices. Sync is not a
> nicety; if the other device can still open it, the product failed.


## How we build (question → delete → simplify → speed → automate last)

1. **Question every requirement.** A requirement needs a person and a user outcome. “Paper first for a planner boolean,” “critic after every leftover,” “keep unmounted UI so a string contract still matches,” “three duration chips because a leftover said so,” and “a wordmark on the start screen” are dumb. The only product requirements are: pick what to block, start, it stays blocked, never claim protection the platform did not enforce.
2. **Delete.** Unused views, superseded Paper artboards, mint that is not the product, first-viewport chrome (wordmark, status chips, Now/Schedule, glass cards), ledgers that exist only to satisfy `contains()`, and process that does not change a user outcome. If we are not adding ~10% back, we did not delete enough.
3. **Simplify** only what survived deletion. One start surface: time, duration, blockers, Start. One honesty rule. One test of the shipped function. Paper that is not the current journey is deleted, not archived next to it.
4. **Accelerate** only the remaining loop. Do not go faster on leftover-rank theater.
5. **Automate last.** Do not add a gate that pins chips, glass, or dead UI. A contract that freezes a deleted design is a bug.

**Critic is not a gate.** Tests of shipped functions, a real launch, and honest non-claim are the bar. An independent critic is for a wave that changes a user-visible journey or an enforcement claim — not for leftover flags, unused `#else` paths, or contract retargets. A critic leftover that names a surface the platform never shows is discarded.

---

## Core Philosophy

ReFocus exists to give people their time back. It should feel like a **tool**, not another app competing for attention. Every feature must pass this test:

> "Does this help users focus more, or does this make them spend more time in our app?"

If the answer is the latter, it doesn't belong in ReFocus.

---

## Non-Negotiable Principles

### 1. Science-Backed, Not Engagement-Optimized

- All behavior design must align with cognitive psychology research
- **Streaks are acceptable** - research shows they increase commitment by ~60% (Duolingo studies)
- **Variable ratio rewards are NOT acceptable** - they exploit the same psychology as slot machines
- We measure success by **time NOT spent in distracting apps**, not time spent in ReFocus

### 2. Zero Dark Patterns

The following are explicitly forbidden:

- [ ] Slot machine mechanics (random rewards with varying rarity)
- [ ] Artificial scarcity ("Only 2 streak freezes left!")
- [ ] FOMO-inducing notifications
- [ ] Gamification that creates anxiety (fear of losing streaks)
- [ ] Vanity metrics (levels, XP that don't serve user goals)
- [ ] Celebrations that require dismissal before continuing

**Allowed:**
- Simple progress tracking (hours focused, sessions completed)
- Streaks (with graceful handling of missed days)
- Clear, factual notifications about schedule start/end

### 3. Intentional Friction (Only Where It Helps)

Add friction to:
- Ending a focus session early (confirmation delay)
- Disabling blocking during active session (strict mode)

Remove friction from:
- Starting a focus session (one-tap activation)
- Setting up blocking (smart defaults)
- Cross-device sync (automatic, invisible)

### 4. Calm by Default

The app should feel:
- **Invisible when working** - no popups, badges, or celebrations during focus
- **Powerful when needed** - blocking should be rock-solid
- **Effortless to use** - minimal decisions required
- **Emotionally grounding** - no anxiety, urgency, or competition

Design wording and design language use **Opal as the main reference**. Also
use Mobbin to find the best iOS apps for the surface at hand — Linear,
OpenAI, and any other app that actually wins the dimension being judged.
Calm remains useful for account, plan, settings, and quiet support rows.
Steal principles, hierarchy, and restraint. Do not copy screens. A reference
changes the system once in DESIGN.md, never one-off on a single screen.

### 5. Apple-Level Polish

- UI must feel premium, minimal, and timeless
- No visual clutter or busy interfaces
- Animations should be subtle and purposeful
- Dark mode as the primary (and possibly only) appearance
- **Paper is not a locked visual system.** Any color, type, chrome, or layout
  decoration in Paper must be questioned and re-audited against this document
  and native Apple-quality references before it ships. Journey structure in
  Paper can lead; the look does not ship just because it is on the canvas.

### 6. Recognizable Blockers

When the interface is about a selected or currently blocked target, the target's
own identity comes first. Apps should use the native app icon where the platform
exposes it, websites should use the site favicon, and Mac apps should use the
installed or stored app icon. ReFocus symbols are fallback/setup marks only.

On iPhone, Screen Time app tokens are opaque, so selected apps/categories/web
domains should render through Apple's token labels instead of fake app icons.
Before selection, keep placeholders neutral rather than pretending specific apps
were chosen.

Target icons are content, not decoration. A paywall hero, setup prompt, or status
header should use a product/state mark; the real app icon or favicon belongs in
the row that represents the selected blocker. Do not repeat the same app/site icon
in nearby helper chrome.

The launcher icon follows the same rule. It should be one clean ReFocus object on
a calm field, with no fake outer frame, badge shell, or decorative distraction
fragments competing with the mark.

### 7. One Paid Sync Story

Cross-device sync is the paid wedge, but it should not shout twice. An unpaid
screen gets one clear Mac/iPhone upgrade action in the first relevant viewport.
Detailed device-sync status, diagnostics, and handoff controls belong behind
active Premium, explicit routes, or disclosure rows.

Support controls still matter. Billing, privacy export, setup diagnostics, and
delete-account actions must stay reachable, but they should not be wrapped in a
second sales card that repeats the same promise.

### 8. Trust Over Growth

We optimize for:
- User trust and long-term well-being
- Actual focus time achieved (not app engagement)
- Word-of-mouth from satisfied users

We do NOT optimize for:
- Daily active users
- Session length in our app
- Notification engagement rates

---

## Feature Evaluation Framework

Before adding any feature, answer these questions:

1. **Does this help users focus?** If no, don't build it.
2. **Does this create anxiety or urgency?** If yes, redesign or cut it.
3. **Does this require user attention during focus?** If yes, cut it.
4. **Could this become addictive?** If yes, cut it.
5. **Does this add complexity to the core experience?** If yes, find a simpler alternative.

---

## What ReFocus IS

- A tool that blocks distracting apps and websites
- A timer that syncs across your devices
- A scheduler for automated focus periods
- A simple record of your focus sessions

## What ReFocus IS NOT

- A game with levels, XP, and achievements to chase
- A social network with leaderboards and challenges
- An AI companion that talks to you
- A productivity system that tells you how to work

---

## Accountability Stance

ReFocus can support trusted accountability through friends, family plans, and shared locks when those features make protection more reliable. The paid core is not leaderboards, public challenges, or competition loops. The $99/year promise is calm cross-device blocking, sync proof, and repairable protection.

Family group creation requires the yearly plan, while invitees can join by code without turning family into a competition loop. The current app should present family as private protection and trusted locks, not savings-first subscription sharing, shared achievements, or social celebration.

Competitive social backend retired: friends and family accountability remain, but public rankings, challenge creation/joining, challenge XP, and level badges are not active product/source paths. Legacy database cleanup can happen separately, but the app should not compile or fetch public competition loops as part of the paid experience.

Retired game deep-link aliases are not compatibility routes. old reward, achievement, level-up, hero, and companion links should not open app surfaces; they should fall through instead of selecting Focus or Settings, because a deprecated engagement loop should not be reachable through QA links, stale notifications, or old URLs.

## Premium Language Consistency

Premium is the paid tier label across ReFocus. User-facing upgrade badges, gated strict-mode controls, billing copy, and emergency-exit explanations should say Premium instead of PRO so the product feels like a serious subscription service rather than a cheap feature unlock. Internal identifiers may keep legacy names when renaming them would create noise, but visible UI and trust copy must use Premium.

## Hard Mode Commitment Trust

Hard Mode is a commitment device, not a punishment engine. The emergency exit is a fixed $1.99 emergency exit aligned with the StoreKit consumable, with no price escalation, monthly reset pressure, or surprise fee ladder. Exit usage can still be recorded for reflection and support, but the app should never use repeated struggle to raise the price.

## Guard Times Simplicity

Guard Times should read as a simple list of moments the user recognizes: Late night, After focus, and any custom time they add. The first screen should show those rows immediately with one `Use` or `Upgrade` action, not a protection dashboard, risk diagnosis, or shame copy. The premium value is predictable extra blocking at chosen times while keeping the honest boundary that apps are selected locally on each device.

---

## Current Technical Debt (To Address)

### Critical: Remove Variable Rewards System ✅ REMOVED

**Status:** Variable rewards are removed from focus completion on iOS and macOS. `RewardManager.swift` and `RewardPopupView.swift` have been deleted, `StatsManager` no longer consumes double-XP reward bonuses, and leftover unused `shouldShowRewardPopups` stays deleted. Live `isMinimalModeEnabled` stays.

The deleted reward system used gambling-style mechanics that do not fit a trusted blocker:
- Random session reward rolls
- Rarity tiers
- Double-XP bonus consumption
- Post-session reward popups

**Alternative approach (already implemented):**
- Simple, predictable progress tracking (focus time, sessions completed)
- Streaks (research-backed, graceful handling)
- No random rewards, no gambling mechanics

### High: Simplify Gamification ✅ NON-GAME ACTIVITY
Achievement and level-up popups are removed from focus completion. XP, levels, and achievements are deprecated from reachable Activity UI. Progress lives in Activity/Stats history as protected time, completed sessions, streaks, weekly protection receipts, sync freshness, and session logs without modal celebration loops.

Compatibility boundary:
- Legacy XP and achievement data may remain readable for compatibility with local storage, server stats, and older migrations.
- The current product should not expose XP/Level cards, achievement grids, or milestone drawers as a paid-core Activity surface.

### High: Remove FocusHero System ✅ SOURCE RETIRED
FocusHero source retired: avatar, equipment, class, evolution, and RPG source files are removed from the app source. The old system was a full RPG-style character system with hero classes, equipment slots (weapon, armor, accessory, aura), evolution tiers, and character customization.

**Analysis:** This system fundamentally contradicts our North Star:
- It's gamification for engagement, not focus
- Equipment unlocks create anticipation loops
- Evolution celebrations are dopamine triggers
- Character customization adds cognitive overhead
- It doesn't help users focus at all

**Current state:**
- FocusHero user-facing routes are deprecated from Settings
- Companion lifecycle source is removed
- Disable hero sync entirely; completed sessions update focus history and proof only
- The old avatar/RPG source files are deleted, not just hidden
- Session reviews persist through `SessionReviewManager` as calm work records, not Companion gameplay
- Activity now surfaces recent session review records so saved worth-it outcomes remain visible after the review sheet closes

### Medium: Reduce Code Complexity
- FocusSessionView is 2500+ lines - split into smaller components
- 20+ managers creates cognitive overhead - consolidate where possible

### Low: UI Simplification
- Timer vs Schedule toggle adds decision fatigue
- Circular schedule clock overlay is visually complex
- Consider unified interface that handles both use cases

---

## Success Metrics (What We Measure)

### Primary
- Hours of focus time achieved by users
- Percentage of focus sessions completed (not abandoned)
- Cross-device sync reliability

### Secondary
- User retention at 30/90/365 days (indicates genuine value)
- Word-of-mouth referrals
- App Store ratings and reviews

### What We Don't Track
- Daily active users (vanity metric)
- Session count in our app
- Notification tap rates
- Achievement unlock rates

---

## Subscription Philosophy

Users pay for:
- Cross-device sync (genuine technical value)
- Advanced scheduling features
- Strict mode (commitment device)

Users do NOT pay for:
- Removing artificial limits
- Unlocking "premium" game content
- Access to their own data

The subscription should feel like paying for a tool, not unlocking a game.

---

## Future Improvements (UX Polish)

### One-Tap Activation ✅ IMPLEMENTED
Focus restores the user's last useful setup:
- Persist last selected duration in UserDefaults
- Persist last selected focus mode
- One tap = start with user's preferred settings

Runtime Proof Test sessions intentionally do not overwrite the user's preferred duration.

### UI Simplification
- Consider removing Timer vs Schedule toggle (unified experience)
- Circular schedule clock overlay is removed from Focus Schedule mode; Schedule uses rows, status text, and one Manage/Create action instead of a 24-hour arc widget
- Explore "quick start" presets for frequent durations

### Code Cleanup
- Continue shrinking the post-session review surface now that `SessionReviewManager` persistence is visible in broader Activity/history flows
- Split FocusSessionView into smaller components (~2500 lines currently)
- Continue simplifying optional progress surfaces

---

## Implementation Status (as of 2026-01-08)

### Completed
- [x] Minimal Mode implemented and set as DEFAULT for new users
- [x] All gamification DISABLED in minimal mode:
  - Reward popups
  - Reward calculation (gambling mechanics)
  - Double XP bonuses
  - XP/Level display in Stats
  - Achievement section in Stats
  - Level up celebrations
  - Achievement popups
  - Streak warning banners
  - FocusHero source retired and sync disabled
  - Companion session prompts and haptic milestones
- [x] PRODUCT_PRINCIPLES.md comprehensive documentation
- [x] iOS and macOS builds verified

### New User Experience
New users now get a **calm, tool-like focus app** with:
- Clean timer interface
- No gamification (no XP, levels, achievements)
- No popups after sessions
- Simple stats: focus time, sessions, streaks
- No dark patterns or engagement loops

### Legacy Progress Data
XP, level, and achievement records may still exist in storage for compatibility with previous builds and server-calculated stats. They are not part of the current reachable Activity UI.

Variable reward, achievement, and level-up popups do not return in non-minimal mode.

---

*Last updated: 2026-06-26*
*This document guides all product decisions. When in doubt, refer here.*
