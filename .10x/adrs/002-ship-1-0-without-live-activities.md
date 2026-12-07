# ADR-002: Ship 1.0 without Live Activities or the photos-redirect button

**Status:** Accepted
**Date:** 2026-12-07
**Feature:** app-store-readiness
**Author:** 10x-Team (Architect + Staff Engineer)

## Context
The app requested a Live Activity that no widget UI renders (no `ActivityConfiguration`, no `NSSupportsLiveActivities`), and Settings opened Photos through the undocumented `photos-redirect://` scheme under a label promising more than it did. Both are App Review risk with no user value.

## Decision
Delete `CombatLiveActivityService` and its calls, and remove the Settings button. Keep the text that tells the player to look in Photos > Recently Deleted.

## Alternatives Considered
| Alternative | Pros | Cons | Why Not |
|-------------|------|------|---------|
| Build the Live Activity UI now | Feature parity with the code's intent | Needs a device test, new widget code, plist key; no CI can show it works | Out of scope for readiness |
| Leave the dead service in | Zero edits | Dead code that implies a feature; review questions | Risk without benefit |
| Relabel photos-redirect to "Open Photos" | Keeps a shortcut | Still an undocumented scheme | Review risk remains |

## Consequences
### Positive
- Less code and less review surface; the listing cannot imply Live Activities.
### Negative
- One tap less to reach Photos; Live Activities must be rebuilt from scratch later.
### Risks
- A missed reference breaks the build (CI catches it).

## Dependencies
Constrains the listing and screenshots: no Dynamic Island or Live Activity claims.
