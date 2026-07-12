# Mac Website Blocking Does Not Block

Date: 2026-06-18

## Symptom

The user showed `tinder.com` loaded in Chrome while ReFocus showed the site saved. The UI made it feel like saved websites should already block.

## Root Cause

The running Mac app at `/private/tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app` is ad-hoc signed. `codesign -dv --verbose=4` reports `Signature=adhoc` and `TeamIdentifier=not set`, and `codesign -d --entitlements :-` returns no signed App Group or Network Filter entitlement for the app or embedded `ReFocusNetworkFilter.appex`. `security find-identity -v -p codesigning` also reports `0 valid identities found`.

With that runtime state, macOS cannot accept ReFocus as a Network Filter, so Chrome cannot be blocked by that build. A saved domain is only policy data; real browser blocking requires a signed Mac app with the approved Network Filter entitlement, System Settings acceptance, active Focus, and a fresh browser navigation/reload.

## Fix

Updated Mac Websites, shared Websites, and Mac Focus copy so the unsigned/ad-hoc state no longer looks startable:

- `This Mac build cannot block websites yet.`
- `Saved, Mac cannot block yet`
- `Fix Mac`
- `Fix Mac Blocking`

Updated focused contracts so this state cannot regress into vague `Setup` or fake `Start Focus` copy.

## Evidence

Commands used during investigation:

- `pgrep -afil 'ReFocus|Re:Focus|Zero.Re-Focus'`
- `codesign -dv --verbose=4 '/private/tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app'`
- `codesign -d --entitlements :- '/private/tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app'`
- `codesign -d --entitlements :- '/private/tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app/Contents/PlugIns/ReFocusNetworkFilter.appex'`
- `security find-identity -v -p codesigning`

## Regression Guards

- `Tools/Enforcement/VerifyMacNetworkFilterRuntimeEntitlementPreflightContract.swift`
- `Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `Tools/Release/VerifyMacWebsiteBlockingGateContract.swift`
- `Tools/Enforcement/VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`

## Status

DONE_WITH_CONCERNS. Source and copy can be verified locally, but actual Chrome blocking remains blocked until Apple signing, the Network Filter entitlement, System Settings acceptance, and a real browser test are available.
