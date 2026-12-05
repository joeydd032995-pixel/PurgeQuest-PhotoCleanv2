# Workstream 7a: Elevation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** plan, written 5 December 2026 at `bc69d83` (PR #57, the design spec, merged). Docs only; nothing in `ios/` is built by this PR. **Implementation starts when the owner says so.** Spec: `docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md` (amended in the same PR as this plan; section 8 says what changed and why).

**Goal:** Make every surface read as one lit, four-step system (canvas, surface, raised, overlay) in all four looks (Classic and Verdigris, Light and Dark): retuned neutrals with measured step contrast, one pure `Elevation` rule, one `DungeonPanelBackground(elevation:)`, floating bars and tips on the overlay step, three corner radii and no others, the constant hand-built panels moved onto the one panel, and repo-guard lints that keep it that way.

**Architecture:** The rule is data and arithmetic in a Foundation-only file (`Models/Elevation.swift`), so the Linux harness proves it. The palette retune is a values change in `ThemePalette.swift` (and its widget copy), proved by contrast and step tests. A thin SwiftUI adapter (`DungeonPanelBackground`, `DungeonBarBackground`) reads the rule. The radii fold and the panel migration are mechanical, one commit per family, and a repo-guard check with a ratchet baseline keeps them from growing back.

**Tech stack:** SwiftUI (iOS 18), Swift Testing, the Linux harness (`tools/swift_harness/run.sh`, job `swift-pure-logic`), GitHub Actions (`ios.yml`, `ui-snapshots.yml`, `repo-guard.yml`), Python 3 for `tools/ci/repo_guard.py`.

## Global constraints

Every task includes these.

- **No Swift toolchain exists in the authoring session.** CI is the only compile and test. Push early; read `build-and-analyze` (about 3 minutes) first, then `swift-pure-logic`, then the rest. `unit-tests` takes about 53 of its 60 minutes (the tour is about 24), so do not push again while it is the only job left to read unless a fix is needed.
- Never skip, disable or quarantine a test to get green. One re-run of a CI job at most.
- New pure Foundation files go in **both** lists in `tools/swift_harness/run.sh` (`for f` on line 17, `for t` on line 25). UIKit and SwiftData tests are CI-only.
- **Elevation per appearance (D14):** Light lifts with a shadow that falls along `LightSource`; Dark lifts with a lighter fill and a lit edge and **never casts a shadow**.
- **Every pair the rules name must hold in all four looks, measured:** ThemePaletteTests (text tiers at 7, 4.5 and 4.5 on canvas, surface and raised; step-down of 12 L* then 5 L*; accents; role colors), CardFXTests (text tiers at 4.5 at the torch's peak and the far corner, every environment and descent), repo_guard check 8 (the widget's copy of Classic, and its floors on `canvasTop` and `surface`).
- Rule 3 (one panel surface), rule 4 (three radii), rule 8 (no looping motion), D7 and D8 (no Metal, no Core Image blur): nothing here adds a fourth radius, a second panel, a looping animation or a shader.
- No visible player-facing word "spare" in Swift string literals (repo guard 17); "delete", not "purge", as an action (18).
- Typed locals in every SwiftUI `body` that does arithmetic or builds a gradient: the type checker has timed out on long chains in this app before (`DungeonPanelBackground.body` is the model).
- Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8`. PR descriptions end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)` and the session link. Develop on `claude/zealous-mccarthy-9f93zz`. Only `gh api` REST works (PR bodies go in a JSON file passed with `--input`).
- The untracked `ios/PurgeQuest/.plugin-config/ai-pair-programming.json` stays excluded; do not commit it.
- One PR for 7a, ready for review, nothing merged without the owner's explicit ask.

---

## 1. Decisions this plan carries out

| # | Decision (owner, 5 December 2026) | Where it lands |
|---|---|---|
| D12 | A fourth step, `overlay`, for things that float | Tasks 1, 3, 4 |
| D13 | Raise the step contrast and the hairline to the assessment's targets in all four looks | Task 2 |
| D14 | Dark depth is a lit edge and a lighter step; no Dark drop shadow | Tasks 1, 3 |
| D15 | Fold radii into 8, 12 and 16, and add a test that bans a new literal | Task 5 |
| O1 | Keep the dim text tiers; tell Dark `overlay` apart by treatment, not by lifted text | Task 1 (overlay is `raised` in Dark, with a stronger lit edge) |

D16 to D18 and O2 and O3 belong to 7b and 7c, which follow 7a (section 7).

## 2. What the code does today (read at `bc69d83`)

| Fact | Where |
|---|---|
| The panel: `DungeonPanelBackground(cornerRadius:accent:fillOpacity:elevated:)` fills `Color.dungeonStone`, a sheen (Dark 0.045, Light 0.35), a 1 pt `dungeonAsh` border and a shadow (Dark black 0.32, Light black 0.07, radius 8, depth 3). 23 call sites. | `Views/Components/DungeonSurface.swift:24-52` |
| Radii: `DungeonRadius` has chip 8, card 12, hero 16, but **182 view sites write a literal**: 3 (1), 4 (1), 5 (3), 6 (9), 8 (44), 9 (4), 10 (72), 12 (42), 14 (2), 16 (6), in 23 files. Two `14 * u` expressions in `MiniAvatar+Identity.swift` are sprite geometry. | `grep -rE "cornerRadius:\s*[0-9]+" ios/PurgeQuest/Views` |
| Hand-built panels: `Color.dungeonStone` or `dungeonStoneLight` appears **65 times in 23 view files** (HeroForgeView 10, ShopView 9, CombatView 8, IdentityPickers 4, CharacterAvatarView 4, the rest 3 or fewer). | `grep -rcE "\bdungeonStone(Light)?\b"` |
| The commit bar is `Color.dungeonStone` with a 1 pt `dungeonAsh` rule on top. The Level up look "Done" bar is `.background(.bar)`, a material, so the two bars do not match. | `RoomSummaryView.swift:268-272`, `LevelUpLookView.swift:188` |
| The glossary tip builds its own `RoundedRectangle(cornerRadius: 10)` panel. | `GlossaryTip.swift:38-43` |
| `ThemeNeutrals` has `canvas`, `canvasTop`, `surface`, `surfaceRaised`, `hairline`, three text tiers and `onAccent`. There is no overlay. | `Models/ThemePalette.swift:80-110` |
| The widget keeps a copy of Classic's `canvasTop`, `surface`, `hairline`, `textPrimary`, `textSecondary` and `amber`; repo_guard check 8 fails if they drift from `ThemePalette.classic`. | `PurgeQuestWidget/WidgetPalette.swift:19-28`, `tools/ci/repo_guard.py:127-210` |
| Two existing tests hold a Light canvas to "is light" with a threshold the retune crosses, so each has to move with the values (Task 2). `DesignSystemTests.canvasIsLightInLightAndDarkInDark` asserts the Light canvas's **red channel is above 0.9** (Verdigris Light's new canvas has 0.894). `ThemePaletteTests.canvasFlipsBetweenModes` asserts its **relative luminance is above 0.8** (the new canvases measure 0.787 and 0.796). Neither is a design rule: both only mean "light". A sweep of every test and tool for the neutrals (`grep -rln "ThemePalette\|neutrals\|hairline" ios/PurgeQuestTests ios/PurgeQuestUITests tools`) finds no other threshold on them. | `PurgeQuestTests/DesignSystemTests.swift:50-53`, `PurgeQuestTests/ThemePaletteTests.swift:223` |
| Harness: 524 tests in 40 suites (README line 262). | `README.md:262` |

## 3. The values (all verified)

Every value below was derived and checked in a script that replays `ThemePaletteTests`, `CardFXTests` (torch peak, far corner, every environment and descent) and repo_guard check 8 against the new numbers: no constraint fails. The shared Light accents (`amber`, `jade`) take the deeper of the two themes' fits so one value serves both.

| Token | Old | New |
|---|---|---|
| Classic Light `canvas` | `F4F4EC` | `E6E6DE` |
| Classic Light `canvasTop` | `F9F9F2` | `EBEBE4` |
| Classic Light `hairline` | `D9D4C0` | `C7C3B0` |
| Classic Light `textSecondary` | `5A574A` | `565347` |
| Classic Light `textTertiary` | `6B6859` | `646153` |
| Verdigris Light `canvas` | `EEF2EA` | `E4E8E0` |
| Verdigris Light `canvasTop` | `F4F7F1` | `EAEDE7` |
| Verdigris Light `hairline` | `CCD6C7` | `BCC6B8` |
| Verdigris Light `textTertiary` | `596A62` | `54655D` (`textSecondary` unchanged) |
| Classic Dark `hairline` | `45433F` | `54524D` (nothing else) |
| Verdigris Dark `canvas` | `0C1512` | `09100E` |
| Verdigris Dark `canvasTop` | `080F0C` | `060B09` |
| Verdigris Dark `hairline` | `263730` | `394E46` |
| Shared Light `amber` | `8A6210` | `865F0F` |
| Shared Light `jade` | `0E7A6C` | `0D7366` |
| `surface`, `surfaceRaised`, `textPrimary`, every Dark text tier, every other accent | unchanged | unchanged |

Resulting step contrast (WCAG ratio, the number the tests pin):

| | Classic Light | Verdigris Light | Classic Dark | Verdigris Dark |
|---|---|---|---|---|
| card on canvas, before / after | 1.06 / **1.200** | 1.09 / **1.192** | 1.20 / **1.196** | 1.12 / **1.156** |
| hairline on card, before / after | 1.42 / **1.693** | 1.44 / **1.693** | 1.47 / **1.862** | 1.32 / **1.863** |
| raised on card (unchanged) | 1.165 | 1.190 | 1.167 | 1.112 |
| card on `canvasTop` (Light) | 1.145 | 1.135 | n/a | n/a |

Light text on the new canvases, worst case: Classic `textSecondary` 6.14, `textTertiary` 4.96; Verdigris `textTertiary` 4.98; `amber` 4.58 and `jade` 4.57 on Classic's canvas (the floor is 4.5).

---

## File structure

| File | Task | Responsibility |
|---|---|---|
| `ios/PurgeQuest/Models/Elevation.swift` (new) | 1 | The four steps and, per appearance: fill, shadow, lit-edge alpha, sheen alpha. `ThemeNeutrals.overlay`. Foundation only. |
| `ios/PurgeQuestTests/ElevationTests.swift` (new) | 1, 2 | The table, the mappings, and the step contrast rules |
| `tools/swift_harness/run.sh` | 1 | `Models/Elevation` in the `for f` list, `ElevationTests` in the `for t` list |
| `ios/PurgeQuest/Models/ThemePalette.swift` | 2 | The new values (lines 122-147, 158, 165) |
| `ios/PurgeQuestWidget/WidgetPalette.swift` | 2 | The same Classic values, in the same commit |
| `ios/PurgeQuestTests/ThemePaletteTests.swift` | 2 | Replace two pin tests, add one for the deepened Light text and accents, loosen the "canvas is light" luminance floor |
| `ios/PurgeQuestTests/DesignSystemTests.swift` | 2, 3 | The "canvas is light" red-channel floor; a token test for `dungeonFill` |
| `ios/PurgeQuest/Extensions/Color+Theme.swift` | 3 | `dungeonOverlay`, `dungeonFill(_:)`, `dungeonShadowInk` |
| `ios/PurgeQuest/Views/Components/DungeonSurface.swift` | 3 | `DungeonPanelBackground(elevation:)` |
| `ios/PurgeQuest/Views/Components/DungeonBar.swift` (new) | 4 | `DungeonBarBackground`, the floating bar's ground |
| `RoomSummaryView.swift`, `LevelUpLookView.swift`, `GlossaryTip.swift` | 4 | Use the overlay |
| 23 files under `ios/PurgeQuest/Views` | 5 | Radius literals become `DungeonRadius.*` |
| About 14 files under `ios/PurgeQuest/Views` | 6 | The constant panels become `DungeonPanelBackground` |
| `tools/ci/repo_guard.py`, `tools/ci/ui_lint_baseline.json` (new) | 5, 6 | Check 19: no radius literal of 5 or more; a ratchet on hand-built stone fills |
| `README.md`, `docs/design/DESIGN_SYSTEM.md`, `docs/design/UI_ASSESSMENT.md` | 7 | Counts, rules 3 and 4, the 7.6 amendment note |

---

### Task 1: The pure `Elevation` rule

**Files:**
- Create: `ios/PurgeQuest/Models/Elevation.swift`
- Create: `ios/PurgeQuestTests/ElevationTests.swift`
- Modify: `tools/swift_harness/run.sh` (line 17 list, line 25 list)

**Interfaces:**
- Consumes: `ThemeNeutrals`, `ThemePair`, `ThemePalette.neutrals(for:)`, `ColorTheme.allCases` (all Foundation-only, already in the harness).
- Produces, for Tasks 3 and 4:
  - `nonisolated struct ElevationShadow: Equatable, Sendable { let alpha: Double; let radius: Double; let depth: Double }`
  - `nonisolated enum Elevation: CaseIterable, Hashable, Sendable { case canvas, surface, raised, overlay }` with
    `func fill(in neutrals: ThemeNeutrals) -> ThemePair`, `func shadow(isDark: Bool) -> ElevationShadow?`, `func litEdgeAlpha(isDark: Bool) -> Double`, `func sheenAlpha(isDark: Bool) -> Double`
  - `nonisolated extension ThemeNeutrals { var overlay: ThemePair }` (`nonisolated` because the app target's default isolation is MainActor and `Elevation.fill(in:)` is nonisolated; `LookRecolor.swift` and `Hero+RaceUnlocks.swift` use the same prefix)

- [ ] **Step 1: Write the failing tests**

Create `ios/PurgeQuestTests/ElevationTests.swift`:

```swift
//
//  ElevationTests.swift
//  PurgeQuestTests
//
//  The four steps a surface can sit on, and (Task 2) how far apart the steps are in every look. Foundation-only, so
//  these run in the Linux harness. Design: docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md.
//

import Testing
import Foundation
@testable import PurgeQuest

struct ElevationTests {

    // MARK: The table

    @Test func thereAreFourStepsInOrder() {
        #expect(Elevation.allCases == [.canvas, .surface, .raised, .overlay])
    }

    @Test(arguments: Elevation.allCases)
    func darkNeverCastsAShadow(step: Elevation) {
        #expect(step.shadow(isDark: true) == nil, "\(step): Dark lifts with a lighter fill and a lit edge (D14)")
    }

    @Test func lightShadowsGrowWithTheStepAndOnlyFloatingThingsHaveOne() throws {
        #expect(Elevation.canvas.shadow(isDark: false) == nil)
        #expect(Elevation.raised.shadow(isDark: false) == nil, "a well sits in its card; it does not float")
        let surface = try #require(Elevation.surface.shadow(isDark: false))
        let overlay = try #require(Elevation.overlay.shadow(isDark: false))
        #expect(surface == ElevationShadow(alpha: 0.12, radius: 8, depth: 3))
        #expect(overlay == ElevationShadow(alpha: 0.16, radius: 20, depth: 8))
        #expect(overlay.alpha > surface.alpha)
        #expect(overlay.radius > surface.radius)
        #expect(overlay.depth > surface.depth)
    }

    @Test func theLitEdgeIsDarkOnlyAndStrongerOnTheOverlay() {
        for step in Elevation.allCases {
            #expect(step.litEdgeAlpha(isDark: false) == 0, "\(step): Light lifts with a shadow, not an edge")
        }
        #expect(Elevation.canvas.litEdgeAlpha(isDark: true) == 0)
        #expect(Elevation.raised.litEdgeAlpha(isDark: true) == 0)
        #expect(Elevation.surface.litEdgeAlpha(isDark: true) == 0.06)
        #expect(Elevation.overlay.litEdgeAlpha(isDark: true) == 0.10)
    }

    @Test func theSheenKeepsTodaysValuesOnPanelsAndIsAbsentElsewhere() {
        for step in [Elevation.surface, .overlay] {
            #expect(step.sheenAlpha(isDark: true) == 0.045, "\(step)")
            #expect(step.sheenAlpha(isDark: false) == 0.35, "\(step)")
        }
        for step in [Elevation.canvas, .raised] {
            #expect(step.sheenAlpha(isDark: true) == 0, "\(step)")
            #expect(step.sheenAlpha(isDark: false) == 0, "\(step)")
        }
    }

    // MARK: Fills

    @Test(arguments: ColorTheme.allCases)
    func everyStepFillsFromItsNeutral(theme: ColorTheme) {
        let n = ThemePalette.neutrals(for: theme)
        #expect(Elevation.canvas.fill(in: n) == n.canvas)
        #expect(Elevation.surface.fill(in: n) == n.surface)
        #expect(Elevation.raised.fill(in: n) == n.surfaceRaised)
        #expect(Elevation.overlay.fill(in: n) == n.overlay)
    }

    @Test(arguments: ColorTheme.allCases)
    func theOverlayIsTheCardInLightAndTheWellInDark(theme: ColorTheme) {
        let n = ThemePalette.neutrals(for: theme)
        #expect(n.overlay.light == n.surface.light, "\(theme) Light: it floats by its shadow, so it keeps the card's fill")
        #expect(n.overlay.dark == n.surfaceRaised.dark, "\(theme) Dark: it floats by being a step lighter, with a stronger lit edge")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func theOverlayIsAGroundTheExistingTextRulesAlreadyCover(theme: ColorTheme, isDark: Bool) {
        // The overlay adds no new color, so every floor that holds on canvas, surface and raised holds on it. This pins
        // that: if someone gives it a color of its own, the text and accent tests must be extended to it first.
        let n = ThemePalette.neutrals(for: theme)
        let overlay = n.overlay.resolved(isDark: isDark)
        let covered = n.textBackgrounds.contains { $0.pair.resolved(isDark: isDark) == overlay }
        #expect(covered, "\(theme) overlay (dark: \(isDark)) is not one of the grounds the text rules are measured on")
        for text in [n.textPrimary, n.textSecondary, n.textTertiary] {
            #expect(text.resolved(isDark: isDark).contrast(with: overlay) >= 4.5)
        }
    }
}
```

- [ ] **Step 2: Add both files to the harness lists**

In `tools/swift_harness/run.sh`, line 17, add `Models/Elevation` after `Models/SampleCards` (the end of the list), and on line 25 add `ElevationTests` after `SampleCardsTests`:

```bash
sed -i 's#Models/SampleCards; do#Models/SampleCards Models/Elevation; do#' tools/swift_harness/run.sh
sed -i 's#OnboardingTapCountTests SampleCardsTests; do#OnboardingTapCountTests SampleCardsTests ElevationTests; do#' tools/swift_harness/run.sh
grep -c "Models/Elevation\|ElevationTests" tools/swift_harness/run.sh
```

Expected: `2` (one line each).

- [ ] **Step 3: Write the rule**

Create `ios/PurgeQuest/Models/Elevation.swift`:

```swift
//
//  Elevation.swift
//  PurgeQuest
//
//  The four steps a surface can sit on, and what each is made of in each appearance. Foundation-only, so the rules (which
//  fill, whether a shadow falls, how bright the lit edge is) run in the Linux harness; the SwiftUI side is
//  `DungeonPanelBackground(elevation:)` and `DungeonBarBackground`.
//
//    canvas   the screen
//    surface  a card or panel
//    raised   a well or chip inside a card
//    overlay  something that floats above the screen: a bottom bar, the glossary tip. Not a sheet's ground.
//
//  Light lifts with a shadow that falls along the torch's light (`LightSource`). Dark lifts with a lighter fill and a lit
//  edge and never casts a shadow (D14): black on near-black is invisible and only dirties the glow.
//
//  Design: docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md, section 5.
//

import Foundation

/// A drop shadow: how dark, how soft (blur radius, in points) and how far it falls (the `depth` of
/// `LightSource.shadowOffset(depth:)`, so it falls the way the torch's light travels).
nonisolated struct ElevationShadow: Equatable, Sendable {
    let alpha: Double
    let radius: Double
    let depth: Double
}

nonisolated enum Elevation: CaseIterable, Hashable, Sendable {
    case canvas
    case surface
    case raised
    case overlay

    /// The fill of this step for a palette: a token that resolves per appearance.
    func fill(in neutrals: ThemeNeutrals) -> ThemePair {
        switch self {
        case .canvas:  return neutrals.canvas
        case .surface: return neutrals.surface
        case .raised:  return neutrals.surfaceRaised
        case .overlay: return neutrals.overlay
        }
    }

    /// The shadow this step casts, or nil for none. Dark never casts one. In Light only the card and the overlay do:
    /// the canvas is the ground the shadows fall on, and a well sits inside its card.
    func shadow(isDark: Bool) -> ElevationShadow? {
        if isDark { return nil }
        switch self {
        case .canvas, .raised: return nil
        case .surface:         return ElevationShadow(alpha: 0.12, radius: 8, depth: 3)
        case .overlay:         return ElevationShadow(alpha: 0.16, radius: 20, depth: 8)
        }
    }

    /// The white of the lit edge (a 1 pt rim along `LightSource.highlightPoints()`), Dark only. Light uses its shadow.
    func litEdgeAlpha(isDark: Bool) -> Double {
        guard isDark else { return 0 }
        switch self {
        case .canvas, .raised: return 0
        case .surface:         return 0.06
        case .overlay:         return 0.10
        }
    }

    /// The faint sheen from the lit corner that panels have always had: the same two numbers as before this rule existed.
    func sheenAlpha(isDark: Bool) -> Double {
        switch self {
        case .canvas, .raised: return 0
        case .surface, .overlay: return isDark ? 0.045 : 0.35
        }
    }
}

nonisolated extension ThemeNeutrals {
    /// The fill of a floating surface. It adds no color to the palette: in Light it is the card's fill (it floats by
    /// its shadow, and a card on a card would vanish), in Dark it is the well's fill, one step lighter than the card.
    /// Dark's text tiers hold 4.5:1 only up to about 1.19:1 over the card, so Dark cannot go lighter than this without
    /// lifting the dim text, which the owner chose not to do (O1).
    var overlay: ThemePair {
        ThemePair(light: surface.light, dark: surfaceRaised.dark)
    }
}
```

- [ ] **Step 4: Push and read CI**

```bash
git add ios/PurgeQuest/Models/Elevation.swift ios/PurgeQuestTests/ElevationTests.swift tools/swift_harness/run.sh
git commit -m "feat(elevation): the four-step rule as pure data, with tests

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
git push -u origin claude/zealous-mccarthy-9f93zz
```

Read `build-and-analyze`, then `swift-pure-logic`. Expected: the harness log ends with `Test run with N tests in 41 suites passed`; `ElevationTests` is the new suite, and `theOverlayIsAGroundTheExistingTextRulesAlreadyCover` passes four times (two themes, two appearances) because overlay is `surface` in Light and `raised` in Dark.

---

### Task 2: The neutrals retune and the step rules

**Files:**
- Modify: `ios/PurgeQuest/Models/ThemePalette.swift` (classic 122-133, verdigris 136-147, amber 158, jade 165)
- Modify: `ios/PurgeQuestWidget/WidgetPalette.swift` (lines 21, 23, 25, 28)
- Modify: `ios/PurgeQuestTests/ThemePaletteTests.swift` (replace `verdigrisDarkKeepsItsSurfacesAndHasHintTextThatCanBeRead` at about 242 and `classicLightIsTheParchmentFromTheMockup` at about 266; add one test)
- Modify: `ios/PurgeQuestTests/DesignSystemTests.swift` (line 52)
- Modify: `ios/PurgeQuestTests/ElevationTests.swift` (add the step rules)

**Interfaces:**
- Consumes: `Elevation`, `ThemeNeutrals.overlay` (Task 1).
- Produces: the section 3 values as `ThemePalette.classic`, `.verdigris`, `.amber`, `.jade`; the step rules as tests.

- [ ] **Step 1: Write the failing step tests**

Append inside `struct ElevationTests` in `ios/PurgeQuestTests/ElevationTests.swift` (before the closing brace):

```swift
    // MARK: How far apart the steps are, measured (D13)

    private func ratio(_ a: ThemePair, _ b: ThemePair, isDark: Bool) -> Double {
        a.resolved(isDark: isDark).contrast(with: b.resolved(isDark: isDark))
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func aCardLiftsOffTheCanvas(theme: ColorTheme, isDark: Bool) {
        // Before: 1.06 / 1.09 in Light, 1.20 / 1.12 in Dark. Verdigris Dark's floor is lower: its ground is already close to
        // black, and lifting its card instead would carry the raised step up with it, which the dim text's 4.5:1 on the wells forbids.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = (isDark && theme == .verdigris) ? 1.15 : 1.19
        let got = ratio(n.surface, n.canvas, isDark: isDark)
        #expect(got >= floor, "\(theme) card on canvas is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func theHairlineDrawsTheCardEdge(theme: ColorTheme, isDark: Bool) {
        // Before: 1.32 to 1.47 in all four looks, which is why card edges read as nothing.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = isDark ? 1.86 : 1.69
        let got = ratio(n.hairline, n.surface, isDark: isDark)
        #expect(got >= floor, "\(theme) hairline on card is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func aWellStillSeparatesFromItsCard(theme: ColorTheme, isDark: Bool) {
        // Unchanged by 7a: raising it further would break the dim text's 4.5:1 on it. The test keeps it from sliding.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = isDark ? 1.11 : 1.16
        let got = ratio(n.surfaceRaised, n.surface, isDark: isDark)
        #expect(got >= floor, "\(theme) raised on card is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases)
    func theCanvasGradientRunsTheRightWayInEachAppearance(theme: ColorTheme) {
        // The canvas gradient starts at `canvasTop`. Dark: darker than the canvas, so the torch has something to light.
        // Light: between the canvas and the card, so the card still lifts off the top of the screen.
        let n = ThemePalette.neutrals(for: theme)
        #expect(n.canvasTop.dark.relativeLuminance < n.canvas.dark.relativeLuminance, "\(theme) Dark")
        #expect(n.canvasTop.light.relativeLuminance > n.canvas.light.relativeLuminance, "\(theme) Light")
        #expect(n.canvasTop.light.relativeLuminance < n.surface.light.relativeLuminance, "\(theme) Light")
        let got = ratio(n.surface, n.canvasTop, isDark: false)
        #expect(got >= 1.13, "\(theme) Light card on the top of the canvas is \(got)")
    }
```

- [ ] **Step 2: Replace the two pin tests and add one**

In `ios/PurgeQuestTests/ThemePaletteTests.swift` replace `verdigrisDarkKeepsItsSurfacesAndHasHintTextThatCanBeRead` with:

```swift
    @Test func verdigrisDarkKeepsItsCardsAndTextAndDeepensItsGroundAndEdge() {
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> ThemeRGB { ThemeRGB(red: r, green: g, blue: b) }
        let v = ThemePalette.verdigris
        // The cards, the wells and primary text are the original Verdigris Deep.
        #expect(v.surface.dark == rgb(0.078, 0.129, 0.110))
        #expect(v.surfaceRaised.dark == rgb(0.106, 0.165, 0.141))
        #expect(v.textPrimary.dark == rgb(0.937, 0.949, 0.937))
        // Hint text was raised (it measured 2.8:1 to 3.5:1) and secondary text with it, so the tiers still step down.
        #expect(v.textSecondary.dark == ThemeRGB(hex: 0x9CAEA4))
        #expect(v.textTertiary.dark == ThemeRGB(hex: 0x819389))
        // 7a: the ground and the top of the gradient go deeper and the hairline lighter, so a card lifts off the screen and
        // its edge can be seen (card on canvas 1.12 to 1.156, hairline 1.32 to 1.863).
        #expect(v.canvas.dark == ThemeRGB(hex: 0x09100E))
        #expect(v.canvasTop.dark == ThemeRGB(hex: 0x060B09))
        #expect(v.hairline.dark == ThemeRGB(hex: 0x394E46))
    }
```

Replace `classicLightIsTheParchmentFromTheMockup` with:

```swift
    @Test func classicLightIsTheParchmentWithAGroundOneStepDeeperThanTheMockup() {
        // The mockup's F4F4EC ground left a card at 1.06:1 against it. 7a deepens the ground and the top of its gradient
        // and the hairline; the cards (FBFAF4) and the wells (ECE9DB) are the mockup's.
        let c = ThemePalette.classic
        #expect(c.canvas.light == ThemeRGB(hex: 0xE6E6DE))
        #expect(c.canvasTop.light == ThemeRGB(hex: 0xEBEBE4))
        #expect(c.hairline.light == ThemeRGB(hex: 0xC7C3B0))
        #expect(c.surface.light == ThemeRGB(hex: 0xFBFAF4))
        #expect(c.surfaceRaised.light == ThemeRGB(hex: 0xECE9DB))
    }

    @Test func theLightTextAndAccentsDeepenedWithTheGroundAndThePinsSayWhy() {
        // A darker Light ground costs text contrast, and the torch's wash over it costs more, so the dimmer tiers and the
        // two lightest accents step down a shade. Each value is the lightest 8-bit color that still clears its floor
        // (ThemePaletteTests, CardFXTests and the widget's floors all hold; they are separate tests).
        #expect(ThemePalette.classic.textSecondary.light == ThemeRGB(hex: 0x565347))
        #expect(ThemePalette.classic.textTertiary.light == ThemeRGB(hex: 0x646153))
        #expect(ThemePalette.verdigris.textTertiary.light == ThemeRGB(hex: 0x54655D))
        #expect(ThemePalette.verdigris.canvas.light == ThemeRGB(hex: 0xE4E8E0))
        #expect(ThemePalette.verdigris.canvasTop.light == ThemeRGB(hex: 0xEAEDE7))
        #expect(ThemePalette.verdigris.hairline.light == ThemeRGB(hex: 0xBCC6B8))
        #expect(ThemePalette.classic.hairline.dark == ThemeRGB(hex: 0x54524D))
        #expect(ThemePalette.amber.light == ThemeRGB(hex: 0x865F0F))
        #expect(ThemePalette.jade.light == ThemeRGB(hex: 0x0D7366))
    }
```

Two assertions only mean "the Light canvas is light" and sit just above the new values, so they move with them. In `ios/PurgeQuestTests/DesignSystemTests.swift` line 52 (Verdigris Light's canvas has red 0.894):

```swift
        #expect(resolve(canvas, dark: false).r > 0.85)
```

and in `ios/PurgeQuestTests/ThemePaletteTests.swift` line 223 in `canvasFlipsBetweenModes` (the new Light canvases have luminance 0.787 and 0.796; Dark stays under 0.05, the largest is Classic's 0.0104):

```swift
        #expect(neutrals.canvas.light.relativeLuminance > 0.7)
```

- [ ] **Step 3: Apply the values**

In `ios/PurgeQuest/Models/ThemePalette.swift`:

```bash
f=ios/PurgeQuest/Models/ThemePalette.swift
# Classic
sed -i 's/canvas: ThemePair(light: 0xF4F4EC, dark: ThemeRGB(hex: 0x1B1A19))/canvas: ThemePair(light: 0xE6E6DE, dark: ThemeRGB(hex: 0x1B1A19))/' $f
sed -i 's/canvasTop: ThemePair(light: 0xF9F9F2, dark: ThemeRGB(hex: 0x141413))/canvasTop: ThemePair(light: 0xEBEBE4, dark: ThemeRGB(hex: 0x141413))/' $f
sed -i 's/hairline: ThemePair(light: 0xD9D4C0, dark: ThemeRGB(hex: 0x45433F))/hairline: ThemePair(light: 0xC7C3B0, dark: ThemeRGB(hex: 0x54524D))/' $f
sed -i 's/textSecondary: ThemePair(light: 0x5A574A,/textSecondary: ThemePair(light: 0x565347,/' $f
sed -i 's/textTertiary: ThemePair(light: 0x6B6859,/textTertiary: ThemePair(light: 0x646153,/' $f
# Verdigris
sed -i 's/canvas: ThemePair(light: 0xEEF2EA, dark: ThemeRGB(red: 0.047, green: 0.082, blue: 0.071))/canvas: ThemePair(light: 0xE4E8E0, dark: ThemeRGB(hex: 0x09100E))/' $f
sed -i 's/canvasTop: ThemePair(light: 0xF4F7F1, dark: ThemeRGB(red: 0.031, green: 0.059, blue: 0.047))/canvasTop: ThemePair(light: 0xEAEDE7, dark: ThemeRGB(hex: 0x060B09))/' $f
sed -i 's/hairline: ThemePair(light: 0xCCD6C7, dark: ThemeRGB(red: 0.149, green: 0.216, blue: 0.188))/hairline: ThemePair(light: 0xBCC6B8, dark: ThemeRGB(hex: 0x394E46))/' $f
sed -i 's/textTertiary: ThemePair(light: 0x596A62,/textTertiary: ThemePair(light: 0x54655D,/' $f
# Shared Light accents
sed -i 's/static let amber = ThemePair(light: 0x8A6210,/static let amber = ThemePair(light: 0x865F0F,/' $f
sed -i 's/static let jade = ThemePair(light: 0x0E7A6C,/static let jade = ThemePair(light: 0x0D7366,/' $f
git diff --stat $f
```

Expected: 1 file changed, 11 lines changed (a `-`/`+` pair per edited line: 9 neutrals lines, 2 accents). If a `sed` did not match, `git diff` shows fewer lines: fix by hand against section 3 before going on. Check the Verdigris `canvas` and `canvasTop` replacements took (they were written in `red:green:blue:` form):

```bash
grep -n "0x09100E\|0x060B09\|0x394E46\|0xE6E6DE\|0xE4E8E0" ios/PurgeQuest/Models/ThemePalette.swift
```

Expected: five lines.

The widget copy, in the same commit (repo_guard check 8 compares Classic's values):

```bash
w=ios/PurgeQuestWidget/WidgetPalette.swift
sed -i 's/canvasTop     = WidgetPair(light: 0xF9F9F2,/canvasTop     = WidgetPair(light: 0xEBEBE4,/' $w
sed -i 's/hairline      = WidgetPair(light: 0xD9D4C0, dark: 0x45433F)/hairline      = WidgetPair(light: 0xC7C3B0, dark: 0x54524D)/' $w
sed -i 's/textSecondary = WidgetPair(light: 0x5A574A,/textSecondary = WidgetPair(light: 0x565347,/' $w
sed -i 's/amber    = WidgetPair(light: 0x8A6210,/amber    = WidgetPair(light: 0x865F0F,/' $w
python3 -I tools/ci/repo_guard.py
```

Expected: `repo_guard ok (...)`. If check 8 reports a mismatch, the message names the token, the widget's value and the app's: fix the widget.

- [ ] **Step 4: Update the doc comments that quote old numbers**

The neutrals' header comment in `ThemePalette.swift` (lines 12-14) says "All three text tiers, the dimmest included, clear 4.5:1 on the canvas, the cards and the wells." That is still true; leave it. Search for any other quote of an old value:

```bash
grep -rn "F4F4EC\|0xF4F4EC\|D9D4C0\|45433F\|5A574A\|0xF9F9F2" ios tools docs/design | grep -v "docs/superpowers"
```

Expected: no output (the widget plan under `docs/superpowers/plans/2026-11-03-widget-light-dark.md` is history and stays).

- [ ] **Step 5: Push and read CI**

```bash
git add ios/PurgeQuest/Models/ThemePalette.swift ios/PurgeQuestWidget/WidgetPalette.swift ios/PurgeQuestTests
git commit -m "feat(elevation): retune the neutrals so cards lift off the ground and edges can be seen

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
git push
```

Read, in order: `build-and-analyze`; `swift-pure-logic` (ThemePaletteTests and ElevationTests: every contrast, step-down and step test, and `CardFXTests` at the torch's peak and far corner for both themes); `Repo guard` (check 8). A failure names the token and the number. **If a CardFXTests case fails, do not loosen the test:** deepen that text tier by one 8-bit step in the failing look and update the pin in `theLightTextAndAccentsDeepenedWithTheGroundAndThePinsSayWhy`.

---

### Task 3: `DungeonPanelBackground(elevation:)` and its color tokens

**Files:**
- Modify: `ios/PurgeQuest/Extensions/Color+Theme.swift` (the private `ThemeColors`, and `extension Color`)
- Modify: `ios/PurgeQuest/Views/Components/DungeonSurface.swift:20-52`
- Modify: `ios/PurgeQuestTests/DesignSystemTests.swift` (add one test after `everyTokenResolvesToItsLightAndDarkValue`)

**Interfaces:**
- Consumes: `Elevation` and `ElevationShadow` (Task 1); `LightSource.shadowOffset(depth:)`, `LightSource.highlightPoints()`.
- Produces, for Tasks 4 and 6:
  - `Color.dungeonOverlay`, `Color.dungeonFill(_ elevation: Elevation) -> Color`, `Color.dungeonShadowInk`
  - `DungeonPanelBackground(cornerRadius:accent:fillOpacity:elevated:elevation:)`, where `elevation` defaults to `.surface`. Every existing call keeps its meaning.

- [ ] **Step 1: Write the failing token test**

In `ios/PurgeQuestTests/DesignSystemTests.swift`, after `everyTokenResolvesToItsLightAndDarkValue`:

```swift
    @Test func everyElevationFillResolvesToTheRuleForTheCurrentPalette() {
        let neutrals = ThemePalette.neutrals(for: ThemeStore.shared.current)
        for step in Elevation.allCases {
            let expected = step.fill(in: neutrals)
            let color = UIColor(Color.dungeonFill(step))
            #expect(matches(resolve(color, dark: false), expected.light), "\(step) light")
            #expect(matches(resolve(color, dark: true), expected.dark), "\(step) dark")
        }
    }
```

- [ ] **Step 2: Add the tokens**

In `Color+Theme.swift`, inside `private struct ThemeColors`, add the stored properties and their initialisation (after `vignetteInk`):

```swift
    let overlay: Color
    /// One cached color per step, built from the pure rule so the mapping lives in one place (`Elevation.fill(in:)`).
    private let fills: [Elevation: Color]

    func fill(_ elevation: Elevation) -> Color {
        fills[elevation] ?? surface
    }
```

and in `init(_ neutrals: ThemeNeutrals)`, after the `vignetteInk = ...` statement:

```swift
        overlay = Color(neutrals.overlay)
        var steps: [Elevation: Color] = [:]
        for step in Elevation.allCases { steps[step] = Color(step.fill(in: neutrals)) }
        fills = steps
```

In `extension Color`, after `dungeonAsh`:

```swift
    /// The fill of something that floats (a bottom bar, the glossary tip). Light: the card's fill; Dark: the well's.
    static var dungeonOverlay: Color    { ThemeColors.current.overlay }
    /// The fill of an elevation step, for the current palette. `DungeonPanelBackground` reads it; views should not.
    static func dungeonFill(_ elevation: Elevation) -> Color { ThemeColors.current.fill(elevation) }
    /// The ink a Light shadow is drawn in: the canvas's own faint warm or green tint, never pure black. Dark casts none.
    static var dungeonShadowInk: Color  { ThemeColors.current.vignetteInk }
```

- [ ] **Step 3: Rewrite the panel**

Replace `DungeonPanelBackground` (lines 20 to 52) in `DungeonSurface.swift`:

```swift
/// The stone panel behind every card. Use it as a background:
/// `.background(DungeonPanelBackground())`, or with `accent:` for a panel that belongs to something
/// (a race, a quest that is done), which tints the border and nothing else.
///
/// `elevation` is the step it sits on (`Elevation`): `.surface` for a card, `.overlay` for something that floats. Light
/// lifts it with a shadow along the torch's light; Dark with a lit edge, never a shadow (D14).
struct DungeonPanelBackground: View {
    var cornerRadius: CGFloat = DungeonRadius.card
    var accent: Color? = nil
    var fillOpacity: Double = 1
    /// False for small inline chips and controls, which sit flat on their panel: no shadow and no lit edge.
    var elevated: Bool = true
    var elevation: Elevation = .surface

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // The sheen starts at the lit corner and the shadow falls along the torch's light (`LightSource`), so a panel
        // agrees with the card and the canvas. Every value is typed on its own line.
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark: Bool = colorScheme == .dark
        let sheenAlpha: Double = elevation.sheenAlpha(isDark: isDark)
        let edgeAlpha: Double = elevated ? elevation.litEdgeAlpha(isDark: isDark) : 0
        let shadow: ElevationShadow? = elevated ? elevation.shadow(isDark: isDark) : nil
        let shadowAlpha: Double = shadow?.alpha ?? 0
        let shadowRadius: CGFloat = CGFloat(shadow?.radius ?? 0)
        let offset = LightSource.shadowOffset(depth: shadow?.depth ?? 0)
        let shadowX = CGFloat(offset.x)
        let shadowY = CGFloat(offset.y)
        let points = LightSource.highlightPoints()
        let edgeStart = UnitPoint(x: CGFloat(points.start.x), y: CGFloat(points.start.y))
        let edgeEnd = UnitPoint(x: CGFloat(points.end.x), y: CGFloat(points.end.y))
        let edgeColors: [Color] = [Color.white.opacity(edgeAlpha), Color.white.opacity(0)]
        let edge = LinearGradient(colors: edgeColors, startPoint: edgeStart, endPoint: edgeEnd)
        shape
            .fill(Color.dungeonFill(elevation).opacity(fillOpacity))
            .overlay(
                shape.fill(
                    LinearGradient(
                        colors: [Color.white.opacity(sheenAlpha), Color.white.opacity(0)],
                        startPoint: .topLeading, endPoint: .center
                    )
                )
            )
            .overlay(shape.strokeBorder(accent?.opacity(0.45) ?? Color.dungeonAsh, lineWidth: 1))
            .overlay(shape.strokeBorder(edge, lineWidth: 1).allowsHitTesting(false))
            .shadow(color: Color.dungeonShadowInk.opacity(shadowAlpha), radius: shadowRadius, x: shadowX, y: shadowY)
    }
}
```

The 23 existing call sites keep their meaning in Light (a card still has a sheen, a border and a shadow, now stronger: 0.12 in the ink of the palette instead of black at 0.07) and change in Dark in the two ways D14 says (no shadow, a faint lit edge).

- [ ] **Step 4: Push and read CI**

```bash
git add ios/PurgeQuest/Extensions/Color+Theme.swift ios/PurgeQuest/Views/Components/DungeonSurface.swift ios/PurgeQuestTests/DesignSystemTests.swift
git commit -m "feat(elevation): DungeonPanelBackground reads the rule; Dark lifts with a lit edge, Light with a warm shadow

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
git push
```

Read `build-and-analyze` first: this is the first SwiftUI change. A type-check timeout in `body` means splitting it further (move the edge gradient into a computed property, as `LitEdge.rim` does). Then read the Light and Dark tour images of the Library and Settings from the `UI snapshots` artifact on this commit: cards should now have a visible hairline and a soft warm shadow in Light, and a faint lit upper-left edge in Dark.

---

### Task 4: Floating surfaces: the two bars and the glossary tip

**Files:**
- Create: `ios/PurgeQuest/Views/Components/DungeonBar.swift`
- Modify: `ios/PurgeQuest/Views/Combat/RoomSummaryView.swift:267-272`
- Modify: `ios/PurgeQuest/Views/Hero/LevelUpLookView.swift:188`
- Modify: `ios/PurgeQuest/Views/Components/GlossaryTip.swift:38-43`

**Interfaces:**
- Consumes: `Elevation.overlay`, `Color.dungeonOverlay`, `Color.dungeonShadowInk`, `DungeonPanelBackground(elevation:)` (Tasks 1 and 3).
- Produces: `DungeonBarBackground`, a view for `.background { }` under any full-width bar.

- [ ] **Step 1: The bar's ground**

Create `ios/PurgeQuest/Views/Components/DungeonBar.swift`:

```swift
//
//  DungeonBar.swift
//  PurgeQuest
//
//  The ground of a bar that floats over a screen's content at the bottom: the Room Summary's commit bar and the Level up
//  your look sheet's Done bar. It is the overlay step (`Elevation.overlay`): in Light the card's fill with a shadow that
//  falls upward, in Dark the lighter well fill with a lit top edge. Both have the 1 pt hairline on top that the commit bar
//  always had. It reaches under the home indicator.
//
//      .background { DungeonBarBackground() }
//

import SwiftUI

struct DungeonBarBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark: Bool = colorScheme == .dark
        let shadow: ElevationShadow? = Elevation.overlay.shadow(isDark: isDark)
        let shadowAlpha: Double = shadow?.alpha ?? 0
        let shadowRadius: CGFloat = CGFloat(shadow?.radius ?? 0)
        let shadowLift: CGFloat = CGFloat(shadow?.depth ?? 0)
        let edgeAlpha: Double = Elevation.overlay.litEdgeAlpha(isDark: isDark)
        Color.dungeonOverlay
            .overlay(alignment: .top) { Rectangle().fill(Color.dungeonAsh).frame(height: 1) }
            .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(edgeAlpha)).frame(height: 1) }
            // The bar sits at the bottom, so its shadow falls up onto the content, against the torch's usual direction.
            .shadow(color: Color.dungeonShadowInk.opacity(shadowAlpha), radius: shadowRadius, x: 0, y: -shadowLift)
            .ignoresSafeArea(edges: .bottom)
    }
}
```

- [ ] **Step 2: Use it in both bars and the tip**

`RoomSummaryView.swift`, replace the background block of `commitBar` (lines 267 to 272):

```swift
        .background { DungeonBarBackground() }
```

`LevelUpLookView.swift:188`, replace `.background(.bar)`:

```swift
        .background { DungeonBarBackground() }
```

`GlossaryTip.swift`, replace the `.background(` block (lines 38 to 43):

```swift
        .background(DungeonPanelBackground(cornerRadius: DungeonRadius.card, elevation: .overlay))
```

Check each place compiles in context: `grep -n "DungeonBarBackground\|elevation: .overlay" ios/PurgeQuest/Views -r` shows exactly three uses.

- [ ] **Step 3: Push and read CI**

```bash
git add ios/PurgeQuest/Views
git commit -m "feat(elevation): the two bottom bars and the glossary tip sit on the overlay step

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
git push
```

Read `build-and-analyze`. In the tour artifact, the Room Summary and Level up your look shots show the bars: Light has a soft shadow above the bar, Dark a lighter bar with a faint bright top edge, and the two bars now match.

---

### Task 5: The radii fold and lint 19a

**Files:**
- Modify: 23 files under `ios/PurgeQuest/Views` (mechanical)
- Modify: `tools/ci/repo_guard.py` (new check 19, before `if failures:`, about line 429)

**Interfaces:**
- Consumes: `DungeonRadius.chip` (8), `.card` (12), `.hero` (16).
- Produces: `repo_guard` check 19a; after this task a view has no radius literal of 5 or more.

- [ ] **Step 1: Write the lint first and watch it fail**

Add to `tools/ci/repo_guard.py`, immediately before `if failures:` (after check 18):

```python
# 19. one surface system (workstream 7a)
# (a) Three corner radii (design rule 4): a view names `DungeonRadius.chip`, `.card` or `.hero`, never a number of 5 or
# more. The two marks under 5 pt (a 3 pt progress segment, a 4 pt tag) and expressions such as `14 * u` (sprite
# geometry that scales with the avatar) are not matched.
RADIUS_LITERAL = re.compile(r"\bcornerRadius:\s*(\d+(?:\.\d+)?)\s*[,)]")
for f in sorted((IOS / "PurgeQuest" / "Views").rglob("*.swift")):
    for number, line in enumerate(f.read_text().splitlines(), 1):
        for m in RADIUS_LITERAL.finditer(re.sub(r"//.*", "", line)):
            if float(m.group(1)) >= 5:
                failures.append(
                    f"corner radius: {f.relative_to(ROOT)}:{number} uses the literal {m.group(1)}; "
                    "use DungeonRadius.chip (8), .card (12) or .hero (16)"
                )
```

Run it:

```bash
python3 -I tools/ci/repo_guard.py | head -4; python3 -I tools/ci/repo_guard.py | grep -c "corner radius:"
```

Expected: `repo_guard FAILED:` and a count of `182`: one failure per literal of 5 or more, which is the 3 + 9 + 44 + 4 + 72 + 42 + 2 + 6 of section 2. If the count differs, a literal is written in a form the survey missed (or two sit on one line and the lint is not reporting both): read the failing lines before folding.

- [ ] **Step 2: Fold**

```bash
cd ios/PurgeQuest/Views
files=$(grep -rlE 'cornerRadius:[[:space:]]*[0-9]+[[:space:]]*[,)]' .)
perl -pi -e '
  s/cornerRadius:\s*(?:5|6|8|9)(?=\s*[,)])/cornerRadius: DungeonRadius.chip/g;
  s/cornerRadius:\s*(?:10|12|14)(?=\s*[,)])/cornerRadius: DungeonRadius.card/g;
  s/cornerRadius:\s*16(?=\s*[,)])/cornerRadius: DungeonRadius.hero/g;
' $files
cd ../../..
git diff --stat | tail -1
grep -rnE "cornerRadius:\s*[0-9]" ios/PurgeQuest/Views
```

Expected: the diff touches 23 files and about 182 changed literals (some lines carry two). The final `grep` prints exactly four lines, the ones the fold must not touch: `OnboardingView.swift:33` (radius 3), `SeasonalEventBanner.swift:33` (radius 4) and the two `cornerRadius: 14 * u` lines in `MiniAvatar+Identity.swift`. Any other line is a literal the pattern missed.

Also check for default-value forms that no `cornerRadius:` pattern catches:

```bash
grep -rnE "[Rr]adius[A-Za-z]*:\s*CGFloat\s*=\s*[0-9]" ios/PurgeQuest/Views
```

Expected: no output.

- [ ] **Step 3: Confirm the lint now passes and the visible change is bounded**

```bash
python3 -I tools/ci/repo_guard.py
```

Expected: `repo_guard ok (...)`. The visible change is at most 2 pt per site, and 2 to 3 pt on the twelve badges (6 to 8, 5 to 8).

- [ ] **Step 4: Push and read CI**

```bash
git add ios/PurgeQuest/Views tools/ci/repo_guard.py
git commit -m "refactor(elevation): fold every corner radius into chip, card and hero, and lint it

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
git push
```

Read `build-and-analyze` (a typo in a constant name fails here), then `Repo guard`.

---

### Task 6: Move the constant hand-built panels, and the ratchet

**Files:**
- Modify: about 14 files under `ios/PurgeQuest/Views` (the list below)
- Modify: `tools/ci/repo_guard.py` (check 19b)
- Create: `tools/ci/ui_lint_baseline.json`

**Interfaces:**
- Consumes: `DungeonPanelBackground(cornerRadius:accent:fillOpacity:elevated:elevation:)` (Task 3), `DungeonRadius`.
- Produces: check 19b and its baseline.

**What migrates, and what stays.** A site migrates when it is a **constant stone fill with a 1 pt `dungeonAsh` hairline** (the hand-rolled copy of the panel), of the following three shapes. Everything else is a different component and stays hand-built: selection chips (the fill and border change with `isSelected`), accent-ringed panels (the border takes an accent), wells (`dungeonStoneLight`), tracks and dividers, fills behind photos or sprites, and fill-only tiles. The baseline records which, by file.

The three shapes and what each becomes (after Task 5 the radius is already a named constant):

```swift
// A. A card: fill and stroke in one background
.background(
    RoundedRectangle(cornerRadius: DungeonRadius.card)
        .fill(Color.dungeonStone)
        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
)
// becomes
.background(DungeonPanelBackground(cornerRadius: DungeonRadius.card))

// B. A 44 pt control: fill, then a separate stroke overlay
.background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone))
.overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
// becomes (flat: a control sits on its screen, it does not lift)
.background(DungeonPanelBackground(cornerRadius: DungeonRadius.card, elevated: false))

// C. A text field
.background(Color.dungeonStone, in: RoundedRectangle(cornerRadius: DungeonRadius.card))
.overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
// becomes
.background(DungeonPanelBackground(cornerRadius: DungeonRadius.card, elevated: false))
```

A site under about 48 pt tall is flat (`elevated: false`). A site that also chains `.litEdge(cornerRadius:)` keeps it (CombatHUD's exit button), since the lit edge there is the one the combat card shares. Keep the surrounding `.padding`, `.frame`, `.clipShape` and `.foregroundStyle` exactly as they are.

**The sites** (read at `bc69d83`; re-run `grep -nE "\bdungeonStone\b" <file>` and read each in context before editing, since lines move):

| Family (one commit each) | Site | Shape | Flat |
|---|---|---|---|
| Combat | `CombatView.swift` 443, 464, 539, 567 | A | no |
| Combat | `SwipeMediaCard.swift` 222 (hero radius) | A | no |
| Combat | `DuplicateGroupCard.swift` 39 (hero radius) | A | no |
| Combat | `CombatHUD.swift` 44 (exit button, keeps `.litEdge`) | B | yes |
| Combat | `RoomSummaryView.swift` 52 (flat buttons) | B | yes |
| Hero | `HeroTabView.swift` 173 | A | no |
| Hero | `LevelUpLookView.swift` 130 (close button) | B | yes |
| Hero | `LevelUpLookView.swift` 147 (name field) | C | yes |
| Hero | `ForgeGearViews.swift` 175 | A | no |
| Hero | `HeroForgeView.swift` 207 (flat), 471, 800 (flat) | A or B | by height |
| Shop and the rest | `ShopView.swift` 483 | A | no |
| Shop and the rest | `SettingsView.swift` 223 | A | no |
| Shop and the rest | `CreditsSheet.swift` 106 | A | no |
| Shop and the rest | `SampleRoomView.swift` 53 | A | no |

That is 21 sites. **Stay hand-built** (and why, for the baseline): selection chips (`IdentityPickers.swift` 64, 121, 140, 190; `HeroForgeView.swift` 302, 506, 542, 716, 814; `ForgeGearViews.swift` 105; `LookControls.swift` 27; `ShopView.swift` 231); accent-ringed panels (`CombatView.swift` 393, 424, 486, 505; `SettingsView.swift` 318; `SeasonalEventBanner.swift` 57; `CombatHUD.swift` 98; `HeroTabView.swift` 79); wells and fills behind sprites and photos (`dungeonStoneLight` uses, `CharacterAvatarView.swift`, `FamilyTileView.swift`, `FamilyDetailView.swift`, `AchievementsView.swift`, `DashboardView.swift`); the panel itself (`DungeonSurface.swift`, excluded by the lint). If reading a site in context shows it is not one of the three shapes (it animates, it varies by state, it sits over a photo), leave it and list it in the baseline's `why`.

- [ ] **Step 1: Migrate one family at a time, one commit each**

For each family in the table: edit its sites as above; `grep -c "\bdungeonStone\b" <file>` should drop by exactly the sites migrated in that file; commit:

```bash
git add ios/PurgeQuest/Views
git commit -m "refactor(elevation): <family> panels use DungeonPanelBackground

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
```

Push after the Combat commit and read `build-and-analyze` before doing the other three, since Combat has the most sites (8 of 21 and both hero-radius cards).

- [ ] **Step 2: Add the ratchet and write the baseline**

Add to `tools/ci/repo_guard.py` after check 19a:

```python
# (b) A new `Color.dungeonStone` or `dungeonStoneLight` in a view is usually a new hand-built copy of the panel. The count per
# file may only go down. The baseline lists every file that still has one, with the reason (a selection chip, an accent
# ring, a well, a fill behind a sprite): a file with no reason cannot be added. Lower a count in the same commit that lowers it
# in the code. `python3 -I tools/ci/repo_guard.py --write-ui-baseline` rewrites the counts and keeps the reasons.
STONE = re.compile(r"\bdungeonStone(?:Light)?\b")
UI_BASELINE = ROOT / "tools" / "ci" / "ui_lint_baseline.json"
stone_counts = {}
for f in sorted((IOS / "PurgeQuest" / "Views").rglob("*.swift")):
    if f.name == "DungeonSurface.swift":
        continue
    found = len(STONE.findall(strip_comments(f.read_text())))
    if found:
        stone_counts[str(f.relative_to(IOS / "PurgeQuest" / "Views"))] = found
if UI_BASELINE.exists():
    baseline = json.loads(UI_BASELINE.read_text())
else:
    baseline = {"dungeonStone": {}, "why": {}}
if "--write-ui-baseline" in sys.argv:
    baseline["dungeonStone"] = stone_counts
    baseline["why"] = {name: baseline["why"].get(name, "UNSET: say why this file keeps a hand-built fill") for name in stone_counts}
    UI_BASELINE.write_text(json.dumps(baseline, indent=2, sort_keys=True) + "\n")
    print(f"wrote {UI_BASELINE.relative_to(ROOT)}: {sum(stone_counts.values())} fills in {len(stone_counts)} files")
    sys.exit(0)
allowed = baseline.get("dungeonStone", {})
for name, found in stone_counts.items():
    if found > allowed.get(name, 0):
        failures.append(
            f"hand-built panel: {name} has {found} stone fill(s), the baseline allows {allowed.get(name, 0)}; "
            "use DungeonPanelBackground (a selection chip or an accent ring is a reason to raise the baseline, in review)"
        )
for name, count in allowed.items():
    if stone_counts.get(name, 0) < count:
        failures.append(f"hand-built panel: {name} is down to {stone_counts.get(name, 0)}; lower its baseline from {count} (ratchet)")
    if not baseline.get("why", {}).get(name, "").strip() or baseline["why"][name].startswith("UNSET"):
        failures.append(f"hand-built panel: {name} has no reason in {UI_BASELINE.relative_to(ROOT)}")
```

Check that `json` and `sys` are imported at the top of `repo_guard.py` (`sed -n 1,25p tools/ci/repo_guard.py`); add `import json` if it is not.

Write the baseline, then fill in each reason by hand from the "stay hand-built" list above (one short phrase per file, for example `"IdentityPickers.swift": "selection chips: fill and border follow isSelected"`):

```bash
python3 -I tools/ci/repo_guard.py --write-ui-baseline
# edit tools/ci/ui_lint_baseline.json: replace every "UNSET..." reason
python3 -I tools/ci/repo_guard.py
```

Expected: the first command prints `wrote tools/ci/ui_lint_baseline.json: <about 44> fills in <about 20> files` (65 before, less the 21 migrated, and `DungeonSurface.swift` excluded); the second ends `repo_guard ok (...)`.

- [ ] **Step 3: Commit, then prove the ratchet bites both ways**

```bash
git add tools/ci/repo_guard.py tools/ci/ui_lint_baseline.json
git commit -m "chore(elevation): ratchet hand-built panel fills in views, with a reason per file

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8"
# A new hand-built fill must fail: lower one file's allowance by one, as if the code had gained a fill.
sed -i 's/"IdentityPickers.swift": 4/"IdentityPickers.swift": 3/' tools/ci/ui_lint_baseline.json
python3 -I tools/ci/repo_guard.py | grep "hand-built"
git checkout tools/ci/ui_lint_baseline.json
# A removed fill must also fail until the baseline follows: raise it by one.
sed -i 's/"IdentityPickers.swift": 4/"IdentityPickers.swift": 5/' tools/ci/ui_lint_baseline.json
python3 -I tools/ci/repo_guard.py | grep "hand-built"
git checkout tools/ci/ui_lint_baseline.json
python3 -I tools/ci/repo_guard.py
```

Expected, in order: `hand-built panel: IdentityPickers.swift has 4 stone fill(s), the baseline allows 3 ...`; `hand-built panel: IdentityPickers.swift is down to 4; lower its baseline from 5 (ratchet)`; then `repo_guard ok (...)`. (The file name and count in the `sed` are the survey's; use any file in the baseline with the count it has there.)

- [ ] **Step 4: Push**

```bash
git push
```

Read `Repo guard` and `build-and-analyze`.

---

### Task 7: Docs, README counts, and the PR

**Files:**
- Modify: `docs/design/DESIGN_SYSTEM.md` (rules 3 and 4, lines 22-27)
- Modify: `docs/design/UI_ASSESSMENT.md` (section 7.6, line 255)
- Modify: `README.md` (line 262: harness counts)

- [ ] **Step 1: Design-system rules**

In `docs/design/DESIGN_SYSTEM.md` replace rules 3 and 4:

```markdown
3. **One panel surface, on four steps.** `.background(DungeonPanelBackground())` is a card. Pass `accent:` when the
   panel belongs to something (a race, a finished quest, an unlocked trophy); it tints the border only. Pass
   `elevated: false` for a control or anything under about 48 pt tall. `elevation: .overlay` is for what floats above a
   screen (a bottom bar, the glossary tip), and bars use `DungeonBarBackground`. A sheet's ground stays the canvas.
   Light lifts with a shadow along the torch's light, Dark with a lit edge and a lighter step, never a shadow. Do not
   hand-roll `RoundedRectangle().fill(Color.dungeonStone)`: `repo_guard` counts them per file and only lets the count fall.
4. **Three corner radii**: `DungeonRadius.chip` (8), `.card` (12), `.hero` (16, at most one per screen), written by
   name: `repo_guard` fails a literal of 5 or more. Continuous corners. *(Amended 5 December 2026; 10, 9 and 14 are gone.)*
```

- [ ] **Step 2: The assessment's 7.6**

Add to the end of `### 7.6 Elevation` in `docs/design/UI_ASSESSMENT.md` one paragraph:

```markdown
*Amended 5 December 2026 (workstream 7a).* Built as four steps (canvas, surface, raised, overlay) in the owner's three
looks, with two departures from the text above that the measurements forced: Dark has no drop shadow (a lit edge and a
lighter step do the work), and the overlay is for floating surfaces, not a sheet's ground. Step contrast is now card on
canvas 1.19 to 1.20 (Verdigris Dark 1.156) and hairline on card 1.69 (Light) and 1.86 (Dark). See
`docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md` and `docs/superpowers/plans/2026-12-05-workstream-7a-elevation.md`.
```

- [ ] **Step 3: README counts**

Read the new count from the `swift-pure-logic` log of the last green CI run (`Test run with N tests in M suites passed`), then update `README.md` line 262's "524 tests in 40 suites" to the numbers in that line. Do not estimate: the count is per argument for the parameterized tests.

- [ ] **Step 4: The before and after contact sheets**

The tour already shoots Library, Bestiary, Armory and Settings in Verdigris Light and Dark, and every screen in Classic Light and Dark (`UI snapshots`, artifact `ui-snapshots-tour`). No new shots are added (about 7 minutes remain under the 60 minute cap). Download the artifact from the last green run on `main` (before) and from the last commit of this branch (after), and put the Library, Settings, Room Summary and Level up your look in Classic Light, Classic Dark and Verdigris Dark side by side, before above after, with a short PIL script in the scratchpad (the repository has no tool for it). Look at them before the PR is opened: the two things to check by eye are that a Dark card still reads as lifted without its shadow, and that the Light shadow is warm and soft, not grey. The PR body links the two artifacts; the sheets themselves are not committed.

- [ ] **Step 5: Open the PR**

Create `pr.json` in the scratchpad with `title`, `head`, `base` and `body`, then:

```bash
gh api repos/joeydd032995-pixel/PurgeQuest-PhotoCleanv2/pulls --input /path/to/pr.json
```

The body mirrors the repository's PR template headings, lists the commits by task, states the before and after numbers from section 3, the sites migrated (21) and the sites that stay (the baseline), and says what was measured in CI. It ends with the two required lines. Subscribe to the PR with `subscribe_pr_activity`. Do not merge.

---

## 4. Test and CI map

| Check | What it proves | Task |
|---|---|---|
| `ElevationTests` (harness) | The table; Dark never shadows; fills map to the neutrals; overlay adds no color; the four step-contrast rules | 1, 2 |
| `ThemePaletteTests` (harness) | Every text tier, step-down, accent and role still clears its floor on the new grounds; the new values are pinned | 2 |
| `CardFXTests` (harness) | Text tiers at the torch's peak and far corner, every environment and descent, on the new canvases | 2 |
| `DesignSystemTests` (CI) | `dungeonFill` resolves to the rule; the canvas is light in Light and dark in Dark | 2, 3 |
| `repo_guard` 8 | The widget's copy of Classic matches, and holds its floors | 2 |
| `repo_guard` 19a, 19b | No radius literal of 5 or more; hand-built stone fills only go down, each file with a reason | 5, 6 |
| `UI snapshots` tour | Looks right in four looks (a person reads it; not a gate) | 3, 4, 7 |

## 5. Risks

| Risk | Handling |
|---|---|
| A CardFXTests case fails on a retuned Light text tier | Deepen that tier one 8-bit step and update the pin; never loosen the test (Task 2, step 5) |
| `DungeonPanelBackground.body` times out the type checker | It is written with one typed local per value; if it still does, move the edge gradient to a computed property like `LitEdge.rim` |
| A panel in Dark loses its depth without its shadow | The lit edge and the lighter step carry it (D14); read the Dark tour shots before Task 6, and raise `litEdgeAlpha` in the one table if it is too faint |
| A Light shadow in the palette's ink reads muddy on Verdigris | `dungeonShadowInk` is the same ink the canvas vignette uses, so it matches the ground; if it reads green, the ink is the one place to tune |
| The tour job, at about 53 of 60 minutes, goes over | No tour shots are added; the work is values and views, so the job's length does not change |
| A mechanical radius edit changes layout | The fold is at most 2 pt per site (2 to 3 on the twelve badges); the tour shows it; sites under 5 pt and `14 * u` are not touched |

## 6. Self-review against the spec

- **D12 overlay tier:** Tasks 1 (rule), 3 (fill token), 4 (the two bars and the tip).
- **D13 contrast and hairline:** Task 2 (values, with the ratio tests that pin them).
- **D14 no Dark shadow, lit edge, lighter step:** Task 1 (`shadow` is nil in Dark, `litEdgeAlpha`), Task 3 (the panel draws the edge).
- **D15 radii fold and a banning test:** Task 5 (fold, lint 19a). The spec says "no radius literal"; the lint bans 5 or more and the spec's 5.6 now says why two small marks and two `14 * u` expressions stay.
- **O1 dim text stays, Dark overlay tells apart by treatment:** `overlay` is `raised` in Dark with a 0.10 edge; the dim tiers are untouched in Dark (Task 2 changes only Light text).
- **Spec 5.7 migration, scoped:** Task 6, 21 sites, the rest recorded with reasons in the baseline.
- **Spec 5.5 floating surfaces, not sheet grounds:** Task 4, and rule 3 in Task 7 says a sheet's ground stays the canvas.
- Type check across tasks: `Elevation`, `ElevationShadow`, `fill(in:)`, `shadow(isDark:)`, `litEdgeAlpha(isDark:)`, `sheenAlpha(isDark:)` and `ThemeNeutrals.overlay` are defined in Task 1 and used with the same names in Tasks 2, 3 and 4; `dungeonOverlay`, `dungeonFill`, `dungeonShadowInk` in Task 3 and used in 3 and 4; `DungeonBarBackground` in 4.

## 7. What follows 7a (not in this PR)

- **7b, type:** a pure `TypeRole` table; Cinzel cut to three roles (display, title, plate) plus an SF `eyebrow`, the 44 pt wordmark as its own constant, section headers on `title` falling back to SF `headline` only where the tour shows a wrap; `figure` number styles migrated as screens are touched; the 49 `caption2` sites to `pqMeta`, fixing wraps by layout; repo-guard lints.
- **7c, material:** `GlassBackground` as one theme-invariant tint (82%) with a contrast test, and the four photo-overlay sites moved onto it, including the missing tint on `DuplicateGroupCard`; a lint that text drawn over a photo uses it.

Each gets its own plan and PR after 7a is merged and read in the tour.

## 8. What changed from the merged spec (amended in this PR)

The plan was written by checking each decision against the existing tests. Five things changed, and the spec's text now says so:

1. **Light text tiers and two accents deepen.** The retuned Light ground costs text contrast, and `CardFXTests` (not in the spec) requires the tiers to hold 4.5:1 at the torch's peak over the new `canvasTop` and at the far corner. So Classic's `textSecondary` and `textTertiary`, Verdigris's `textTertiary`, and the two lightest accents step down one shade.
2. **A sheet keeps the canvas as its ground.** Using the overlay as a sheet's ground would erase the cards on it in Light (card on overlay is 1.0:1). The overlay is for what floats, and there is no `.dungeonSheet()`. Five sheets and three full-screen covers, not nine sheets.
3. **`raised` is unchanged in all four looks.** Lifting Verdigris Dark's `raised` to 1.13 over the card broke the dim text's 4.5:1 on it. `raised` stays and its step is pinned.
4. **The migration is scoped to the 21 constant panels.** The other fills are chips, rings, wells and fills behind sprites; they are different components and are recorded by reason in the baseline.
5. **Counts.** 14 is two sites, not four; the sites at 5 and 6 pt (twelve) take the chip radius.

## 9. As built (corrections to the numbers above)

Written after the implementation, from the code and the CI log, not from the plan.

- **The 21 are fills, not sites.** Hand-built `dungeonStone` and `dungeonStoneLight` fills in `Views/` went from 62 to 41 (the plan and spec counted 65, which included the panel's own file and a comment). The 21 fewer are 19 constant panels moved onto `DungeonPanelBackground`, the glossary tip, and the Room Summary commit bar (both on the overlay step in Task 4). The Level up your look sheet's Done bar, which was the system `.bar` material, moved onto `DungeonBarBackground` too.
- **The baseline holds 41 fills in 17 files**, every file with its reason in `tools/ci/ui_lint_baseline.json` (the plan expected about 44 in about 20).
- **The harness is 537 tests in 41 suites** (524 in 40 before; `ElevationTests` is the 41st), from the `swift-pure-logic` log of the Task 3 and 4 push.
- **Measured step contrast** (card on canvas, then hairline on card, Classic Light, Verdigris Light, Classic Dark, Verdigris Dark): 1.1998, 1.1915, 1.1957, 1.1562; and 1.6931, 1.6928, 1.8624, 1.8628. Before: 1.06, 1.09, 1.20, 1.12; and 1.42, 1.44, 1.47, 1.32.
- **Two existing tests were loosened by design.** `canvasFlipsBetweenModes` (luminance floor 0.8 to 0.7) and `canvasIsLightInLightAndDarkInDark` (red floor 0.9 to 0.85), because the Light canvas is now one step deeper. Both keep their purpose (light in Light, dark in Dark) and say why in a comment.
