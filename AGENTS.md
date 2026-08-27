# AGENTS.md

**Read [GOAL.md](GOAL.md) first.** That is the standing prompt. Do not substitute a shorter brief.


This file provides guidance to Codex (Codex.ai/code) when working with code in this repository.

## Project Overview

ReFocus is a cross-platform iOS/macOS productivity app that blocks distracting apps and websites during focus sessions. It uses:
- **Supabase** for real-time sync of timer state, websites, modes, schedules, settings, and stats
- **Screen Time API** (FamilyControls, ManagedSettings, DeviceActivity) for iOS enforcement
- **Network Extension** for macOS website blocking (requires Apple approval)
- **Safari Content Blocker** for synced website domain blocking

> **Product direction (read PRODUCT_PRINCIPLES.md first):** ReFocus is a calm,
> minimal focus tool, not a game. Variable rewards, XP/level cards, achievement
> grids, the FocusHero/companion RPG, and competitive social are **retired at the
> source level** — do not reintroduce them. Streaks (with graceful recovery) and
> simple progress tracking are the only retained "gamification." **Opal is the
> main design reference.** Also pull the best iOS apps on Mobbin — Linear,
> OpenAI, and whatever else actually wins the surface. Calm remains useful for
> account, plan, settings, and quiet support. Use Mobbin. The paid tier is
> **Premium** (never "PRO"). Paper is prior intent to mine, not a parallel
> artifact. Use workflow subagents aggressively when they raise quality or speed.


> **Experience bar:** Opal-level or better on UI, UX, and the whole feel — not
> feature count. **Cross-device law:** block Instagram on iPhone and
> instagram.com / Instagram must be dead on Mac (and the reverse). App and
> site are one identity. If the other device can still open it, it is not
> blocked.

## Architecture

### Sync Strategy (Supabase Realtime)

| Data | Storage | Sync |
|------|---------|------|
| Timer state | Supabase | Real-time (one row per user) |
| Websites | Supabase + UserDefaults cache | Real-time |
| Focus modes | Supabase + UserDefaults cache | Real-time |
| Schedules | Supabase + UserDefaults cache | Real-time |
| User settings | Supabase | Real-time |
| User stats | Supabase (server-calculated) | Real-time |
| App selections (iOS) | UserDefaults only | Device-local (opaque tokens) |
| App selections (macOS) | UserDefaults only | Device-local (bundle IDs) |

### Key Managers

| Category | Managers |
|----------|----------|
| **Sync** | SupabaseManager, SyncCoordinator, TimerSyncManager, WebsiteSyncManager, FocusModeSyncManager, ScheduleSyncManager, UserSettingsSyncManager, UserStatsSyncManager, FocusSessionSyncManager |
| **Local State** | FocusModeManager, ScheduleManager, StatsManager, SessionReviewManager, BlockEnforcementManager |
| **Feature** | HardModeManager, RegretPreventionManager, AccountabilityManager, FamilyManager, PremiumManager |
| **Platform** | iOSBlockEnforcer, NetworkExtensionManager, MacAppBlocker, SafariContentBlockerManager |

> `FocusHeroManager`, `DeepWorkCompanionManager`, and `RewardManager` were
> **deleted** (RPG companion / variable-reward engines). Do not reference them.

### Platform Enforcement

**iOS:**
- `iOSBlockEnforcer` uses multiple named `ManagedSettingsStore`s for context-specific blocking
- Named stores: `.timer`, `.schedule`, `.regretPrevention`, `.hardMode`
- Most restrictive setting wins when multiple stores have shields
- Safari Content Blocker handles synced website domain blocking

**macOS:**
- `MacAppBlocker` uses NSWorkspace observation to terminate blocked apps
- `NetworkExtensionManager` requires `com.apple.developer.networking.networkextension` entitlement

## Build Commands

```bash
# Build for iOS Simulator
xcodebuild -scheme ReFocus -destination 'platform=iOS Simulator,name=iPhone 17'

# Build for macOS
xcodebuild -scheme ReFocus -destination 'platform=macOS'

# If xcodebuild hangs while reading ReFocus.xcodeproj from Documents, use the
# temp-copy workflow that avoids Documents/File Provider coordination hangs.
Tools/Release/build-xcode-from-temp-copy.sh --all
```

**Note:** Screen Time API blocking only works on physical devices, not simulators.

## Project Structure

```
ReFocus/
├── App/                    # App entry point, ContentView
├── Core/
│   ├── Models/             # Data models (FocusMode, FocusSchedule, etc.)
│   └── Managers/           # Sync managers, enforcement, rewards
├── Platform/
│   ├── iOS/                # Screen Time enforcement, Safari Content Blocker
│   └── macOS/              # Network Extension, NSWorkspace blocking
├── Features/
│   ├── Timer/              # Focus session UI
│   ├── Websites/           # Website management
│   ├── Apps/               # App selection
│   ├── FocusModes/         # Mode presets
│   ├── Settings/           # User preferences
│   ├── Stats/              # Activity: focus time, sessions, streaks (no XP/achievements UI)
│   ├── Premium/            # Premium features
│   ├── HardMode/           # Strict mode
│   └── RegretPrevention/   # Regret windows
├── DesignSystem/           # UI components, gradients
├── Database/               # Local SQL schema reference
└── Resources/              # Assets

Extensions:
├── ReFocusActivityReport/  # DeviceActivity reporting
├── ReFocusContentBlocker/  # Safari Content Blocker
└── ReFocusShield/          # Custom shield UI

Database:
└── supabase/
    ├── migrations/         # SQL migrations
    └── functions/          # Edge Functions (streak protection)
```

## Supabase Tables

| Table | Purpose |
|-------|---------|
| `timer_states` | Shared timer (one row per user) |
| `blocked_websites` | Synced website domains |
| `focus_sessions` | Session history |
| `focus_modes` | Focus mode presets |
| `focus_schedules` | Recurring schedules |
| `user_settings` | User preferences |
| `user_stats` | XP, level, streaks (server-calculated) |
| `achievements_earned` | Unlocked achievements |
| `bonus_rewards` | Variable reward history |
| `devices` | Device registration |

## Progress & Streaks (calm, not gamified)

Progress is a quiet record, not a reward engine. Per PRODUCT_PRINCIPLES.md:

- **Retained:** streaks with graceful missed-day handling (2 streak freezes/month
  via the `check-streaks` Edge Function), simple progress (focus time, sessions),
  and post-session reviews (`SessionReviewManager`).
- **Retired (do not restore):** variable/random rewards, XP and level cards,
  achievement grids, milestone celebration modals, and competitive social. Legacy
  `user_stats.total_xp`/`current_level` columns may still exist for storage
  compatibility but must not drive reachable UI.

## Platform Constraints

### iOS Screen Time API Limitations
- Apps must be selected via `FamilyActivityPicker` (returns opaque tokens)
- Tokens are device-specific and cannot be synced
- Website domain strings from Supabase cannot be blocked via Screen Time
- Use Safari Content Blocker for synced website blocking

### macOS Network Extension
- Requires `com.apple.developer.networking.networkextension` entitlement
- Must apply for this entitlement from Apple
- App Group sharing required for extension communication

## Required Entitlements

### iOS
- `com.apple.developer.family-controls`
- `com.apple.security.application-groups`

### macOS
- `com.apple.security.app-sandbox`
- `com.apple.security.network.client`
- `com.apple.security.application-groups`
- `com.apple.developer.networking.networkextension` (requires Apple approval)

## Supabase Configuration

Update in `SupabaseManager.swift`:
```swift
private static let supabaseURL = "YOUR_SUPABASE_URL"
private static let supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY"
```

App Group: `group.com.refocus.shared`
