# Atmosphere and Light, Part 2b: Environments Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A dive's canvas is dressed for what it is clearing: Blur gets a pale haze and a softer vignette, Clutter a ragged edge, Large Video a heavier vignette, Archive a stronger torch. The player's focus decides which, and with no focus the auto-chosen theme may.

**Architecture:** `DiveEnvironment` and `LightSource.look(descent:isDark:environment:)` in `Models/CardFX.swift` (Foundation only, in the Linux harness) decide every number; `DungeonTheme.environment` and `DiveEnvironment.resolve` in the app target map the theme; `DungeonBackgroundView` draws the haze and the ragged edge; `CombatView` passes the environment in. Spec: `docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md`, section 5.3.

**Tech Stack:** Swift 6 toolchain in Swift 5 language mode, SwiftUI (iOS 18), Swift Testing, the Linux harness `tools/swift_harness/run.sh`. There is no Swift toolchain in the authoring container: CI is the first compile.

## Global Constraints

- Procedural SwiftUI only: no new image assets, no Metal, no new dependencies, no network (D8).
- No tint: light and weight only (D9). White and black appear only at low opacity (rule 9). The photo's interior is never tinted.
- Text on the canvas keeps at least 4.5:1 in all four looks, at every descent and in every environment, at the torch's point and at the far corner of a 440 x 956 pt screen.
- Nothing in this PR moves, so rule 8 is untouched. Reduce Motion changes nothing.
- Light takes only what lightens or leaves its corner alone: a heavier or ragged edge is skipped there (spec section 5.2).
- Every value in view and model code sits on its own typed `let`.
- Never write the words "spare" or "purge" in a string literal (`tools/ci/repo_guard.py`). The action word is "Keep".
- No test is added to the gate job's UI tests: the environment shots join `testZComboRim`, which `ios.yml` already skips there. Three small unit tests are added to `PurgeQuestTests` (they run in milliseconds).
- Commit messages end with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Rd6J3vt6GchNd5X7ApAXHG`.

---

## File structure

| File | Change | Responsibility |
|---|---|---|
| `ios/PurgeQuest/Models/CardFX.swift` | modify | `DiveEnvironment`, `EdgeBlob`, the environment constants, `look(descent:isDark:environment:)`, `raggedBlobs`; `CanvasLook` gains `hazeAlpha` and `edgeIsRagged` |
| `ios/PurgeQuestTests/CardFXTests.swift` | modify | Six new tests |
| `ios/PurgeQuest/Services/DungeonThemeEngine.swift` | modify | `DungeonTheme.environment`, `DiveEnvironment.resolve(focus:theme:)` |
| `ios/PurgeQuestTests/DiveEnvironmentTests.swift` | create | Three app unit tests for the mapping |
| `ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift` | modify | `environment` parameter, the haze layer, `RaggedEdge` |
| `ios/PurgeQuest/Views/Combat/CombatView.swift` | modify | `diveEnvironment`, passed to the canvas |
| `ios/PurgeQuest/UITestSupport.swift` | modify | `forcedEnvironment` (`-UITestEnv`) |
| `ios/PurgeQuestUITests/AppearanceTourUITests.swift` | modify | Four Dark shots inside `testZComboRim` |
| `README.md`, `docs/design/DESIGN_SYSTEM.md` | modify | Test count 478 to 484; rule 11 gains a sentence |

---

### Task 1: The environment model and its harness tests

**Files:**
- Modify: `ios/PurgeQuest/Models/CardFX.swift`
- Modify: `ios/PurgeQuestTests/CardFXTests.swift`

**Interfaces:**
- Produces: `DiveEnvironment` (`plain`, `blur`, `clutter`, `largeVideo`, `archive`; `CaseIterable`, `Equatable`; `init(focus: RoomBucket)`); `EdgeBlob { x, y, radius: Double }`; `LightSource.look(descent: Double, isDark: Bool, environment: DiveEnvironment = .plain) -> CanvasLook`; `LightSource.raggedBlobs: [EdgeBlob]`; `LightSource.raggedAlpha: Double`; `CanvasLook.hazeAlpha: Double`, `CanvasLook.edgeIsRagged: Bool`.
- Consumes: `RoomBucket` (`Services/RoomTargeting.swift`, already in the harness).

- [ ] **Step 1: Write the failing tests**

Add this block to `CardFXTests.swift` after `textStaysReadableAtEveryDescentAtTheTorchAndTheFarCorner` (before `// MARK: Progress and arming`):

```swift
    // MARK: Environments

    @Test func aFocusNamesItsEnvironment() {
        var seen: [DiveEnvironment] = []
        for bucket in RoomBucket.allCases {
            let environment = DiveEnvironment(focus: bucket)
            #expect(environment != .plain, "\(bucket)")
            #expect(!seen.contains(environment), "\(bucket) shares its environment with another bucket")
            seen.append(environment)
        }
        #expect(seen.count == 4)
        #expect(DiveEnvironment(focus: .blur) == .blur)
        #expect(DiveEnvironment(focus: .screenshots) == .clutter)
        #expect(DiveEnvironment(focus: .largeVideo) == .largeVideo)
        #expect(DiveEnvironment(focus: .old) == .archive)
    }

    @Test func noEnvironmentIsTheDepthLookExactly() {
        for isDark in [true, false] {
            for step in 0...4 {
                let descent: Double = Double(step) / 4
                let plain = LightSource.look(descent: descent, isDark: isDark, environment: .plain)
                #expect(plain == LightSource.look(descent: descent, isDark: isDark), "the default is plain")
                #expect(plain.hazeAlpha == 0 && !plain.edgeIsRagged, "descent \(descent), dark: \(isDark)")
            }
        }
    }

    @Test func inDarkEachEnvironmentChangesOnlyWhatItSays() {
        for step in 0...4 {
            let descent: Double = Double(step) / 4
            let plain = LightSource.look(descent: descent, isDark: true)

            var blur = LightSource.look(descent: descent, isDark: true, environment: .blur)
            #expect(close(blur.hazeAlpha, 0.05), "Blur's haze is 5%")
            #expect(close(blur.vignetteAlpha, plain.vignetteAlpha * 0.6), "and its vignette is softer")
            blur.hazeAlpha = 0
            blur.vignetteAlpha = plain.vignetteAlpha
            #expect(blur == plain, "Blur changes nothing else")

            var clutter = LightSource.look(descent: descent, isDark: true, environment: .clutter)
            #expect(clutter.edgeIsRagged, "Clutter's edge is ragged in Dark")
            clutter.edgeIsRagged = false
            #expect(clutter == plain, "Clutter changes nothing else")

            var video = LightSource.look(descent: descent, isDark: true, environment: .largeVideo)
            let heavier: Double = min(plain.vignetteAlpha * 1.4, 0.70)
            #expect(close(video.vignetteAlpha, heavier), "Large Video's vignette is heavier, and never over 70%")
            #expect(close(video.vignetteStart, plain.vignetteStart * 0.85), "and starts closer in")
            #expect(close(video.vignetteEnd, plain.vignetteEnd * 0.85), "and ends closer in")
            video.vignetteAlpha = plain.vignetteAlpha
            video.vignetteStart = plain.vignetteStart
            video.vignetteEnd = plain.vignetteEnd
            #expect(video == plain, "Large Video changes nothing else")

            var archive = LightSource.look(descent: descent, isDark: true, environment: .archive)
            #expect(close(archive.torchAlpha, plain.torchAlpha * 1.5), "Archive's torch is one and a half times as strong")
            archive.torchAlpha = plain.torchAlpha
            #expect(archive == plain, "Archive changes nothing else")
        }
    }

    @Test func lightTakesOnlyWhatLightensOrLeavesTheCornerAlone() {
        for step in 0...4 {
            let descent: Double = Double(step) / 4
            let plain = LightSource.look(descent: descent, isDark: false)
            #expect(LightSource.look(descent: descent, isDark: false, environment: .clutter) == plain, "no ragged edge in Light")
            #expect(LightSource.look(descent: descent, isDark: false, environment: .largeVideo) == plain, "no heavier edge in Light")
            let blur = LightSource.look(descent: descent, isDark: false, environment: .blur)
            #expect(blur.hazeAlpha > 0, "Blur's haze lightens")
            #expect(blur.vignetteAlpha <= plain.vignetteAlpha, "and its vignette is no stronger")
            let archive = LightSource.look(descent: descent, isDark: false, environment: .archive)
            #expect(close(archive.torchAlpha, plain.torchAlpha * 1.5), "Archive's torch")
        }
    }

    @Test func textStaysReadableInEveryEnvironment() {
        // The depth test's worst cases with the haze stacked in: the torch's point on the top edge and the far corner of a
        // 440 x 956 pt screen, each seen through the vignette that reaches it.
        let width: Double = 440
        let height: Double = 956
        let halfWidth: Double = width / 2
        let halfHeight: Double = height / 2
        let corner: Double = (halfWidth * halfWidth + halfHeight * halfHeight).squareRoot()
        let torchDx: Double = LightSource.torchX * width - halfWidth
        let torchRadius: Double = (torchDx * torchDx + halfHeight * halfHeight).squareRoot()
        let white = ThemeRGB(red: 1, green: 1, blue: 1)
        for theme in ColorTheme.allCases {
            let n = ThemePalette.neutrals(for: theme)
            for isDark in [true, false] {
                let canvas = n.canvas.resolved(isDark: isDark)
                let canvasTop = n.canvasTop.resolved(isDark: isDark)
                let ink = LightSource.vignetteInk(isDark: isDark, neutrals: n)
                for environment in DiveEnvironment.allCases {
                    for step in 0...4 {
                        let descent: Double = Double(step) / 4
                        let look = LightSource.look(descent: descent, isDark: isDark, environment: environment)
                        let torchLit = LightSource.torchColor(isDark: isDark).over(canvasTop, alpha: look.torchAlpha)
                        let torchHazed = white.over(torchLit, alpha: look.hazeAlpha)
                        let atTorch = ink.over(torchHazed, alpha: look.vignetteStrength(atRadius: torchRadius))
                        let cornerHazed = white.over(canvas, alpha: look.hazeAlpha)
                        let atCorner = ink.over(cornerHazed, alpha: look.vignetteStrength(atRadius: corner))
                        for text in [n.textPrimary, n.textSecondary, n.textTertiary] {
                            let color = text.resolved(isDark: isDark)
                            let label = "\(theme), dark: \(isDark), \(environment), descent \(descent)"
                            #expect(color.contrast(with: atTorch) >= 4.5, "\(label), torch point")
                            #expect(color.contrast(with: atCorner) >= 4.5, "\(label), far corner")
                        }
                    }
                }
            }
        }
    }

    @Test func theRaggedEdgeStaysAtTheScreensEdges() {
        let blobs = LightSource.raggedBlobs
        #expect(blobs.count == 12)
        #expect(LightSource.raggedAlpha > 0 && LightSource.raggedAlpha <= 0.4, "faint, never a wall")
        for blob in blobs {
            // Each disc is centred on an edge, or just off the screen...
            let edge: Double = min(min(abs(blob.x), abs(1 - blob.x)), min(abs(blob.y), abs(1 - blob.y)))
            #expect(edge <= 0.06, "a disc at \(blob.x), \(blob.y) is not on an edge")
            // ...and stops short of the middle half of a 402 x 874 pt screen.
            let dx: Double = max(max(0.25 - blob.x, 0), blob.x - 0.75) * 402
            let dy: Double = max(max(0.25 - blob.y, 0), blob.y - 0.75) * 874
            let gap: Double = (dx * dx + dy * dy).squareRoot()
            #expect(gap >= blob.radius * 402, "a disc at \(blob.x), \(blob.y) reaches the middle of the screen")
        }
    }
```

- [ ] **Step 2: Run the harness to see it fail**

Run: `tools/swift_harness/run.sh` (the `swift-pure-logic` job in CI; the authoring container has no Swift toolchain).
Expected: a compile error, `cannot find 'DiveEnvironment' in scope`. That is the failing state.

- [ ] **Step 3: Write the model**

In `CardFX.swift`:

(a) Make `CanvasLook`'s fields `var`, and add the two new ones. Replace the struct's stored properties (the four `let`s and their comments) with:

```swift
    /// The torch's strength at its centre.
    var torchAlpha: Double
    /// The vignette's strength where it is full.
    var vignetteAlpha: Double
    /// The radii, in points from the screen's centre, where the vignette begins and where it is full.
    var vignetteStart: Double
    var vignetteEnd: Double
    /// A pale haze of white over the whole canvas, drawn under the vignette (Blur). 0 for none.
    var hazeAlpha: Double = 0
    /// Whether the canvas draws Clutter's ragged edge (`LightSource.raggedBlobs`).
    var edgeIsRagged: Bool = false
```

(b) Rename `LightSource.look(descent:isDark:)` to `private static func depthLook(descent: Double, isDark: Bool) -> CanvasLook` (its body is unchanged), and add after it:

```swift
    // MARK: Environments: the canvas dressed for what a dive is clearing

    static let blurHazeAlpha: Double = 0.05
    static let blurVignetteKeep: Double = 0.6
    static let largeVideoVignetteGain: Double = 1.4
    static let largeVideoVignetteCap: Double = 0.70
    static let largeVideoReachKeep: Double = 0.85
    static let archiveTorchGain: Double = 1.5

    /// The strength of each of Clutter's twelve discs at its centre.
    static let raggedAlpha: Double = 0.25

    /// Clutter's twelve discs along the screen's edges, fixed so that the edge looks the same every time. `x` and `y` are
    /// shares of the screen's width and height, and a few sit just off the screen.
    static let raggedBlobs: [EdgeBlob] = [
        EdgeBlob(x: 0.10, y: -0.02, radius: 0.50), EdgeBlob(x: 0.38, y: -0.05, radius: 0.40),
        EdgeBlob(x: 0.66, y: -0.03, radius: 0.46), EdgeBlob(x: 0.95, y: 0.00, radius: 0.44),
        EdgeBlob(x: -0.04, y: 0.22, radius: 0.28), EdgeBlob(x: 1.04, y: 0.30, radius: 0.28),
        EdgeBlob(x: -0.03, y: 0.55, radius: 0.27), EdgeBlob(x: 1.05, y: 0.62, radius: 0.28),
        EdgeBlob(x: 0.05, y: 1.02, radius: 0.52), EdgeBlob(x: 0.40, y: 1.05, radius: 0.42),
        EdgeBlob(x: 0.72, y: 1.03, radius: 0.48), EdgeBlob(x: 1.00, y: 0.98, radius: 0.40)
    ]

    /// What the canvas draws at a descent, dressed for an environment (design spec, section 5.3). `plain` is the depth look
    /// itself, which is what every screen outside a dive draws.
    static func look(descent: Double, isDark: Bool, environment: DiveEnvironment = .plain) -> CanvasLook {
        let depth: CanvasLook = depthLook(descent: descent, isDark: isDark)
        return dressed(depth, for: environment, isDark: isDark)
    }

    /// Light has no room for more shade at its corners (spec section 5.2), so it takes only what lightens or leaves them
    /// alone: Blur's haze and softer vignette, and Archive's stronger torch. Clutter and Large Video are Dark's.
    private static func dressed(_ base: CanvasLook, for environment: DiveEnvironment, isDark: Bool) -> CanvasLook {
        var result: CanvasLook = base
        switch environment {
        case .plain:
            break
        case .blur:
            result.hazeAlpha = blurHazeAlpha
            result.vignetteAlpha = base.vignetteAlpha * blurVignetteKeep
        case .clutter:
            result.edgeIsRagged = isDark
        case .largeVideo:
            if isDark {
                let heavier: Double = base.vignetteAlpha * largeVideoVignetteGain
                result.vignetteAlpha = min(heavier, largeVideoVignetteCap)
                result.vignetteStart = base.vignetteStart * largeVideoReachKeep
                result.vignetteEnd = base.vignetteEnd * largeVideoReachKeep
            }
        case .archive:
            result.torchAlpha = base.torchAlpha * archiveTorchGain
        }
        return result
    }
```

(c) Add the two new top-level types after `CanvasLook`:

```swift
/// What a dive is clearing, as the canvas dresses it (design spec, section 5.3). `plain` is no environment.
nonisolated enum DiveEnvironment: CaseIterable, Equatable {
    case plain, blur, clutter, largeVideo, archive

    /// The environment a Focused Dive names: one for each of `RoomBucket`'s four kinds of clutter.
    init(focus: RoomBucket) {
        switch focus {
        case .blur:        self = .blur
        case .screenshots: self = .clutter
        case .largeVideo:  self = .largeVideo
        case .old:         self = .archive
        }
    }
}

/// One soft disc of shade for Clutter's ragged edge. `x` and `y` are shares of the screen's width and height (a few sit just
/// off the screen), and `radius` is a share of its width.
nonisolated struct EdgeBlob: Equatable {
    let x: Double
    let y: Double
    let radius: Double
}
```

- [ ] **Step 4: Check by hand what CI will check**

Brace balance of both files with the scratchpad script, and the numbers against the Python check: the lowest stacked contrast is 4.62:1 (Verdigris Light, the far corner), Blur's haze at 5% keeps Verdigris Dark at 4.85:1 at the torch's point, and Archive's torch keeps the lowest at 4.89:1.

- [ ] **Step 5: Commit**

```bash
git add ios/PurgeQuest/Models/CardFX.swift ios/PurgeQuestTests/CardFXTests.swift
git commit -m "LightSource: the canvas is dressed for what a dive is clearing (DiveEnvironment)"
```

---

### Task 2: The theme's environment, in the app target

**Files:**
- Modify: `ios/PurgeQuest/Services/DungeonThemeEngine.swift`
- Create: `ios/PurgeQuestTests/DiveEnvironmentTests.swift`

**Interfaces:**
- Consumes: `DiveEnvironment(focus:)` (Task 1), `DungeonTheme`, `RoomBucket`.
- Produces: `DungeonTheme.environment: DiveEnvironment`; `DiveEnvironment.resolve(focus: RoomBucket?, theme: DungeonTheme) -> DiveEnvironment`.

- [ ] **Step 1: Write the failing tests**

Create `ios/PurgeQuestTests/DiveEnvironmentTests.swift`:

```swift
//
//  DiveEnvironmentTests.swift
//  PurgeQuest
//
//  Which environment a dive's canvas is dressed in: the player's focus first, then the dungeon theme. The focus-to-environment
//  map is pure and lives in CardFXTests; these cover the theme, which imports SwiftUI and so cannot run in the Linux harness.
//

import Testing
import Foundation
@testable import PurgeQuest

@MainActor
struct DiveEnvironmentTests {

    @Test func withNoFocusThreeThemesNameAnEnvironmentAndTheRestKeepDepthOnly() {
        #expect(DiveEnvironment.resolve(focus: nil, theme: .clutterCatacombs) == .clutter)
        #expect(DiveEnvironment.resolve(focus: nil, theme: .vaultOfExcess) == .largeVideo)
        #expect(DiveEnvironment.resolve(focus: nil, theme: .archiveDepths) == .archive)
        for theme in [DungeonTheme.wildGallery, .dragonsHoard, .phantomTheater, .glitchAbyss] {
            #expect(DiveEnvironment.resolve(focus: nil, theme: theme) == .plain, "\(theme)")
        }
    }

    @Test func aFocusBeatsTheTheme() {
        #expect(DiveEnvironment.resolve(focus: .blur, theme: .archiveDepths) == .blur)
        #expect(DiveEnvironment.resolve(focus: .old, theme: .clutterCatacombs) == .archive)
        #expect(DiveEnvironment.resolve(focus: .largeVideo, theme: .wildGallery) == .largeVideo)
    }

    @Test func aFocusAloneDecidesWhateverTheTheme() {
        for theme in DungeonTheme.allCases {
            for bucket in RoomBucket.allCases {
                let resolved = DiveEnvironment.resolve(focus: bucket, theme: theme)
                #expect(resolved == DiveEnvironment(focus: bucket), "\(bucket) in \(theme)")
            }
        }
    }
}
```

- [ ] **Step 2: Write the mapping**

In `DungeonThemeEngine.swift`, add between the end of `enum DungeonTheme` and `enum DungeonThemeEngine {`:

```swift
extension DungeonTheme {
    /// The canvas environment this theme asks for when the player named no focus (design spec, section 5.3). Three themes
    /// mirror a kind of clutter; the rest keep depth only.
    var environment: DiveEnvironment {
        switch self {
        case .clutterCatacombs: return .clutter
        case .vaultOfExcess:    return .largeVideo
        case .archiveDepths:    return .archive
        case .wildGallery, .dragonsHoard, .phantomTheater, .glitchAbyss: return .plain
        }
    }
}

extension DiveEnvironment {
    /// The player's focus decides; with none, the dungeon theme may.
    static func resolve(focus: RoomBucket?, theme: DungeonTheme) -> DiveEnvironment {
        if let focus { return DiveEnvironment(focus: focus) }
        return theme.environment
    }
}

```

- [ ] **Step 3: Commit**

```bash
git add ios/PurgeQuest/Services/DungeonThemeEngine.swift ios/PurgeQuestTests/DiveEnvironmentTests.swift
git commit -m "The dungeon theme names a canvas environment when the player named no focus"
```

---

### Task 3: The canvas draws the environment

**Files:**
- Modify: `ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift`
- Modify: `ios/PurgeQuest/Views/Combat/CombatView.swift`

**Interfaces:**
- Consumes: `LightSource.look(descent:isDark:environment:)`, `CanvasLook.hazeAlpha`, `CanvasLook.edgeIsRagged`, `LightSource.raggedBlobs`, `LightSource.raggedAlpha`, `DiveEnvironment.resolve` (Tasks 1 and 2), `UITestSupport.forcedEnvironment` (Task 4).
- Produces: `DungeonBackgroundView(intensity:environment:)`.

- [ ] **Step 1: `DungeonBackgroundView.swift`**

In the header comment, replace the paragraph that begins "In a dive the canvas goes down with the rooms." with:

```swift
//  In a dive the canvas goes down with the rooms. `intensity` is the dive's descent, 0 in the first room (and on every
//  screen that is not a dive) to 1 in the last: `LightSource.look` turns it into a weaker torch and a darker vignette
//  that, in Dark, closes in. The view is `Animatable` in `intensity`, so when the caller changes it inside an animation
//  the canvas eases to its new look once (rule 8: a value changed). A caller under Reduce Motion passes no animation.
//
//  `environment` dresses the canvas for what the dive is clearing (design spec, section 5.3): Blur a pale haze and a softer
//  vignette, Clutter a ragged edge, Large Video a heavier vignette, Archive a stronger torch. None of it moves.
```

Add the parameter below `intensity`:

```swift
    /// What the dive is clearing, as the canvas dresses it. Every other screen leaves it plain.
    var environment: DiveEnvironment = .plain
```

Replace the `look` line and add the haze constant:

```swift
        let look: CanvasLook = LightSource.look(descent: intensity, isDark: isDark, environment: environment)
```
```swift
        let haze: Color = Color.white.opacity(look.hazeAlpha)
```

Replace the `ZStack` body with:

```swift
        ZStack {
            LinearGradient.dungeonBackground
                .ignoresSafeArea()

            RadialGradient(
                colors: [torch.opacity(torchAlpha), torch.opacity(0)],
                center: torchCenter,
                startRadius: 0,
                endRadius: torchReach
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Blur: a pale haze, under the vignette so that the edges still darken through it.
            if look.hazeAlpha > 0 {
                haze
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            RadialGradient(
                colors: [.clear, vignette],
                center: .center,
                startRadius: vignetteStart,
                endRadius: vignetteEnd
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Clutter: the edge goes ragged.
            if look.edgeIsRagged {
                RaggedEdge()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
```

Add at the end of the file:

```swift
/// Clutter's ragged edge: twelve soft discs of shade along the screen's edges (`LightSource.raggedBlobs`), so the
/// vignette's edge is irregular. Drawn in one pass and fixed in place.
private struct RaggedEdge: View {
    var body: some View {
        let ink: Color = Color.canvasVignetteInk
        let alpha: Double = LightSource.raggedAlpha
        let blobs: [EdgeBlob] = LightSource.raggedBlobs
        Canvas { context, size in
            let shade: Color = ink.opacity(alpha)
            let clear: Color = ink.opacity(0)
            let gradient = Gradient(colors: [shade, clear])
            let whole = Path(CGRect(origin: .zero, size: size))
            for blob in blobs {
                let centre = CGPoint(x: CGFloat(blob.x) * size.width, y: CGFloat(blob.y) * size.height)
                let reach: CGFloat = CGFloat(blob.radius) * size.width
                context.fill(whole, with: .radialGradient(gradient, center: centre, startRadius: 0, endRadius: reach))
            }
        }
    }
}
```

- [ ] **Step 2: `CombatView.swift`**

Replace `DungeonBackgroundView(intensity: dungeonIntensity)` with `DungeonBackgroundView(intensity: dungeonIntensity, environment: diveEnvironment)` and add after `dungeonIntensity`:

```swift
    /// What the dive is clearing, for the canvas: the player's focus decides, and with none the dungeon theme may
    /// (`DiveEnvironment.resolve`). A tour launch can force it (`-UITestEnv`), because it cannot know which theme its
    /// synthetic library earns.
    private var diveEnvironment: DiveEnvironment {
        if let forced = UITestSupport.forcedEnvironment { return forced }
        return DiveEnvironment.resolve(focus: appState.diveFocus, theme: combat.theme)
    }
```

- [ ] **Step 3: Commit** (with Task 4, which `CombatView` needs to compile)

---

### Task 4: The tour hook and the environment shots

**Files:**
- Modify: `ios/PurgeQuest/UITestSupport.swift`
- Modify: `ios/PurgeQuestUITests/AppearanceTourUITests.swift`

**Interfaces:**
- Produces: `UITestSupport.forcedEnvironment: DiveEnvironment?` (Task 3 consumes it).

- [ ] **Step 1: The flag**

In `UITestSupport.swift`, add under `-UITestDepth` in the header list:

```swift
//    -UITestEnv <name>      force the dive canvas's environment: blur, clutter, video or archive
```

and after `forcedDepthTenths`:

```swift
    /// The environment a tour launch forces onto the dive's canvas, from `-UITestEnv blur` (blur, clutter, video or archive),
    /// or nil. A tour cannot know which dungeon theme its synthetic library earns.
    static var forcedEnvironment: DiveEnvironment? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestEnv") else { return nil }
        switch raw {
        case "blur":    return .blur
        case "clutter": return .clutter
        case "video":   return .largeVideo
        case "archive": return .archive
        default:        return nil
        }
        #else
        return nil
        #endif
    }
```

- [ ] **Step 2: The shots**

In `AppearanceTourUITests.swift`, extend the comment above `testZComboRim` with: `It also shoots the four environments (-UITestEnv) at the dive's last room, in Dark only: Light's environments change by a level or two.` and add, inside the `for mode in ["dark", "light"]` loop after the depth shots:

```swift
            for name in ["blur", "clutter", "video", "archive"] where mode == "dark" {
                captureFirstCard(mode, label: "environment \(name)", shotName: "\(mode)-19-env-\(name)",
                                 extra: ["-UITestEnv", name, "-UITestDepth", "10"])
            }
```

- [ ] **Step 3: Commit**

```bash
git add ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift ios/PurgeQuest/Views/Combat/CombatView.swift ios/PurgeQuest/UITestSupport.swift ios/PurgeQuestUITests/AppearanceTourUITests.swift
git commit -m "The dive's canvas is dressed for its environment; -UITestEnv and four Dark shots"
```

---

### Task 5: Docs, count, and the PR

**Files:**
- Modify: `README.md` (478 to 484 tests; the torch description gains the environments)
- Modify: `docs/design/DESIGN_SYSTEM.md` (rule 11)
- Modify: `docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md` (done in this PR)

- [ ] **Step 1: README.** Replace `478 tests in 35 suites` with `484 tests in 35 suites`, and `how the canvas goes down with a dive's rooms, and the text contrast under both,` with `how the canvas goes down with a dive's rooms and is dressed for what it clears, and the text contrast under all of it,`.
- [ ] **Step 2: Rule 11.** Append: `A dive can be dressed for what it clears (\`DiveEnvironment\`): Blur's haze, Clutter's ragged edge, Large Video's heavier vignette, Archive's stronger torch. Light only, no tint, and Light takes only what lightens or leaves its corner alone.`
- [ ] **Step 3: Commit, push, open the PR** (`gh api` REST, ready for review, base `main`). Subscribe to its activity. Read the per-step CI results, not only the suite conclusions.
- [ ] **Step 4: Report** with the four environment shots and one decision question (section 5.4, motes).

---

## Self-review

- **Spec coverage.** 5.3: which environment (Tasks 1 and 2), what each does in Dark and Light (Task 1 `dressed`, tested), how it is drawn (Task 3), tests and tour (Tasks 1, 2 and 4). The auto-dive pop is documented in the spec and not engineered away.
- **Placeholders.** None.
- **Types.** `DiveEnvironment`, `EdgeBlob`, `CanvasLook.hazeAlpha`, `CanvasLook.edgeIsRagged`, `LightSource.raggedBlobs`, `LightSource.raggedAlpha` and `look(descent:isDark:environment:)` are used in the tests, the mapping, the canvas and the combat view exactly as defined in Task 1. `UITestSupport.forcedEnvironment` returns `DiveEnvironment?` in Tasks 3 and 4.
