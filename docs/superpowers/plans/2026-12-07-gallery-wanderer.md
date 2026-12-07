# Gallery Wanderer Implementation Plan

**Goal:** A photo with no signals becomes a Gallery Wanderer, not a Blur Beast.
**Spec:** `.10x/specs/2026-12-07-gallery-wanderer-design.md` · **ADR:** `.10x/adrs/001-gallery-wanderer-fallback-monster.md`
**Constraint:** no Swift toolchain here; CI compiles. Run `tools/swift_harness/run.sh` only if a toolchain exists, else rely on CI.

## Task 1: the monster
- [ ] In `ios/PurgeQuest/Models/MonsterType.swift` add `case galleryWanderer` and extend every exhaustive switch: `displayName` "Gallery Wanderer", `symbol` `figure.walk`, `kind` (photo list), `family` (clutterUndead), `rarity` (common), `xpReward` 20, `signalDescription` "A photo with nothing wrong and nothing special", `reviewGuidance`, `lore`, `unlockableTitle`.
- [ ] Reword `.blurBeast` `signalDescription` and lore to blur-only.
- [ ] `grep -rn "switch" ios/PurgeQuest | ` check any other switch over `MonsterType` (views, widget target).

## Task 2: the classifier
- [ ] `Services/MonsterClassifier.swift` fallback returns `.galleryWanderer` (reason `.noStrongSignal`, confidence 0.4).

## Task 3: tests (write first where possible)
- [ ] `ClassifierRulesTests` (lines ~62-82), `RoomTargetingBridgeTests`, `ClassifierPrecedenceTests` (lines ~65, 86, 145, 256): no-signal photos expect `.galleryWanderer`; a low-focus photo and a dark-but-blurry case still expect `.blurBeast` where the defect fires first.
- [ ] `MonsterTypeCountingTests`: Blur Beast quest ignores `.galleryWanderer`; Wanderer counts as itself only.
- [ ] `ContentReachabilityTests`: a sharp recent photo reaches `.galleryWanderer`.
- [ ] `BestiaryTests`: family clutterUndead, not careful review, all copy non-empty. Fix any test using a no-signal photo to mean Blur Beast (`BestiaryTests` ~270).
- [ ] Add new test files/suites to the harness lists if the harness enumerates them (`tools/swift_harness/run.sh`).

## Task 4: docs
- [ ] README: 36 to 37 monsters, Clutter Undead (8) to (9) with the Wanderer in the table, remove Open Item 1, update harness test count from the real run.
- [ ] Check `docs/` for other monster counts (grep "36").

## Task 5: verify and ship
- [ ] `python3 tools/ci/repo_guard.py` locally (copy and string lint).
- [ ] Commit in logical chunks, push, open PR, read per-step CI results (`gh api .../check-runs`), report faithfully; say "written with no Swift toolchain" until CI compiles.
- [ ] Write `.10x/decisions/sde/gallery-wanderer.md`, `qa/`, update `status.md` and `handoff.md`.
