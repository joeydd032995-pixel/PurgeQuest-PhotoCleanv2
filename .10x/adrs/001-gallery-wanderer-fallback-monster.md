# ADR-001: A dedicated monster for photos with no signals

**Status:** Accepted
**Date:** 2026-12-07
**Feature:** gallery-wanderer
**Author:** 10x-Team (Architect + Staff Engineer)

## Context
`MonsterClassifier` falls back to `.blurBeast` (reason `.noStrongSignal`) for a photo with no defect and no age. Quest matching (`MonsterType.counts(as:)`) and `SeasonalBonus.valentine` key on monster type, so ordinary photos count as blur kills. The fallback is a classification fact, so it must be distinguishable by type, not by reason.

## Decision
Add `MonsterType.galleryWanderer` (Clutter Undead, common, 1 HP, 20 XP, `figure.walk`) and return it from the fallback. Quests and bonuses stay type-keyed and need no change. Blur Beast copy becomes blur-only. No migration of saved history.

## Alternatives Considered
| Alternative | Pros | Cons | Why Not |
|-------------|------|------|---------|
| Keep Blur Beast, make quests check the reason | No new content | Quest logic would need reasons, which `DeletedMediaRecord` does not store; one type behaves as two | Leaky; history cannot be counted correctly |
| Split Blur Beast by reason in the UI only | No enum change | Same leak; achievements and records still say Blur Beast | Does not fix counting |
| New monster (chosen) | Fixes quests, bonus, bestiary and history going forward by type; additive for SwiftData | Touches every exhaustive switch; one more monster to maintain | Chosen |

## Consequences
### Positive
- Blur Beast quests and the Valentine bonus count only blurry photos.
- The classifier stays pure and Linux-testable.
### Negative
- Previously saved no-signal photos stay labelled Blur Beast.
- Every exhaustive `switch` over `MonsterType` must gain the case; CI is the only compile.
### Risks
- A missed switch breaks the build: grep all switches, read per-step CI results.
- Test counts and README numbers drift: update from the real run.

## Dependencies
Depends on the type-keyed quest matching. Constrains future neutral-fallback work (videos already have Mist, Tatter and Void Wraiths).
