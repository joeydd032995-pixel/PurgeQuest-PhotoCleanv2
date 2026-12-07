# Gallery Wanderer: a neutral monster for photos with no signals

**Date:** 2026-12-07 · **Status:** approved design, awaiting spec review · **Feature slug:** `gallery-wanderer`

## Problem
`MonsterClassifier.classifyPhoto` ends with a fallback (`MonsterClassifier.swift`, "No strong signal") that returns `.blurBeast` with reason `.noStrongSignal`, confidence 0.4. A sharp, recent, ordinary photo is therefore called a Blur Beast. It then counts toward the Blur Beast Hunter quest (`GameContent.swift`) and the Valentine bonus (`SeasonalBonus.valentine`), both of which match on monster type.

## Goal
A photo with no signals gets its own neutral monster. Blur Beast means an out-of-focus photo only.

## Design
1. Add `MonsterType.galleryWanderer` (raw value `"galleryWanderer"`). Photo kind; family Clutter Undead.
2. The classifier's final fallback returns `.galleryWanderer` (reason `.noStrongSignal`, confidence 0.4, unchanged otherwise). Videos are untouched (they already have Mist, Tatter and Void Wraiths).
3. Attributes:

| Field | Value |
|---|---|
| displayName | Gallery Wanderer |
| symbol | `figure.walk` |
| rarity | common |
| hp | 1 (default) |
| xpReward | 20 |
| attackDamage | 8 (default) |
| defaultsToCarefulReview | false (not in the careful list) |
| signalDescription | "A photo with nothing wrong and nothing special" |
| reviewGuidance, lore, unlockableTitle | new text in the voice of the neighbouring monsters |

4. Blur Beast copy (`signalDescription`, lore) becomes blur-only; "blurry or sharp" is removed.
5. `ClassificationReason.noStrongSignal` fact text already says "a routine gallery wanderer"; kept.
6. Quests and the Valentine bonus need no code change: they match on type, so Wanderers no longer count.

## Compatibility
SwiftData stores the monster as a raw string; adding a case is additive. Existing saved records keep their labels (no migration). `MonsterType(rawValue:) ?? .blurBeast` fallbacks in models stay.

## Out of scope
Shaky Ghost motion analysis, video thresholds, any art for the Wanderer (monsters use SF Symbols; only the three Wraiths have image assets), re-labelling old history.

## Testing (Linux harness unless noted)
- `ClassifierRulesTests`, `RoomTargetingBridgeTests`, `ClassifierPrecedenceTests`: no-signal photos expect `.galleryWanderer`; a sharp-but-blurry-focus photo still expects `.blurBeast`.
- `MonsterTypeCountingTests`: a Blur Beast quest ignores `.galleryWanderer`; Wanderer counts only as itself.
- `ContentReachabilityTests`: the Wanderer is reachable by a plain sharp recent photo.
- `BestiaryTests`: family is Clutter Undead; not careful review; every monster has non-empty copy.
- README: "36 monsters" becomes 37 (Clutter Undead 8 becomes 9); harness test count updated from the real run.
- CI is the only compile: every `switch` over `MonsterType` must gain the case, or the build fails.

## Risks
- Missed exhaustive `switch` breaks the build. Mitigation: grep every switch, read real CI results.
- Hero XP bonuses and bestiary discovery treat a new type as new content; the Wanderer is reachable only via the fallback, so the bestiary shows it undiscovered until seen.

## Acceptance
All CI checks green; a sharp recent photo classifies as Gallery Wanderer; Blur Beast quest ignores it; README counts true.
