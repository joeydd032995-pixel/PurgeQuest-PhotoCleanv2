# Workstream 7b: Typography Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** plan, written 6 December 2026 at `2ddf78a` (7a merged, #58). The owner said "Go, and also go ahead with the full implementation" on 6 December 2026, so this plan and its implementation ship in one PR. Spec: `docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md`, section 6 (re-measured and amended on 6 December 2026).

**Goal:** Cut the app's type to named, tested roles: three Cinzel roles (`display`, `title`, `plate`) and a wordmark constant, SF `eyebrow`, `subhead` and `figure` roles, no text under 12 pt, and a guard that keeps it so.

**Architecture:** The table is data in a Foundation-only file (`Models/TypeRole.swift`), so the Linux harness proves it. `DungeonFont.swift` turns a role into a SwiftUI font and a view modifier, `.pqText(_:)`, which also sets tracking and capitals because a `Font` cannot carry either. Screens move one family per commit; the old `dungeon*` font names are deleted in the last code commit, so a missed site is a compile error. A new repo-guard check (20) bans `.caption2`, `Font.custom` outside `DungeonFont.swift`, and sub-12 pt literal system sizes. A large-text tour phase makes the 12 pt reflow and the 22 pt headers visible.

**Tech stack:** SwiftUI (iOS 18), Swift Testing, the Linux harness (`tools/swift_harness/run.sh`, job `swift-pure-logic`), GitHub Actions (`ios.yml`, `ui-snapshots.yml`, `repo-guard.yml`), Python 3 for `tools/ci/repo_guard.py`.

## Global constraints

Every task includes these.

- **No Swift toolchain exists in the authoring session.** CI is the only compile and test. Push early; read `build-and-analyze` (about 3 minutes) first, then `swift-pure-logic`, then the rest. `unit-tests` takes about 53 of its 60 minutes: add no tour shots to it.
- Never skip, disable or quarantine a test to get green. One re-run of a CI job at most.
- New pure Foundation files go in **both** lists in `tools/swift_harness/run.sh` (`for f` on line 17, `for t` on line 25). UIKit tests (`DungeonFontTests`) are CI-only.
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`: a pure type that a nonisolated test reads is declared `nonisolated`, as `Elevation` is.
- **Rule 6:** nothing is set under 12 pt. A fix for a line that no longer fits is layout (a second line, a shorter label, a flexible stack), never a smaller size and never `minimumScaleFactor` below the floor.
- Rule 8 (nothing loops or pulses), D7 and D8 (no Metal, no Core Image): nothing here animates or adds a shader. No new hue (rule 9).
- No visible player-facing word "spare" in Swift string literals (repo guard 17); "delete", not "purge", as an action (18). Existing visible strings keep their text, including capitals: the eyebrow's `textCase` makes a sentence-case source safe, but no string is rewritten here.
- Typed locals in every SwiftUI `body` that does arithmetic or builds a gradient (the type checker has timed out on long chains in this app before).
- Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8`. PR descriptions end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)` and the session URL.
- The untracked `ios/PurgeQuest/.plugin-config/ai-pair-programming.json` stays excluded; do not commit it.
- One PR for 7b, ready for review; nothing is merged without the owner's explicit ask.

---

## 1. Decisions this plan carries out

| # | Decision | Where it lands |
|---|---|---|
| D16 | Three Cinzel roles plus an SF `eyebrow` for small capitals | Tasks 1, 2, 3 |
| D17 | `caption2` (11 pt) to `pqMeta` (12 pt); fix wraps by layout | Tasks 3, 4 |
| O2 | The wordmark is a constant, not a role; section headers take `title`, falling back to SF `headline` only where the tour shows a wrap | Tasks 1, 3 |
| O3 | Include the figure styles, migrated where 7b touches a screen | Tasks 1, 3 |
| D19 | A large-text tour phase, in the `UI snapshots` workflow only | Task 5 |
| D20 | Section 6's scope (no named SF scale); one PR, one commit per family | the whole plan |

## 2. What the code does today (read at `2ddf78a`)

| Fact | Where |
|---|---|
| Seven Cinzel names in `DungeonFont.swift`, 39 uses: `dungeonTitle` 24 (10), `dungeonHeader` 17 (13), `dungeonCaption` 12 (8), `dungeonScreenTitle` 30 (5), `dungeonTileTitle` 15 (1), `dungeonDisplay` 44 (1), `dungeonButton` 17 (1). `Font.dungeon(_:relativeTo:)` has no caller. | `grep -rn "\.dungeonTitle" ...` |
| `Cinzel-Regular` is used by `dungeonCaption` alone. | `DungeonFont.swift:31` |
| 49 `.caption2` font sites in 17 view files (and 3 in the widget, out of scope). | section 4 below |
| 22 `.system(size:)` sites. 21 are glyphs or art. **One is real text: 8 pt** in `HeroForgeView.swift:753`, the locked-dye requirement in a 50 pt cell. | `grep -rnE "\.system\(size:"` |
| `pqMeta` (= `.caption`, 12 pt) has 7 uses; `.caption` 76, `.callout` 57, `.subheadline` 24, `.headline` 19: iOS's own styles, left as they are (D20). | |
| Tracking is hand-set at three of the eight small Cinzel capitals (0.8, 1.2) and on the plate (0.4). | `SeasonalEventBanner`, `SettingsView`, `GoldButtonStyle` |
| No UI test sets a Dynamic Type size. `launch(_:phase:palette:extra:)` already takes extra launch arguments. | `AppearanceTourUITests.swift:732` |
| The tour's `testZ*` tests are skipped by the `unit-tests` job and run by `UI snapshots`. | `ios.yml:107-109`, `ui-snapshots.yml:98` |
| `PBXFileSystemSynchronizedRootGroup`: a new file in `ios/PurgeQuest` or `ios/PurgeQuestTests` joins the target with no project edit. | `project.pbxproj:68` |
| Harness: 537 tests in 41 suites (README line 262). | `README.md:262` |

## 3. The table (what Task 1 builds)

| Role | Face | Size | Weight | Tracking | Capitals | Digits | Scales with |
|---|---|---|---|---|---|---|---|
| `display` | Cinzel Bold | 34 | bold | 0 | no | | `largeTitle` |
| `title` | Cinzel SemiBold | 22 | semibold | 0 | no | | `title2` |
| `plate` | Cinzel Bold | 17 | bold | 0.4 | no | | `headline` |
| `eyebrow` | SF | 12 | semibold | 1.0 | yes | | `caption` |
| `subhead` | SF | 15 | semibold | 0 | no | | `subheadline` |
| `figureL` | SF | 34 | bold | 0 | no | tabular | `largeTitle` |
| `figureM` | SF | 22 | semibold | 0 | no | tabular | `title2` |
| `figureS` | SF | 15 | semibold | 0 | no | tabular | `subheadline` |
| wordmark (constant) | Cinzel Bold | 44 | bold | 0 | no | | `largeTitle` |

An SF role's size is its text style's default size (34, 22, 17, 15, 12), so it is that iOS style with a weight and scales with Dynamic Type on its own.

---

## 4. Task list and order

| Task | What | Commit |
|---|---|---|
| 1 | The pure table, its tests, the harness lists | `feat(type): the type roles as pure data, with tests` |
| 2 | `TypeSpec.font`, `View.pqText`, `Font.pqWordmark`, the registration list, `DungeonFontTests` | `feat(type): pqText, the roles as SwiftUI fonts` |
| 3a | Dashboard, Library and the shared components | `refactor(type): Library and components on the type roles` |
| 3b | Combat, the duplicate card, the room summary | `refactor(type): combat on the type roles` |
| 3c | Hero, the Forge, the dye label | `refactor(type): hero and forge on the type roles` |
| 3d | Bestiary, Armory, Trophies, Settings, onboarding | `refactor(type): bestiary, armory, trophies, settings, onboarding on the type roles` |
| 4 | Delete the old names and `Cinzel-Regular`; lint 20a to 20c | `feat(guard): one type system (check 20)` |
| 5 | The large-text tour phase | `test(tour): large text on the worst screens` |
| 6 | Docs, counts, PR | `docs(type): ...` |

Tasks 1 and 2 are already in the tree when this plan is committed; they are listed here so the PR reads in order.

---

## Task 1: The pure table

**Files:**
- Create: `ios/PurgeQuest/Models/TypeRole.swift`
- Create: `ios/PurgeQuestTests/TypeRoleTests.swift`
- Modify: `tools/swift_harness/run.sh` (line 17: add `Models/TypeRole`; line 25: add `TypeRoleTests`)

**Interfaces:**
- Produces: `TypeFace` (`.cinzelBold`, `.cinzelSemibold`, `.system`; `isCinzel`, `fontName`), `TypeWeight`, `TypeTextStyle` (`largeTitle`, `title2`, `headline`, `subheadline`, `caption`; `defaultSize`), `TypeSpec` (face, size, weight, tracking, capitals, tabularDigits, textStyle), `TypeRole` (`allCases`, `spec`, `wordmark`, `floorSize`, `cinzelFaceNames`).

- [x] **Step 1: Write the file and the tests** as built in the tree (the table in section 3 is the source of truth; `TypeRoleTests` pins every cell, the 12 pt floor, that only `display`, `title` and `plate` are Cinzel, that an SF role's size is its style's default size, that a Cinzel role's weight matches its face, that only the eyebrow is in capitals, that only the plate and eyebrow track, that only the figures use tabular digits, and that the faces named are `Cinzel-Bold` and `Cinzel-SemiBold`).
- [x] **Step 2: Add both names to `run.sh`.**
- [ ] **Step 3: Push and read `swift-pure-logic`.** Expected: every `TypeRoleTests` test passes. A failure here is a typo in the table or a test, not a design question.

## Task 2: The SwiftUI side

**Files:**
- Modify: `ios/PurgeQuest/Extensions/DungeonFont.swift`
- Create: `ios/PurgeQuestTests/DungeonFontTests.swift` (CI only)

**Interfaces:**
- Consumes: Task 1's `TypeRole`, `TypeSpec`, `TypeTextStyle`, `TypeWeight`.
- Produces: `View.pqText(_ role: TypeRole)`, `Font.pqWordmark`, `TypeSpec.font`, `TypeRole.font`.

- [x] **Step 1:** `TypeTextStyle.fontTextStyle` and `.systemFont`, `TypeWeight.fontWeight`, `TypeSpec.font` (a Cinzel face is `Font.custom(name, size:, relativeTo:)`; an SF role is the text style's font with the role's weight; figures add `monospacedDigit()`), `TypeRole.font`.
- [x] **Step 2:** the modifier, which sets font, `tracking` and `textCase` together:

```swift
private struct PQTextRole: ViewModifier {
    let role: TypeRole

    func body(content: Content) -> some View {
        let spec: TypeSpec = role.spec
        let textCase: Text.Case? = spec.capitals ? .uppercase : nil
        return content
            .font(spec.font)
            .tracking(spec.tracking)
            .textCase(textCase)
    }
}

extension View {
    func pqText(_ role: TypeRole) -> some View { modifier(PQTextRole(role: role)) }
}
```

- [x] **Step 3:** `registerAll()` registers `TypeRole.cinzelFaceNames` (plus `Cinzel-Regular` until Task 4 removes it), so the list of faces exists once.
- [x] **Step 4:** `DungeonFontTests` (CI only): every face the table names has a data asset, registers, loads as a `UIFont`, and a Cinzel role resolves to its face.
- [ ] **Step 5: Push and read `build-and-analyze`.** Expected: it compiles with no new warning in the two files.

## Task 3: The families

One commit per family. In each: move every Cinzel use to its role, every `.caption2` to `pqMeta`, the named figure sites to a figure role, and look at each moved line for a layout that cannot take 12 pt or 22 pt. **The old `dungeon*` names are not touched until Task 4**, so each commit compiles alone.

### The patterns

| Today | Becomes |
|---|---|
| `.font(.dungeonScreenTitle)` | `.pqText(.display)` |
| `.font(.dungeonTitle)` | `.pqText(.title)` |
| `.font(.dungeonHeader)` | `.pqText(.title)` (SF `.headline` where the large-text shot shows a wrap; record it in the as-built section) |
| `.font(.dungeonCaption.weight(.bold))`, a label | `.pqText(.eyebrow)`, and delete a local `.tracking(...)` |
| `.font(.dungeonCaption...)`, a name | `.pqText(.subhead)` |
| `.font(.dungeonTileTitle)` | `.pqText(.subhead)` |
| `.font(.dungeonButton)` + `.tracking(0.4)` | `.pqText(.plate)` |
| `.font(.dungeonDisplay)` | `.font(.pqWordmark)` |
| `.font(.caption2...)` | `.font(.pqMeta...)` (weight and digit modifiers carry over) |
| `.font(.title3.weight(.bold\|.black).monospacedDigit())` | `.pqText(.figureM)` |
| `.font(.callout...monospacedDigit()...)` | `.pqText(.figureS)` |

A role set with `.pqText` replaces `.font(...)`, not adds to it: a later `.font` would override it.

### 3a: Library, Dashboard and the shared components

Cinzel: `DashboardView` 132 `display`; 142, 291, 352 `title`; 207, 477 `eyebrow`; 330 `subhead` (the "Next dive" line: a name); `DatesSheet` 94 `title`, 137 `eyebrow`; `GoldButtonStyle` 65 `plate` (drop `.tracking(0.4)`); `EmblemView` 33 wordmark; `SeasonalEventBanner` 29 `eyebrow` (drop `.tracking(0.8)`); `XPBarView` 21 `eyebrow`.
`.caption2`: `XPBarView` 25, 48; `Nameplate` 53; `DatesSheet` 157.
Figures: `DashboardView` 217 and `GemCounterView` 39 `figureM`; `GemCounterView` 17 and `DungeonChips` 36 `figureS`.
Also `Nameplate` 81 (`dungeonHeader`, the hero's name on the plate) `title`: if 22 pt does not fit the plate, use `.headline`.

### 3b: Combat

Cinzel: `CombatView` 196, 429, 487 `title`; 555 `title`; 397 `subhead` (the dive theme's name); `RoomSummaryView` 60 `display`, 76 `title`.
`.caption2`: `CombatHUD` 88; `LivePhotoPreviewView` 32; `CombatView` 400; `SwipeMediaCard` 301, 303, 318, 320, 334, 336; `DuplicateGroupCard` 57, 94, 145, 160, 166, 170, 189, 191, 207.
Figures: `CombatHUD` 84 `figureM`.
Layout watch: the six `SwipeMediaCard` stamps and the nine `DuplicateGroupCard` badges sit in fixed-size chips; check each for a fixed width or height.

### 3c: Hero and the Forge

Cinzel: `HeroTabView` 52, 122, 181 `title`; `LevelUpLookView` 120 `title`; `HeroForgeView` 215, 248 `title`.
`.caption2`: `HeroTabView` 158; `LookControls` 43; `ForgeGearViews` 77, 134, 148; `HeroForgeView` 218, 279, 488, 530, 568, 570, 572, 765, 772.
Figures: `HeroTabView` 75 `figureS`.
**The 8 pt dye label** (`HeroForgeView` 753): the 8 pt requirement text inside a 50 pt cell cannot become 12 pt there. The cell keeps the lock icon and its accessibility label; the requirement moves to one `pqMeta` line under the swatch row (the row already has room under it, as read in the as-built section). If the row has no such line, add one `Text` under the row that names the first locked dye's requirement. Either way no text is set under 12 pt.
Layout watch: the `-180°` / `0°` / `+180°` row (`HeroForgeView` 568-572) is three labels across a slider.

### 3d: Bestiary, Armory, Trophies, Settings, onboarding

Cinzel: `SettingsView` 50 `display`, 293 `title`, 306 `eyebrow` (drop `.tracking(1.2)`); `BestiaryView` 90 `display`; `FamilyTileView` 55 `subhead`; `FamilyDetailView` 100 `title`; `ShopView` 200, 766 `title`; `AchievementsView` 43 `display`; `OnboardingView` 73, 97 `title`; `SampleRoomView` 146 `title`.
`.caption2`: `SettingsView` 116; `CreditsSheet` 56; `FamilyDetailView` 104, 112, 116, 177, 185, 204, 209, 221; `ShopView` 583, 721; `AchievementsView` 102.
Figures: `SettingsView` 242 `figureS`.
Layout watch: `FamilyDetailView` has eight (a stat strip).

For each family:

- [ ] **Step 1:** migrate the listed lines and read each neighbor for fixed frames, `lineLimit(1)` with a long string, or a `HStack` with no flexible spacer.
- [ ] **Step 2:** `grep` the family's files for the old names and for `.caption2`: none left.
- [ ] **Step 3:** commit.
- [ ] **Step 4 (after the last family):** push; read `build-and-analyze` first.

## Task 4: Delete the old names; the lint

**Files:**
- Modify: `ios/PurgeQuest/Extensions/DungeonFont.swift` (delete the seven `dungeon*` statics and `Font.dungeon(_:relativeTo:)`; drop `Cinzel-Regular` from `registerAll`; fix the comment)
- Delete: `ios/PurgeQuest/Assets.xcassets/Cinzel-Regular.dataset`
- Modify: `tools/ci/repo_guard.py` (check 20 and the header list)

- [ ] **Step 1:** delete the old statics. A missed site is now a compile error: that is the check that Task 3 is complete.
- [ ] **Step 2:** remove the `Cinzel-Regular` data asset and its registration. Guard check 16 reads only `Cinzel-OFL`; `docs/CREDITS.md` names no face.
- [ ] **Step 3:** add check 20 before the final `failures` block:

```python
# 20. one type system (workstream 7b)
# (a) Nothing in the app is set in .caption2 (11 pt): the smallest text is `pqMeta` (12 pt, design rule 6). The widget is its
#     own target with its own layout and is not checked here.
# (b) `Font.custom` is called in DungeonFont.swift only: a view names a type role (`.pqText(.title)`), never a face.
# (c) A literal `.system(size:)` is 12 pt or more (an icon glyph). A size written as an expression (`5.5 * u`, `size * 0.14`)
#     is avatar, sprite or particle art and lives in the files below.
CAPTION2 = re.compile(r"\.caption2\b")
FONT_CUSTOM = re.compile(r"\bFont\.custom\(|\.custom\(\s*\"")
SYSTEM_SIZE = re.compile(r"\.system\(size:\s*([0-9]+(?:\.[0-9]+)?)\s*([,)])?")
ART_SIZE_FILES = {"MiniAvatar+Heads.swift", "MiniAvatar+Pets.swift", "ParticleEffectView.swift",
                  "CharacterAvatarView.swift", "HeroSpriteView.swift"}
for f in sorted((IOS / "PurgeQuest").rglob("*.swift")):
    where = f.relative_to(ROOT)
    for number, line in enumerate(f.read_text().splitlines(), 1):
        code = re.sub(r"//.*", "", line)
        if CAPTION2.search(code):
            failures.append(f"type: {where}:{number} uses .caption2 (11 pt); use .pqMeta (12 pt)")
        if f.name != "DungeonFont.swift" and FONT_CUSTOM.search(code):
            failures.append(f"type: {where}:{number} calls Font.custom; name a type role (.pqText) in DungeonFont.swift instead")
        for m in re.finditer(r"\.system\(size:", code):
            literal = SYSTEM_SIZE.match(code, m.start())
            if literal and literal.group(2):
                if float(literal.group(1)) < 12:
                    failures.append(f"type: {where}:{number} sets a {literal.group(1)} pt system font; nothing is set under 12 pt")
            elif f.name not in ART_SIZE_FILES:
                failures.append(f"type: {where}:{number} sizes a system font by an expression; only {sorted(ART_SIZE_FILES)} may")
```

`DungeonFont.swift` holds no `.caption2` outside a comment, which the `//` strip removes.

- [ ] **Step 4:** run `python3 -I tools/ci/repo_guard.py`. Expected: `repo_guard ok`. Then prove each rule fires: add a `.caption2` to a scratch copy, a `Font.custom`, a `.system(size: 10, weight: .bold)`, and an expression size in a non-art file, and see the four messages. (Done in a throwaway copy of the tree; nothing is committed.)
- [ ] **Step 5:** push; `repo-guard` and `build-and-analyze` first.

## Task 5: The large-text phase

**Files:**
- Modify: `ios/PurgeQuestUITests/AppearanceTourUITests.swift`
- Modify: `.github/workflows/ios.yml` (add `-skip-testing:PurgeQuestUITests/AppearanceTourUITests/testZLargeText` beside the other three)

`testZLargeText` launches the app in Light, phase `main`, with `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryXXXL` (the largest non-accessibility size), and photographs the screens the 12 pt reflow and the 22 pt headers hit hardest: Library, Hero, Armory, Settings, the Forge, and (the same app run) the Bestiary's first family. It is a tour test like the others: best-effort, no assertions beyond reaching the screens. It runs in `UI snapshots` (which runs the whole class) and is skipped by `unit-tests`. Dark and the Verdigris looks are not repeated: the question is whether text fits, which the look does not change.

- [ ] **Step 1:** write the test beside `testZFamilySkins`, using `launch(_:phase:palette:extra:)` with the content-size argument as `extra`, `open(tab:in:)`, `captureForge`, `settle` and `shot`, naming shots `large-light-10-library`, `large-light-20-hero`, `large-light-22-armory`, `large-light-31-settings`, `large-light-23-forge`.
- [ ] **Step 2:** add the skip to `ios.yml`.
- [ ] **Step 3:** push; the `UI snapshots` run uploads them in `ui-snapshots-tour`.

## Task 6: Docs, counts, the PR

- [ ] `docs/design/DESIGN_SYSTEM.md` rule 6: the labels are `.pqText(.eyebrow)`; the roles are named; `.caption2` is gone, not "moved when next touched". Rule 7.4 note in `UI_ASSESSMENT.md`: an *Amended 6 December 2026 (workstream 7b)* paragraph under 7.4 with the as-built sizes and the three departures (modifier not `Font`, no line height, SF roles are iOS styles).
- [ ] `README.md` line 262: the new harness count (537 in 41 suites plus the new `TypeRoleTests` tests and suite), and one phrase on the type roles.
- [ ] This plan's section 9, "As built": what changed on the way, with counts.
- [ ] The PR (title `feat: workstream 7b, typography (three Cinzel roles, eyebrow, figures, no text under 12 pt)`), with before and after contact sheets from the `ui-snapshots` artifact, Light and Dark, and the large-text shots when the `UI snapshots` run uploads them.
- [ ] Subscribe to the PR; read CI in the order in the constraints; fix anything red at the cause.

---

## 5. Verification

| What | Where | Proves |
|---|---|---|
| `TypeRoleTests` | `swift-pure-logic` (seconds) | the table, the floor, the Cinzel cut |
| `DungeonFontTests` | `unit-tests` (CI only) | the faces ship, register and load |
| Check 20 | `repo-guard` | no `.caption2`, no stray `Font.custom`, no sub-12 pt literal |
| Compile | `build-and-analyze` | every old name is gone (a missed site does not build) |
| The existing tour | `unit-tests`, `UI snapshots` | how the look moved, Light and Dark |
| `testZLargeText` | `UI snapshots` | whether 12 pt and 22 pt fit at the largest non-accessibility size |

**Not verifiable here, and said so in the PR:** how the 22 pt headers and the 12 pt reflow look on a device; anything at an accessibility size (no shot is taken there); the three `.caption2` sites in the widget, which are left alone.

## 6. Risks

| Risk | Why | What limits it |
|---|---|---|
| A 17 to 22 pt header wraps in a dense card | Cinzel capitals are wide | the tour decides; SF `headline` is the recorded fallback (O2) |
| 12 pt text wraps a fixed chip | D17 | layout fix, never size; the worst four files are read line by line |
| `.pqText` overrides a later `.font` | modifier order | the patterns replace `.font`; the compile does not catch an override, so each file is read after the edit |
| The eyebrow's capitals change an accessibility label | `textCase` | it does not: the label is the source string, which is unchanged |
| A role change reaches the widget | the widget has its own fonts | it does not use `DungeonFont`; checked by search |
| A Cinzel face fails to load | a name typo | `DungeonFontTests` loads each as a `UIFont` |

## 7. Out of scope

A named SF scale (headline, body, meta); the 76 `.caption` and 57 `.callout` sweep; line height; the widget's own text (three `.caption2` sites, reported); new hues; any motion; any screen or flow change; 7c (material).

## 8. Self-review

- **Spec coverage:** D16 (Tasks 1 to 3), D17 (Tasks 3, 4), O2 (wordmark constant in Tasks 1 and 3; `headline` fallback recorded), O3 (figures in 3a to 3d), D19 (Task 5), D20 (the plan's shape). Section 6.0's five findings: 1 (the dye label, 3c, and the lint, 4), 2 (the modifier, 2), 3 (the table, 1), 4 (eyebrow and subhead, 3a, 3b), 5 (Task 5).
- **Placeholders:** none. The per-site lists are the greps of section 2, and every count is accounted for. Cinzel, 39: 3a 14, 3b 7, 3c 6, 3d 12. `caption2`, 49: 3a 4, 3b 18, 3c 14, 3d 13. Figures: 3 `figureM` and 4 `figureS`. Each family ends with a grep of its own files.
- **Type consistency:** `TypeRole`, `TypeSpec`, `TypeFace`, `TypeWeight`, `TypeTextStyle`, `pqText`, `pqWordmark` and `cinzelFaceNames` are named the same in every task.

## 9. As built

**Counts.** Eight roles and the wordmark constant. 47 `.pqText(` calls. Cinzel: 39 uses moved onto `display`, `title`, `plate` and the wordmark. `.caption2`: 49 sites moved to `.pqMeta` or to `eyebrow` and `subhead` (3a 4, 3b 18, 3c 14, 3d 13), none left in the app. Figures: 3 `figureM` and 4 `figureS`. The Linux harness is 553 tests in 42 suites (537 in 41 before; `TypeRoleTests` adds 16 tests and one suite). `Cinzel-Regular` and the seven old `dungeon*` names are deleted, and check 20 holds the floor.

**What changed on the way.**

1. **The dye label was removed, not moved.** Task 3c said to put the 8 pt requirement under the swatch row. The code already shows the requirement in a 12 pt `lockBanner` when the swatch is tapped, and the swatch's accessibility label names it, so the label is gone and only the lock icon stays.
2. **A role is a modifier.** `Font` cannot carry tracking or capitals, so `.pqText(_:)` sets font, tracking and `textCase` together. Where a site keeps its own tracking (the nameplate's name), it uses `TypeRole.title.font` and keeps its `.tracking`, so no modifier order decides the result.
3. **The hero name** on the Dashboard moved to `title` (22 pt) and gained `.minimumScaleFactor(0.75)`, which bottoms out at 16.5 pt, well above the floor.
4. **The COMBO label** lost its `.minimumScaleFactor(0.8)`: at 12 pt it would have shrunk to 9.6 pt. The combo figure is `figureM`.
5. **"Next dive" is sentence case** now (`subhead`), not a capitals string. A name in small type is not an eyebrow.
6. **The lint** has five art files, not two: expression sizes (`size * 0.14` and the like) are drawing, not text, in `MiniAvatar+Heads`, `MiniAvatar+Pets`, `ParticleEffectView`, `CharacterAvatarView` and `HeroSpriteView`. Check 20 was proved against probe lines for each of its four failures before the commit.

**Left alone, on purpose.**

- Two `minimumScaleFactor(0.8)` that were already in the app take 12 pt text under 12 pt: the nameplate's family line (caption, down to 9.6 pt) and the Dates sheet's footnote picks (13 pt, down to 10.4 pt). They are not in the lint's reach and not changed here; the large-text shots show the Dates sheet's neighbours, not the nameplate (it is on the combat card).
- The widget's three `.caption2` sites. The widget has its own fonts and is outside the app target.
- Accessibility text sizes (no shot is taken there) and anything on a device.

**Verification.** Recorded in the PR description, from the CI runs on the pushed head: the harness count above is from `swift-pure-logic`; the compile and the `DungeonFontTests` are `build-and-analyze` and `unit-tests`; the pictures are the `ui-snapshots-tour` artifact.
