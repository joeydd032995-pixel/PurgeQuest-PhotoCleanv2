# App Store readiness: repo fixes

**Date:** 2026-12-07 · **Status:** approved by owner · **Feature slug:** `app-store-readiness`

## Scope (owner-approved)
1. Remove the `photos-redirect://` button from Settings (keep the Privacy text that names Photos > Recently Deleted).
2. Remove `CombatLiveActivityService` and its calls in `CombatViewModel`.
3. Finish the "freed" wording: the widget said "N freed" (now "N moved"); the screenshot caption follows. In-app labels were already "moved".
4. Update the README Open Items and widgets note, `docs/appstore/{README,LAUNCH_CHECKLIST,REVIEW_NOTES,SCREENSHOTS}.md`.

## Not in scope
Excluding `Configuration.storekit` from the app target; everything only the owner can do (signing, App Store Connect, privacy URL, in-app policy link, device pass, TestFlight, legal items).

## Acceptance
CI green (compile is the check: no remaining reference to the deleted service); no `photos-redirect` or ActivityKit string in `ios/`; docs agree with the code.
