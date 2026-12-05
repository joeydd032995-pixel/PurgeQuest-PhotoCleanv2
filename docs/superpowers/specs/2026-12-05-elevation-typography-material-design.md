# Elevation, typography and material (design)

**Status:** Proposed on 5 December 2026. The owner answered the seven questions in section 1 on 5 December 2026; this document turns those answers and the measurements behind them into a design. It is **not yet approved**: nothing here is built, and no implementation plan exists until the owner has read it (section 12 lists the three points that still need an answer).

**Source:** the seventh of the seven workstreams in the owner's "Deep-dive UI/UX specification" of 27 November 2026 ("Elevation, typography and material systems"), read against `docs/design/UI_ASSESSMENT.md` sections 7.4 (type scale), 7.5 (spacing and radius) and 7.6 (elevation), and `docs/design/DESIGN_SYSTEM.md` rules 3, 4, 6, 8, 9 and 11. Workstreams 1 (the combat card) and 2 (atmosphere and light) are built and merged, and so is Phase 1.5 of the assessment's roadmap (onboarding and the first room, #54 to #56), so this work starts from a settled `main`.

D7 and D8 (`docs/design/UI_ASSESSMENT.md`) still govern: the owner's spec supersedes the older rules, amended narrowly; effects are procedural SwiftUI with no new art and no Metal; rule 8 (nothing loops, drifts or pulses on its own) is untouched, because nothing here moves.

## 1. Decisions recorded

| # | Decision | Chosen | Date |
|---|---|---|---|
| D12 | Add a fourth elevation step, `overlay`, for sheets and the pinned commit bar | **Yes** (see 5.2: in Dark it cannot be lighter than `raised`, so it is told apart by treatment, not by lightness) | 5 Dec 2026 |
| D13 | Raise the step contrast and the hairline to the assessment's targets in all four looks (Classic and Verdigris, Light and Dark) | **Yes**: card over canvas 1.19:1 in Light; hairline over card 1.69:1 in Light and 1.86:1 in Dark. Checked on the tour's shots | 5 Dec 2026 |
| D14 | How Dark gets depth | **A lit edge and a lighter step; no drop shadow in Dark.** Shadows only in Light | 5 Dec 2026 |
| D15 | Corner radii | **Fold into 8 / 12 / 16** (10 to 12, 9 to 8, 14 to 12) and add a test that bans a new literal | 5 Dec 2026 |
| D16 | Cinzel | **Three roles** (display, title, plate) plus an SF `eyebrow` (12/16, semibold, +1.0 tracking, capitals) that replaces small Cinzel capitals | 5 Dec 2026 |
| D17 | `caption2` (11 pt) | **Move all 49 sites to `pqMeta` (12 pt)**; where a line then wraps, fix the layout, not the size | 5 Dec 2026 |
| D18 | Material | **One theme-invariant glass token** (82% dark tint over a blur) with a contrast test over a white photo; **move the photo overlays onto it** | 5 Dec 2026 |

## 2. Goal

The app reads as one lit space (workstream 2) but its surfaces do not yet read as one *system*. Cards barely lift off the canvas in Light (1.06:1 for Classic), the hairline that draws every card edge measures 1.32:1 to 1.47:1, the same panel is hand-built in 65 places, the corner radius most often used (10 pt, 72 sites) is not in the system, a screen can mix four Cinzel sizes, and the smallest text is 11 pt in 49 places. Make elevation, type and photo glass each a small set of named, tested steps, so a screen is built from them and a new screen cannot drift.

**Not in the goal:** new hues (rule 9), motion (rule 8), new art, Metal (D8), gameplay, the share card, or a new screen. Every change is to how an existing screen is drawn.

## 3. What is measured today

Measured on `main` at `8ebc10e` (after #56). Ratios are WCAG contrast; ΔL\* is CIE lightness.

### 3.1 Elevation

Three neutral steps (`canvas`, `surface`, `surfaceRaised`) and a hairline, per look. No overlay step.

| Look | Card over canvas | ΔL\* | Raised over card | Hairline over card |
|---|---|---|---|---|
| Classic Light | 1.06 | 2.2 | 1.16 (darker, a well) | 1.42 |
| Classic Dark | 1.20 | 7.3 | 1.17 (lighter) | 1.47 |
| Verdigris Light | 1.09 | 3.3 | 1.19 (darker, a well) | 1.44 |
| Verdigris Dark | 1.12 | 5.5 | 1.11 (lighter) | 1.32 |
| **Targets** (7.6, D13) | Light **1.19** (ΔL\* 6.6); Dark 1.15 | | at least today's | Light **1.69**; Dark **1.86** |

- One panel component, `DungeonPanelBackground`, has 23 uses. `Color.dungeonStone` is hand-filled at 65 sites and `Color.dungeonAsh` hand-stroked at 63. Rule 3 forbids that. Worst files: `HeroForgeView` 10, `ShopView` 9, `CombatView` 8, `IdentityPickers` 4, `CharacterAvatarView` 4, `HeroTabView` 3, `RoomSummaryView` 3.
- Dark draws a drop shadow at 0.32 black. On a charcoal canvas that is about 1.04:1: it is not seen (the assessment measured the same). Light draws 0.07 black, and the card is only 1.06:1 off the canvas, so Light has almost no depth at all.
- Nine presentation sites (`.sheet` and `.fullScreenCover`) set no `presentationBackground`. The two pinned bars each draw their own ground: `RoomSummaryView`'s commit bar fills `dungeonStone` with a hairline, `LevelUpLookView`'s done bar uses `.background(.bar)`.
- 13 `.shadow(` call sites. Five are drop shadows offset along `LightSource` (the panel, the undo pill, the gold button, and two on the exhibit frame); six are colored glows (celebration, emblem, nameplate, family tile, and two on the exhibit frame); two are 1 pt text shadows in `HeroForgeView`. Only the panel's is part of the elevation system, and 7a changes only that one.

### 3.2 Radii

`DungeonRadius` has the three sizes rule 4 asks for (8, 12, 16) and is referenced 9 times. The code uses literals: 10 pt ×72, 8 ×44, 12 ×42, 6 ×9, 16 ×6, 9 ×4, 14 ×4, 5 ×4.

### 3.3 Type

- Seven Cinzel roles in `DungeonFont`: `dungeonTitle` 24 (10 uses), `dungeonHeader` 17 (13), `dungeonCaption` 12 (8), `dungeonTileTitle` 15 (1), `dungeonScreenTitle` 30 (5), `dungeonDisplay` 44 (1, the wordmark), `dungeonButton` 17 (1). `Font.dungeon(_:relativeTo:)` has no caller.
- Text styles: `.caption` 76, `.callout` 57, `.caption2` 49, `.subheadline` 24, `.headline` 19. `pqMeta` (= `.caption`, 12 pt) 7. `caption2` by file: `HeroForgeView` 9, `DuplicateGroupCard` 9, `FamilyDetailView` 8, `SwipeMediaCard` 6, `ForgeGearViews` 3, `ShopView` 2, `XPBarView` 2, one each elsewhere.
- 22 `.system(size:)` sites, all icon glyphs or sprites (allowed). No `Font.custom` outside `DungeonFont`.
- "The number is bigger than its label" (rule 6) is done by hand in 31 places; there is no figure style.

### 3.4 Material

- `ThemePalette.Glass` already holds the strip's tint (`#080C0A` at 0.82), its four text colors, and `lightestGround` (the tint over pure white). `ThemePaletteTests` already proves every glass text color clears 4.5:1 over a white photo.
- The blur is a UIKit wrapper, `BlurEffectView(style: .systemUltraThinMaterialDark)`, and it is **not applied the same way twice**:
  - `ExhibitFrame` chip and `CoachMarkOverlay`: blur **and** `glassFill` (correct).
  - `DuplicateGroupCard` result strip: blur **without** the tint, under `onGlass` and `patinaOnGlass` text. Over a white photo the only thing under that text is a translucent dark material, so the 4.5:1 the glass tests prove for the strip is **not** guaranteed here.
  - `RoomSummaryView` (three badges on thumbnails): `glassFill` **without** a blur.
- `UndoPill` uses `.ultraThinMaterial` in a capsule over the canvas, not over a photo. It follows the appearance on purpose and stays as it is.

### 3.5 What a retune must not break

1. **Contrast tests that read the neutrals.** `ThemePaletteTests` requires `textPrimary` at least 7:1 and `textSecondary` and `textTertiary` at least 4.5:1 on canvas, surface and raised in all four looks; the eight family accents and four role colors at 4.5:1 on canvas and surface in Light, at 3:1 (originals) or 4.5:1 (added hues and roles) in Dark; the roles also on raised and on their own tint. Every ground this work adds or moves must pass the same.
2. **Tests that pin today's values.** `classicLightIsTheParchmentFromTheMockup` pins Classic Light's canvas (`#F4F4EC`) and `verdigrisDarkKeepsItsSurfacesAndHasHintTextThatCanBeRead` pins Verdigris Dark's canvas, surface, raised and hairline. D13 changes those values on purpose, so 7a **replaces** these two with tests that pin the new values and the ratio rules of section 5.1. This is the owner's decision applied to a test, not a test weakened to pass; the replacements are stricter (they pin the ratios, not only the hex).
3. **The widget copy and the guard.** `ios/PurgeQuestWidget/WidgetPalette.swift` is a copy of the Classic palette, and `tools/ci/repo_guard.py` (check 8) fails the build if `canvasTop`, `surface`, `hairline`, `amber`, `sapphire`, `crimson` or `emerald` differ from `ThemePalette.swift`, or if the widget's text falls under its floors. So 7a must change `WidgetPalette.swift` in the same commit as every Classic token it touches (Classic `canvasTop`, `hairline`, and the shared `amber`), or the guard job fails.

## 4. Architecture

The shape the combat card and atmosphere work used: **pure, Foundation-only models decide every number; thin views draw them.** The pure files join the Linux harness (`tools/swift_harness/run.sh`, job `swift-pure-logic`) so their tests run in seconds without a Mac runner; the views are checked by the existing UI tour and by build-and-analyze. Three PRs, each readable on its own and each leaving `main` consistent:

| PR | Name | What lands |
|---|---|---|
| 7a | Elevation | The neutrals' retune, the `Elevation` rule, `DungeonPanelBackground(elevation:)`, the overlay treatment, the radii fold, the migration of hand-built panels, repo-guard lints |
| 7b | Typography | The `TypeRole` map, Cinzel cut to three roles, `eyebrow` and `figure` styles, the `caption2` migration, repo-guard lints |
| 7c | Material | `GlassBackground`, the three photo-overlay sites moved onto it, the one site that lacked its tint fixed |

7a comes first because it changes the grounds every later check measures against. 7b and 7c do not depend on each other.

## 5. 7a: elevation

### 5.1 The ladder and what each step must satisfy

Four steps. **The numbers below are acceptance criteria**, pinned by tests, not suggestions.

| Step | Where | Light | Dark |
|---|---|---|---|
| `canvas` | The screen | Darker than the card | The ground |
| `surface` | A card, a panel | The lightest ground; separated from the canvas by **1.19:1** and a warm shadow | At least **1.15:1** over the canvas (Classic keeps its 1.20) and a lit edge |
| `raised` | A stage, a well or a chip inside a card | As today: a little darker than the card (at least 1.16:1) | At least today's, and as light as the dimmest text tier allows (5.2) |
| `overlay` | A sheet; the pinned commit and done bars | The card's own color, lifted by a larger warm shadow | The `raised` value, told apart by a lit edge and a hairline (5.2) |
| `hairline` (the edge of any step) | | **1.69:1** over the card | **1.86:1** over the card |

### 5.2 What the measurements allow (feasibility)

Done on the real palette (`ThemePalette.swift`) with the contrast tests' own floors:

- **Light is feasible in both palettes**, with one side effect. Darkening the canvas to give the card 1.19:1 drops two Light accents just under 4.5:1 on it (`amber` 4.40, `jade` 4.20). Deepening them by at most five 8-bit levels in one channel restores 4.5:1 and cannot be seen. `canvasTop` (the top of the canvas gradient, today a touch lighter than the canvas) must move with the canvas, or the card would vanish at the top of the screen (the card over the old `canvasTop` would be about 1.01:1).
- **Dark is feasible** and changes little: Classic Dark's canvas, card and raised are already past the targets, so only its hairline moves. Verdigris Dark is the one that needs a lighter step: its canvas darkens a little, and its raised step lifts from 1.11:1 to about 1.13:1.
- **The assessment's `overlay` step (1.45:1 over the card in Dark) is not reachable.** The dimmest text tier fixes a ceiling: `textTertiary` holds 4.5:1 only up to a ground 1.19:1 over the card in Classic Dark and 1.14:1 in Verdigris Dark. At the assessment's 1.45:1 it measures 3.71:1 and 3.53:1. So in Dark the overlay cannot be lighter than `raised` by a visible margin. D12 is kept as a *step with its own treatment* (a stronger lit edge, a hairline, and the system's own dimming behind a sheet) rather than as a new color; see open question O1 for the alternative (lifting the dim text tiers).

Candidate values, computed with the tests' floors and checked to break none of them (the plan recomputes and pins the exact hex; ratios are what the tests assert):

| Look | Canvas | `canvasTop` | Raised | Hairline | Other |
|---|---|---|---|---|---|
| Classic Light | `#F4F4EC` → `#E7E7DF` | `#F9F9F2` → `#ECECE5` | unchanged (1.16) | `#D9D4C0` → `#C8C3B1` | `amber` `#8A6210` → about `#856210`; `jade` `#0E7A6C` → about `#0E746A` |
| Verdigris Light | `#EEF2EA` → `#E4E8E0` | `#F4F7F1` → `#EAEDE7` | unchanged (1.19) | `#CCD6C7` → `#BDC6B8` | the same two accents (they are shared) |
| Classic Dark | unchanged (1.20) | unchanged | unchanged (1.17) | `#45433F` → `#54524D` | none |
| Verdigris Dark | `#0C1512` → `#09110E` | `#080F0C` → `#060C09` | `#1B2A24` → about `#1C2B25` | `#263730` → about `#374E45` | none |

Resulting ratios: card over canvas 1.19 / 1.19 / 1.20 / 1.15; hairline over card 1.69 / 1.69 / 1.86 / 1.86; no text or accent floor broken in any look (the Verdigris Dark hairline lands one 8-bit level under 1.86 in the first pass; the plan rounds it up).

### 5.3 The pure rule: `Elevation`

`Models/Elevation.swift` (Foundation-only, in the harness). It is data and no drawing:

```swift
nonisolated enum Elevation: CaseIterable { case canvas, surface, raised, overlay }
```

and, per step and per appearance, the values a view needs: which `ThemePair` fills it (`overlay` maps to `surface` in Light and `raised` in Dark), the lit-edge alpha, the shadow (color alpha, radius, `LightSource` depth) and whether a shadow exists at all. Dark's shadow is **zero for every step** (D14). Tests pin: the table is total; no Dark step has a shadow; Light's shadow grows with the step (`surface` < `overlay`); and the four ratio rules of 5.1 for both palettes and both appearances, computed from `ThemePalette` so a future retune that breaks a step fails a test.

### 5.4 The view: `DungeonPanelBackground(elevation:)`

`DungeonPanelBackground` gains `elevation: Elevation = .surface` and reads everything from the rule above. Its current parameters stay (`cornerRadius`, `accent`, `fillOpacity`, `elevated`), so the 23 existing uses do not change. What it draws:

- **Light:** the fill, the `LightSource` sheen as today, the hairline at 1.69:1, and a **warm** shadow (the palette's `lightVignetteTint`, not black) at the step's alpha and offset by `LightSource.shadowOffset(depth:)`.
- **Dark:** the fill, a **lit edge** (a one-point inner line, white at about 6%, on the lit side, via the existing `.litEdge` shape and `LightSource`), the hairline at 1.86:1, **no shadow**.

`raised` is drawn flat (no shadow, no sheen) in both appearances: it sits *inside* a card, as a well in Light and a lighter inset in Dark.

### 5.5 Sheets and the pinned bars

A small `.dungeonSheet()` modifier applies `presentationBackground` with the `overlay` color and `presentationCornerRadius(DungeonRadius.hero)`, and is used at the nine presentation sites. The two pinned bars (`RoomSummaryView.commitBar`, `LevelUpLookView.doneBar`) draw `overlay`: its fill, a top hairline, and (Light) an upward warm shadow. The system keeps dimming the screen behind a sheet; **no new scrim is drawn** (the 35 existing `black.opacity` sites are not touched).

### 5.6 Radii (D15)

Fold 10 to 12 (72 sites), 9 to 8 (4) and 14 to 12 (4): 80 sites, at most a 2 pt visible change. The 6 pt (9) and 5 pt (4) literals are small inline marks (bars, dots, tags); the plan's survey gives each one `DungeonRadius.chip` or a `Capsule`. After the fold, no view file uses a radius literal.

### 5.7 Migration of the hand-built panels

Not all 65 `dungeonStone` fills are panels: some are a progress track, a swatch or a chip. The plan's first task is a **per-site triage** (panel, well, or legitimately flat), then migration by screen family in this order, one commit each so the tour can be read per family: Combat (`CombatView`, `RoomSummaryView`), Hero (`HeroForgeView`, `HeroTabView`, `ForgeGearViews`, `IdentityPickers`, `CharacterAvatarView`), Shop, and the rest. A site the triage marks "legitimately flat" gets a one-line comment and stays.

### 5.8 Lints and tests

Added to `tools/ci/repo_guard.py` (Python, seconds, no Mac runner), as the assessment proposes (its section 12):

1. No `.cornerRadius(` or `RoundedRectangle(cornerRadius:` with a numeric literal in `ios/PurgeQuest/Views` (use `DungeonRadius`).
2. No new hand-built panel: `.fill(Color.dungeonStone` or `.fill(.dungeonStone` followed by a `dungeonAsh` stroke outside `DungeonSurface.swift`. It starts as a per-file **ceiling** equal to what the triage leaves, so it can only go down, and the plan ends it at zero outside the allow-list.
3. Repo guard check 8 keeps passing (the widget copy changes in the same commit).

Harness tests: `ElevationTests` (5.3) and the replacements for the two pinned-hex tests (3.5).

## 6. 7b: typography

### 6.1 The map

`DungeonFont` keeps **three** Cinzel roles, named as in 7.4, and the old names stay as deprecated aliases until the last family is migrated (then they are deleted, not kept) so the migration can be one family per commit:

| Role | Face and size | Replaces (uses) |
|---|---|---|
| `display` | Cinzel Bold 34 / 40 | `dungeonScreenTitle` 30 (5) |
| `title` | Cinzel SemiBold 22 / 28 | `dungeonTitle` 24 (10), `dungeonHeader` 17 (13) |
| `plate` | Cinzel Bold 17 / 22, +0.4 | `dungeonButton` 17 (1) |

Moved to SF, because small Cinzel capitals are the legibility problem the assessment's A-05 names:

| Style | Face and size | Replaces |
|---|---|---|
| `eyebrow` | SF 12 / 16, semibold, +1.0 tracking, capitals | `dungeonCaption` 12 (8) |
| `subhead` semibold | SF 15 / 20 | `dungeonTileTitle` 15 (1, the Bestiary family tile) |

The wordmark (`dungeonDisplay` 44, one use, `EmblemView`) is a logo, not text. It becomes a named constant `wordmark` beside the roles, not a fourth role (open question O2). `Font.dungeon(_:relativeTo:)` has no caller and is deleted. `Cinzel-Regular` is then unused: the plan removes its registration and data asset after checking that nothing else loads it, and updates `docs/CREDITS.md` if it lists the faces.

All styles keep scaling with Dynamic Type (`relativeTo:`), as today.

### 6.2 The pure table

`Models/TypeRole.swift` (in the harness) holds the table above as data: size, line height, weight, tracking, capitals, and the Dynamic Type text style each one scales with. `DungeonFont` reads from it, so the numbers exist once. Tests pin the table, that no role is under 12 pt, and that the three Cinzel roles are the only entries with a Cinzel face.

### 6.3 Figures

A `figure` style set (large 34, medium 22, small 15; SF, tabular digits, bold) for numbers that must be bigger than their label (rule 6). The 31 hand-built sites are migrated where a screen is touched by the family commits, not in a sweep. *This one was not among the seven questions; it is in because rule 6 already asks for it and the assessment's 7.4 lists it. O3 lets the owner drop it.*

### 6.4 `caption2` to `pqMeta` (D17)

All 49 sites move from `.caption2` (11 pt) to `pqMeta` (12 pt, Dynamic Type's `.caption`). At 12 pt some Forge gear rows and duplicate-card rows will wrap; the fix is layout (a second line, a shorter label, a flexible stack), **never a smaller size and never `minimumScaleFactor` below the 12 pt floor**. The plan lists the worst files first (`HeroForgeView`, `DuplicateGroupCard`, `FamilyDetailView`, `SwipeMediaCard`) and checks each against the tour at the default and at the largest Dynamic Type size the UI tests already use.

### 6.5 Lints

In `repo_guard.py`: no `.caption2` in `ios/PurgeQuest/Views`; no `Font.custom` outside `DungeonFont.swift`; no `.system(size:)` under 12 pt, and none outside an allow-list of the files that hold the 22 icon-glyph sites.

## 7. 7c: material

### 7.1 One glass

`GlassBackground(in: shape)` in `Views/Components`, one view that is the blur **and** the tint together: `BlurEffectView(style: .systemUltraThinMaterialDark)` under `Color.glassFill` (the existing `ThemePalette.Glass.fill` at 0.82). It follows neither palette nor appearance, as `ThemePalette.Glass` already says.

**A point where D18 cannot be taken literally.** The assessment's "20 pt blur" cannot be set: `UIVisualEffectView` and SwiftUI `Material` expose no blur radius, and drawing one ourselves would mean a Core Image or Metal pass (D8). The token is therefore the system's dark ultra-thin material plus the tint, and **what is pinned is the tint and the contrast it guarantees**, which is what keeps text readable (a white photo under 82% of `#080C0A` is the worst ground, whatever the blur is). The blur is for looks, the tint is for legibility.

### 7.2 What moves

| Site | Today | After |
|---|---|---|
| `ExhibitFrame.chipText` | blur + tint (ZStack) | `GlassBackground` |
| `CoachMarkOverlay` | blur + tint (ZStack) | `GlassBackground` |
| `DuplicateGroupCard` result strip | blur, **no tint** | `GlassBackground` (this closes the gap in 3.4) |
| `RoomSummaryView` three badges | tint, **no blur** | `GlassBackground` |
| `UndoPill` | `.ultraThinMaterial`, follows appearance | unchanged (not over a photo) |

`BlurEffectView` stays as the UIKit wrapper that `GlassBackground` uses.

### 7.3 Tests

No new contrast test is needed: `ThemePaletteTests` already proves every glass text color clears 4.5:1 over a white photo, and it keeps passing unchanged. What was missing was a way to know a strip *has* the tint, so 7c adds one lint to `repo_guard.py`: a view file that draws `onGlass`, `onGlassMuted`, `brassOnGlass` or `patinaOnGlass` text must also use `GlassBackground` (or `glassFill`) in the same file. The missing-tint case in 3.4 could not have passed it.

## 8. Invariants

1. **No motion.** Nothing here animates; rule 8 and the Reduce Motion gate are untouched.
2. **No new hue.** Every neutral stays in its family (Classic is neutral charcoal and parchment; Verdigris is green-black and sage). The retune moves lightness, not hue; `classicDarkIsNeutralCharcoalNotGreen` keeps passing.
3. **Both palettes, both appearances.** Every rule is stated and tested for all four looks.
4. **Contrast never goes down.** A step moves only if it is below its target; no ground that passes today may fall under the floors in 3.5.
5. **The guard and the widget agree** (3.5.3), in the same commit.
6. **One tested source of truth.** Numbers live in a pure file (`Elevation`, `TypeRole`, `ThemePalette.Glass`); views read them.

## 9. Verification and CI budget

- **The harness** (`swift-pure-logic`) runs `ElevationTests`, `TypeRoleTests` and the replaced palette tests on Linux in seconds. It is the only compile and test the author can run before CI, so each PR is pushed early and `build-and-analyze` is read first (there is no Swift toolchain in the authoring environment).
- **The tour** (`UI snapshots` and the in-job tour step) is how every look change is *seen*. Before and after contact sheets are taken from the `ui-snapshots` artifact for each PR, Light and Dark, and attached to the PR. The tour's main run uses the default palette (Classic); `testVerdigrisPalette` adds Verdigris in Light and Dark for the library, Bestiary, Armory and Settings. Verdigris elsewhere is judged on the ratio tests, which are exact, plus those shots.
- **Budget.** The `unit-tests` job took 52 m 49 s against its 60-minute cap on the last run (the tour is about 24 minutes of it). 7a and 7b add **no tour shots** beyond what exists (the retune is visible in the shots already taken); 7c may add one. A PR that would add more must say what it removes.
- **Not verifiable here, and said so in each PR:** how Light feels on a real device in daylight; the system sheet dimming behind a `presentationBackground`; Dynamic Type at the largest accessibility sizes on a device.

## 10. Risks

| Risk | Why | What limits it |
|---|---|---|
| Light retune changes every screen | The canvas darkens 13 levels (of 255) in Classic Light | The owner chose it (D13); one family per commit; tour before and after; the ratio rule is exact so a later nudge is one number |
| The amber and jade nudge touches the widget and brand text | Shared accents, and the widget copies `amber` | At most five levels in one channel; the guard fails the build if the widget copy is not updated in the same commit |
| `dungeonHeader` 17 to `title` 22 is a five-point jump at 13 sites | The assessment maps section headers to `title` | The tour decides: any dense panel where 22 pt wraps takes SF `headline` for that site, recorded in the plan (O2) |
| 12 pt text wraps rows that fit at 11 | D17 | Fix by layout, never by size; worst files first, checked at large Dynamic Type |
| The tour exceeds its budget | More shots, more minutes | None added in 7a and 7b |
| A `presentationBackground` behaves differently on a device than in CI | The simulator draws sheets differently | Said as unverified in the PR; one device check from the owner |
| A source-scan lint is too blunt and flags a legitimate flat fill | 65 sites, mixed use | Starts as a per-file ceiling from the triage, not a ban; a flat site carries a comment |

## 11. Out of scope

New hues or a third palette; any motion or glow change; Metal or a custom blur; the share card; haptics and sound; any screen or flow change; gameplay and economy; and the widget's own layout (only its palette copy changes, to stay equal to the app's).

## 12. Open questions for the owner

| # | Question | My default |
|---|---|---|
| O1 | In Dark the dim text tier caps how light a ground can be (5.2), so `overlay` cannot be the assessment's 1.45:1. Keep the text tiers and tell `overlay` apart by treatment, **or** lift the two dim text tiers in Dark to buy room for a lighter overlay? | **Keep the text tiers.** Lifting them changes every dim label in the app to gain a step that sits behind a system scrim anyway |
| O2 | The 44 pt wordmark and `dungeonHeader` at 22 pt: the wordmark as its own constant (not a fourth role), and section headers on `title`, falling back to SF `headline` only where the tour shows a wrap? | **Yes to both** |
| O3 | Include the `figure` styles (6.3), which were not among the seven questions? | **Include**, migrated as screens are touched, not in a sweep |

When the owner has read this and answered O1 to O3 (or accepted the defaults), the next step is the implementation plan (`superpowers:writing-plans`), one plan for 7a first, then 7b and 7c.
