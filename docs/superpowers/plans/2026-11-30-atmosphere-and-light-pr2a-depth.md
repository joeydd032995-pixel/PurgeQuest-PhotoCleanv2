# Atmosphere and Light, Part 2a: Depth Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The dive's canvas goes down with the rooms: the torch burns lower and the vignette darkens (and, in Dark, closes in) from room 1 to room 5, eased once when the room changes; and Part 1's Light far shade is removed because it broke the 4.5:1 text floor.

**Architecture:** A pure `CanvasLook` and `LightSource.look(descent:isDark:)` in `Models/CardFX.swift` (Foundation only, already in the Linux harness) decide every number; `DungeonBackgroundView` becomes `Animatable` in its `intensity` and draws the look; `CombatView` feeds it the room's descent and animates the change with `.smooth` unless Reduce Motion is on. Spec: `docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md`, sections 5.1 and 5.2.

**Tech Stack:** Swift 6 toolchain in Swift 5 language mode, SwiftUI (iOS 18), Swift Testing, the Linux harness `tools/swift_harness/run.sh`. There is no Swift toolchain in the authoring container: CI is the first compile.

## Global Constraints

- Procedural SwiftUI only: no new image assets, no Metal, no new dependencies, no network (D8).
- No tint: light and weight only (D9). No new hues (rule 9). The photo's interior is never tinted at rest.
- Text on the canvas keeps at least 4.5:1 in all four looks (Light and Dark, Classic and Verdigris), at every descent, including the far corner of a 440 x 956 pt screen.
- Rule 8: nothing loops or drifts. A changed value eases once by a spring (`.smooth`, no bounce). Under Reduce Motion it changes at once.
- Every value in view and model code sits on its own typed `let`: no expression mixing `Double`, `CGFloat` and literals.
- Never write the words "spare" or "purge" in a string literal (`tools/ci/repo_guard.py`). The action word is "Keep".
- No test is added to the gate job: the depth shots join `testZComboRim`, which `ios.yml` already skips there (the owner said "Leave tests").
- Commit messages end with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Rd6J3vt6GchNd5X7ApAXHG`.

---

## File structure

| File | Change | Responsibility |
|---|---|---|
| `ios/PurgeQuest/Models/CardFX.swift` | modify | `descent(room:of:)`, the depth constants, `vignetteInk`, `look(descent:isDark:)`, `CanvasLook`; drop `farShadeReach` |
| `ios/PurgeQuestTests/CardFXTests.swift` | modify | Five new tests; the torch test loses its `farShadeReach` line |
| `ios/PurgeQuest/Extensions/Color+Theme.swift` | modify | `canvasVignette` (a colour with a baked-in alpha) becomes `canvasVignetteInk` (opaque), so the strength can change with descent |
| `ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift` | rewrite | Animatable; draws the look; no far shade |
| `ios/PurgeQuest/Views/Combat/CombatView.swift` | modify | Descent from `LightSource.descent`, eased with `.smooth`, tour override |
| `ios/PurgeQuest/Views/Combat/RoomSummaryView.swift` | modify | Stop drawing its own canvas |
| `ios/PurgeQuest/UITestSupport.swift` | modify | `forcedDepthTenths` (`-UITestDepth`) |
| `ios/PurgeQuestUITests/AppearanceTourUITests.swift` | modify | Depth shots inside `testZComboRim` |
| `README.md`, `docs/design/DESIGN_SYSTEM.md` | modify | Test count 473 to 478; rule 11 gains one sentence |

---

### Task 1: The depth model and its tests

**Files:**
- Modify: `ios/PurgeQuest/Models/CardFX.swift`
- Modify: `ios/PurgeQuestTests/CardFXTests.swift`

**Interfaces:**
- Produces: `LightSource.descent(room: Int, of totalRooms: Int) -> Double`; `LightSource.torchLeftInTheLastRoom: Double`; `LightSource.vignetteAlpha(isDark: Bool) -> Double`; `LightSource.deepDarkVignetteAlpha`, `lightVignetteGrowth`, `vignetteStartRadius`, `vignetteEndRadius`, `deepVignetteStartRadius`, `deepVignetteEndRadius` (all `Double`); `LightSource.vignetteInk(isDark: Bool, neutrals: ThemeNeutrals) -> ThemeRGB`; `LightSource.look(descent: Double, isDark: Bool) -> CanvasLook`; `CanvasLook { torchAlpha, vignetteAlpha, vignetteStart, vignetteEnd: Double; func vignetteStrength(atRadius: Double) -> Double }`.
- Removes: `LightSource.farShadeReach`.

- [ ] **Step 1: Write the failing tests**

In `CardFXTests.swift`, delete the line `#expect(LightSource.farShadeReach > 0)` from `theTorchSitsLeftOfCentreAndItsLightTravelsRight`, then add this block after `theRimIsFaintAndNeverAFrame` (before `// MARK: Progress and arming`):

```swift
    // MARK: Depth

    @Test func theFirstRoomIsTheCanvasEveryOtherScreenHas() {
        for isDark in [true, false] {
            let first = LightSource.look(descent: 0, isDark: isDark)
            #expect(first.torchAlpha == LightSource.torchAlpha(isDark: isDark), "dark: \(isDark)")
            #expect(first.vignetteAlpha == LightSource.vignetteAlpha(isDark: isDark), "dark: \(isDark)")
            #expect(first.vignetteStart == 260 && first.vignetteEnd == 720, "dark: \(isDark)")
        }
        #expect(close(LightSource.vignetteAlpha(isDark: true), 0.35), "Dark shades with black at 35%")
        #expect(close(LightSource.vignetteAlpha(isDark: false), 0.07), "Light shades with its tint at 7%")
        for theme in ColorTheme.allCases {
            let n = ThemePalette.neutrals(for: theme)
            #expect(LightSource.vignetteInk(isDark: true, neutrals: n) == ThemeRGB(red: 0, green: 0, blue: 0), "\(theme)")
            #expect(LightSource.vignetteInk(isDark: false, neutrals: n) == n.lightVignetteTint, "\(theme)")
        }
    }

    @Test func aDeeperRoomHasAWeakerTorchAndADarkerEdge() {
        for isDark in [true, false] {
            var previous = LightSource.look(descent: 0, isDark: isDark)
            for step in 1...4 {
                let descent: Double = Double(step) / 4
                let now = LightSource.look(descent: descent, isDark: isDark)
                #expect(now.torchAlpha < previous.torchAlpha, "the torch burns lower with every room, dark: \(isDark)")
                #expect(now.vignetteAlpha > previous.vignetteAlpha, "the edge darkens with every room, dark: \(isDark)")
                if isDark {
                    #expect(now.vignetteStart < previous.vignetteStart, "and closes in")
                    #expect(now.vignetteEnd < previous.vignetteEnd, "and closes in")
                } else {
                    #expect(now.vignetteStart == previous.vignetteStart, "Light's vignette keeps its reach")
                    #expect(now.vignetteEnd == previous.vignetteEnd, "Light's vignette keeps its reach")
                }
                previous = now
            }
        }
    }

    @Test func theLastRoomKeepsFortyPercentOfTheTorch() {
        for isDark in [true, false] {
            let last = LightSource.look(descent: 1, isDark: isDark)
            let expected: Double = LightSource.torchAlpha(isDark: isDark) * 0.4
            #expect(close(last.torchAlpha, expected), "a dive burns low and never goes dark, dark: \(isDark)")
        }
        let darkest = LightSource.look(descent: 1, isDark: true)
        #expect(close(darkest.vignetteAlpha, 0.50), "Dark's vignette in the last room")
        let palest = LightSource.look(descent: 1, isDark: false)
        let lightLast: Double = 0.07 * 4 / 3
        #expect(close(palest.vignetteAlpha, lightLast), "Light's vignette is a third stronger in the last room")
    }

    @Test func roomsMapToDescentAndEveryInputIsClamped() {
        let expected: [Double] = [0, 0.25, 0.5, 0.75, 1]
        for (index, want) in expected.enumerated() {
            #expect(close(LightSource.descent(room: index + 1, of: 5), want), "room \(index + 1) of 5")
        }
        #expect(LightSource.descent(room: 0, of: 5) == 0, "before the first room")
        #expect(LightSource.descent(room: 6, of: 5) == 1, "a dive that has just ended counts a sixth room")
        #expect(LightSource.descent(room: 3, of: 1) == 0, "a dive of one room has no depth")
        #expect(LightSource.look(descent: -2, isDark: true) == LightSource.look(descent: 0, isDark: true))
        #expect(LightSource.look(descent: 9, isDark: false) == LightSource.look(descent: 1, isDark: false))
    }

    @Test func textStaysReadableAtEveryDescentAtTheTorchAndTheFarCorner() {
        // 440 x 956 pt is the biggest iPhone. Its far corner is where a phone's vignette is strongest, and a scrolling
        // screen's last line can end up there. Part 1's check measured the torch only, and missed that corner.
        let corner: Double = (220.0 * 220.0 + 478.0 * 478.0).squareRoot()
        for theme in ColorTheme.allCases {
            let n = ThemePalette.neutrals(for: theme)
            for isDark in [true, false] {
                let canvas = n.canvas.resolved(isDark: isDark)
                let canvasTop = n.canvasTop.resolved(isDark: isDark)
                let ink = LightSource.vignetteInk(isDark: isDark, neutrals: n)
                for step in 0...4 {
                    let descent: Double = Double(step) / 4
                    let look = LightSource.look(descent: descent, isDark: isDark)
                    let edge = ink.over(canvas, alpha: look.vignetteStrength(atRadius: corner))
                    let lit = LightSource.torchColor(isDark: isDark).over(canvasTop, alpha: look.torchAlpha)
                    for text in [n.textPrimary, n.textSecondary, n.textTertiary] {
                        let color = text.resolved(isDark: isDark)
                        #expect(color.contrast(with: edge) >= 4.5, "\(theme), dark: \(isDark), descent \(descent), far corner")
                        #expect(color.contrast(with: lit) >= 4.5, "\(theme), dark: \(isDark), descent \(descent), torch peak")
                    }
                }
            }
        }
    }
```

- [ ] **Step 2: Run the harness to see it fail**

Run: `tools/swift_harness/run.sh` (the `swift-pure-logic` job in CI; the authoring container has no Swift toolchain).
Expected: a compile error, `type 'LightSource' has no member 'look'`. That is the failing state.

- [ ] **Step 3: Write the model**

In `CardFX.swift`, replace the header lines 5 to 8 with:

```swift
//  The numbers behind the combat card's depth and commit feel (design:
//  docs/superpowers/specs/2026-11-27-combat-card-depth-design.md, sections 3 and 4), the torch every screen
//  shares, and how the canvas goes down with a dive's rooms
//  (docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md, sections 4 and 5). Views render what this
//  decides and decide nothing themselves. Foundation only, so the Linux harness checks it.
```

Delete these three lines (the far shade's reach and its blank line):

```swift
    /// How far the shade at the far corner reaches in Light, in points.
    static let farShadeReach: Double = 520

```

Replace the end of `LightSource`, the two lines `    static let rimShadeAlpha: Double = 0.16` and `}`, with:

```swift
    static let rimShadeAlpha: Double = 0.16

    // MARK: Depth: the canvas as a dive goes down

    /// How far down a dive is: 0 in its first room, 1 in its last. It is called `descent`, not depth, so it is not
    /// mistaken for a shadow's `depth`, which is a distance in points. A room before the first, a room past the last
    /// (a dive that has just ended counts one more) and a dive of one room are all clamped, so a caller never has to.
    static func descent(room: Int, of totalRooms: Int) -> Double {
        guard totalRooms > 1 else { return 0 }
        let lastIndex: Int = totalRooms - 1
        let index: Int = min(max(room - 1, 0), lastIndex)
        return Double(index) / Double(lastIndex)
    }

    /// The share of its strength the torch still has in the last room. It burns low and never goes out.
    static let torchLeftInTheLastRoom: Double = 0.4

    /// The vignette's strength where it is full, before any descent. Dark shades with black, Light with the palette's
    /// own faint tint (`vignetteInk`).
    static func vignetteAlpha(isDark: Bool) -> Double {
        isDark ? 0.35 : 0.07
    }

    /// Dark's vignette in the last room: heavier. Light's grows by a third, as far as its text contrast allows.
    static let deepDarkVignetteAlpha: Double = 0.50
    static let lightVignetteGrowth: Double = 1.0 / 3.0

    /// The two radii, in points from the screen's centre, between which the vignette fades in: none inside the first,
    /// full outside the second. In Dark's last room both close in.
    static let vignetteStartRadius: Double = 260
    static let vignetteEndRadius: Double = 720
    static let deepVignetteStartRadius: Double = 200
    static let deepVignetteEndRadius: Double = 600

    /// What the vignette is drawn in: black in Dark, the palette's faint tint in Light.
    static func vignetteInk(isDark: Bool, neutrals: ThemeNeutrals) -> ThemeRGB {
        isDark ? ThemeRGB(red: 0, green: 0, blue: 0) : neutrals.lightVignetteTint
    }

    /// What the canvas draws at a descent. Descent 0 is the canvas every screen outside a dive has. The torch burns lower
    /// and the vignette darkens with every room, and in Dark it closes in. Light's vignette keeps its reach: its dimmest
    /// text has only a little contrast to spare at the corners.
    static func look(descent: Double, isDark: Bool) -> CanvasLook {
        let t: Double = min(max(descent, 0), 1)
        let torchKept: Double = 1 - (1 - torchLeftInTheLastRoom) * t
        let torch: Double = torchAlpha(isDark: isDark) * torchKept
        let base: Double = vignetteAlpha(isDark: isDark)
        if isDark {
            let darkAlpha: Double = mix(base, deepDarkVignetteAlpha, t)
            let darkStart: Double = mix(vignetteStartRadius, deepVignetteStartRadius, t)
            let darkEnd: Double = mix(vignetteEndRadius, deepVignetteEndRadius, t)
            return CanvasLook(torchAlpha: torch, vignetteAlpha: darkAlpha, vignetteStart: darkStart, vignetteEnd: darkEnd)
        }
        let growth: Double = 1 + lightVignetteGrowth * t
        let lightAlpha: Double = base * growth
        return CanvasLook(torchAlpha: torch, vignetteAlpha: lightAlpha,
                          vignetteStart: vignetteStartRadius, vignetteEnd: vignetteEndRadius)
    }

    private static func mix(_ from: Double, _ to: Double, _ t: Double) -> Double {
        from + (to - from) * t
    }
}

/// What the canvas draws at one descent: the torch's strength and the vignette's strength and reach. Views draw it
/// and decide nothing.
nonisolated struct CanvasLook: Equatable {
    /// The torch's strength at its centre.
    let torchAlpha: Double
    /// The vignette's strength where it is full.
    let vignetteAlpha: Double
    /// The radii, in points from the screen's centre, where the vignette begins and where it is full.
    let vignetteStart: Double
    let vignetteEnd: Double

    /// The vignette's strength `radius` points from the screen's centre: none inside `vignetteStart`, full outside
    /// `vignetteEnd`, a straight ramp between, as the canvas's radial gradient draws it.
    func vignetteStrength(atRadius radius: Double) -> Double {
        let span: Double = vignetteEnd - vignetteStart
        guard span > 0 else { return radius >= vignetteEnd ? vignetteAlpha : 0 }
        let along: Double = min(max((radius - vignetteStart) / span, 0), 1)
        return vignetteAlpha * along
    }
}
```

- [ ] **Step 4: Check by hand what CI will check**

Brace balance of both files with the scratchpad script; then read the contrast numbers once more against `depth_numbers.py`: the lowest in the new test is 4.62:1 (Verdigris Light, the corner, the last room), above 4.5.

- [ ] **Step 5: Commit**

```bash
git add ios/PurgeQuest/Models/CardFX.swift ios/PurgeQuestTests/CardFXTests.swift
git commit -m "LightSource: the canvas goes down with a dive's rooms (CanvasLook), and the Light far shade is dropped"
```

---

### Task 2: The vignette's ink as a token

**Files:**
- Modify: `ios/PurgeQuest/Extensions/Color+Theme.swift`

**Interfaces:**
- Consumes: `LightSource.vignetteInk(isDark:neutrals:)` (Task 1); `Color.init(_ pair: ThemePair)`.
- Produces: `Color.canvasVignetteInk` (opaque; black in Dark, the palette's tint in Light). Removes `Color.canvasVignette`, whose only users were the two layers in `DungeonBackgroundView`.

- [ ] **Step 1: Replace the stored token**

```swift
    let vignetteInk: Color
```

in place of `let vignette: Color`.

- [ ] **Step 2: Replace its construction**

Replace the five lines from `let lightTint = neutrals.lightVignetteTint` through the closing `})` with:

```swift
        // The vignette's ink, opaque. How strong it is and how far it reaches belong to `LightSource.look`.
        vignetteInk = Color(ThemePair(
            light: LightSource.vignetteInk(isDark: false, neutrals: neutrals),
            dark: LightSource.vignetteInk(isDark: true, neutrals: neutrals)
        ))
```

- [ ] **Step 3: Replace the accessor**

```swift
    /// The ink of the canvas's edge shading: black in Dark, a faint palette tint in Light. Opaque: how strong it is
    /// comes from `LightSource.look`.
    static var canvasVignetteInk: Color { ThemeColors.current.vignetteInk }
```

in place of the `canvasVignette` comment and property.

- [ ] **Step 4: Check nothing else used the old token**

Run: `grep -rn "canvasVignette\b\|\.vignette\b" ios/` and expect no matches outside the lines this task replaced and `DungeonBackgroundView` (Task 3).

- [ ] **Step 5: Commit** together with Task 3 (the two compile only as a pair).

---

### Task 3: The canvas draws the look and eases between rooms

**Files:**
- Rewrite: `ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift`
- Modify: `ios/PurgeQuest/Views/Combat/CombatView.swift`
- Modify: `ios/PurgeQuest/Views/Combat/RoomSummaryView.swift`

**Interfaces:**
- Consumes: `LightSource.look`, `LightSource.torchColor`, `LightSource.torchX`, `LightSource.torchReach`, `LightSource.descent(room:of:)`, `Color.canvasVignetteInk`, `UITestSupport.forcedDepthTenths` (Task 4).
- Produces: `DungeonBackgroundView(intensity:)` where `intensity` is the descent and is animatable.

- [ ] **Step 1: Rewrite `DungeonBackgroundView.swift`**

```swift
//
//  DungeonBackgroundView.swift
//  PurgeQuest
//
//  The tonal canvas: the palette's base (green-black or charcoal in Dark, cream in Light), a faint vignette, and one soft
//  pool of brand gold falling from the top edge, as if from a torch above the screen's top left (`LightSource`: the
//  card's light, the panels' sheen and every shadow agree with it). In Dark the torch is a gold light; in Light it is a
//  warm wash. It is still: no particles, no dot grids, nothing that moves by itself.
//
//  In a dive the canvas goes down with the rooms. `intensity` is the dive's descent, 0 in the first room (and on every
//  screen that is not a dive) to 1 in the last: `LightSource.look` turns it into a weaker torch and a darker vignette
//  that, in Dark, closes in. The view is `Animatable` in `intensity`, so when the caller changes it inside an animation
//  the canvas eases to its new look once (rule 8: a value changed). Reduce Motion callers pass no animation.
//
//  History: the torch used to be drawn in the gold plate's dark-brown ink, which shifted the Dark top edge by about two
//  levels and darkened the Light one: no light at all. Light also had a far-corner shade for a few days; it took the
//  dimmest text to 4.2:1 at the corner, under the 4.5:1 floor, so it is gone (design spec, section 5.2).
//

import SwiftUI

struct DungeonBackgroundView: View, Animatable {
    /// The dive's descent: 0 in the first room, 1 in the last. Every other screen leaves it at 0.
    var intensity: Double = 0.0

    var animatableData: Double {
        get { intensity }
        set { intensity = newValue }
    }

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // Every value is typed on its own line: one expression mixing Double, CGFloat and literals is more than the
        // compiler will type-check in reasonable time.
        let isDark: Bool = colorScheme == .dark
        let look: CanvasLook = LightSource.look(descent: intensity, isDark: isDark)
        let torch = Color(LightSource.torchColor(isDark: isDark))
        let torchAlpha: Double = look.torchAlpha
        let torchCenter = UnitPoint(x: CGFloat(LightSource.torchX), y: 0)
        let torchReach = CGFloat(LightSource.torchReach)
        let vignette: Color = Color.canvasVignetteInk.opacity(look.vignetteAlpha)
        let vignetteStart = CGFloat(look.vignetteStart)
        let vignetteEnd = CGFloat(look.vignetteEnd)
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

            RadialGradient(
                colors: [.clear, vignette],
                center: .center,
                startRadius: vignetteStart,
                endRadius: vignetteEnd
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}
```

- [ ] **Step 2: `CombatView.swift`: ease the descent**

Replace

```swift
            DungeonBackgroundView(intensity: dungeonIntensity)
                .offset(x: shakeOffset)
```

with

```swift
            DungeonBackgroundView(intensity: dungeonIntensity)
                // A new room eases the canvas once, by a spring with no bounce; under Reduce Motion it just changes.
                .animation(reduceMotion ? nil : .smooth(duration: 0.8), value: dungeonIntensity)
                .offset(x: shakeOffset)
```

and replace the `dungeonIntensity` property with:

```swift
    /// How far down the dive is, for the canvas: 0 in the first room to 1 in the last (`LightSource.descent`). A tour
    /// launch can force it (`-UITestDepth`), because a screenshot cannot play four rooms first.
    private var dungeonIntensity: Double {
        if let tenths = UITestSupport.forcedDepthTenths {
            let clamped: Int = min(max(tenths, 0), 10)
            return Double(clamped) / 10
        }
        return LightSource.descent(room: combat.roomNumber, of: CombatViewModel.totalRoomsPerSession)
    }
```

- [ ] **Step 3: `RoomSummaryView.swift`: one canvas for the dive**

Delete the line `        .background(DungeonBackgroundView())` from `body`, and put this comment above the `.safeAreaInset` line:

```swift
        // No canvas of its own: the dive's, behind this view, is at the room's depth. A second one drew room 1's canvas
        // over it, and the torch snapped back to full strength between rooms.
```

- [ ] **Step 4: Commit** (Tasks 2 and 3 together)

```bash
git add ios/PurgeQuest/Extensions/Color+Theme.swift ios/PurgeQuest/Views/Components/DungeonBackgroundView.swift ios/PurgeQuest/Views/Combat/CombatView.swift ios/PurgeQuest/Views/Combat/RoomSummaryView.swift
git commit -m "The dive's canvas goes down with the rooms, eased by a spring; the room summary shares it"
```

---

### Task 4: The tour hook and the depth shots

**Files:**
- Modify: `ios/PurgeQuest/UITestSupport.swift`
- Modify: `ios/PurgeQuestUITests/AppearanceTourUITests.swift`

**Interfaces:**
- Produces: `UITestSupport.forcedDepthTenths: Int?` (Task 3 consumes it).

- [ ] **Step 1: The flag**

In `UITestSupport.swift`, add a line to the header list under `-UITestFamily`:

```swift
//    -UITestDepth <tenths>  force the dive canvas's descent, 0 (the first room) to 10 (the last), e.g. 10
```

and add, after `forcedComboTenths`:

```swift
    /// The descent a tour launch forces onto the dive's canvas, from `-UITestDepth 10` (tenths: 0 is the first room, 10 the
    /// last), or nil. A tour cannot play four rooms before the screenshot.
    static var forcedDepthTenths: Int? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestDepth") else { return nil }
        return Int(raw)
        #else
        return nil
        #endif
    }
```

- [ ] **Step 2: The shots**

Replace `testZComboRim` and its comment with:

```swift
    /// The combo on the first card's rim, at x1.5 (the inner line and a steady glow) and x2.0 (the strongest glow), in
    /// Light and Dark. The app is told the combo (`-UITestCombo`, in tenths), because a tour cannot earn one. Best-effort,
    /// and last, like the poses. The video vignette and the Live Photo glow are not shot: they need a video and a Live
    /// Photo in the simulator's library, which the synthetic library does not have.
    ///
    /// It also shoots the dive's canvas in its first and last room (`-UITestDepth 0` and `10`), in Light and Dark. They
    /// live here, not in a test of their own, because `ios.yml` skips this test in the gate job (whose time is tight)
    /// and runs it only in the tour. The name stays, so that skip line keeps working.
    @MainActor
    func testZComboRim() {
        for mode in ["dark", "light"] {
            for tenths in ["15", "20"] {
                captureFirstCard(mode, label: "combo x\(tenths)", shotName: "\(mode)-17-combo-\(tenths)",
                                 extra: ["-UITestCombo", tenths])
            }
            for (room, tenths) in [("room1", "0"), ("room5", "10")] {
                captureFirstCard(mode, label: "depth \(room)", shotName: "\(mode)-18-depth-\(room)",
                                 extra: ["-UITestDepth", tenths])
            }
        }
    }
```

- [ ] **Step 3: Commit**

```bash
git add ios/PurgeQuest/UITestSupport.swift ios/PurgeQuestUITests/AppearanceTourUITests.swift
git commit -m "Tour: -UITestDepth, and the dive's canvas shot in its first and last room"
```

---

### Task 5: Docs, count, and the PR

**Files:**
- Modify: `README.md` (the Linux harness line: 473 to 478 tests, and the text-contrast mention)
- Modify: `docs/design/DESIGN_SYSTEM.md` (rule 11)
- Modify: `docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md` (already done in this PR)

- [ ] **Step 1: README.** Replace `473 tests in 35 suites` with `478 tests in 35 suites` and `the torch's strength and the text contrast under it` with `the torch's strength, how the canvas goes down with a dive's rooms, and the text contrast under both`.
- [ ] **Step 2: Rule 11.** Append to rule 11: `The canvas goes down with a dive's rooms (\`LightSource.look\`): the torch burns lower and the vignette darkens, eased once when the room changes.`
- [ ] **Step 3: Commit, push, open the PR** (`gh api` REST, ready for review, base `main`). Subscribe to its activity. Read the per-step CI results, not only the suite conclusions.
- [ ] **Step 4: Report** with the tour's room 1 and room 5 shots, the correction to Part 1, and one decision question.

---

## Self-review

- **Spec coverage.** 5.1: the table (Task 1 constants and `look`), every other screen at 0 (default `intensity`), the spring and Reduce Motion (Task 3 step 2), one canvas (Task 3 step 3), after the last room (the clamp in `descent`, tested), the hook (Task 4). 5.2: the far shade is gone (Task 1 removes `farShadeReach`, Task 3 drops the layer) and the corner is tested at every descent (Task 1 test 5). Section 6's five tests are Task 1.
- **Placeholders.** None.
- **Types.** `CanvasLook`'s four fields and `vignetteStrength(atRadius:)` are used as defined in the tests and the view. `LightSource.descent(room:of:)` is called with `combat.roomNumber` and `CombatViewModel.totalRoomsPerSession`, both `Int`. `forcedDepthTenths` is `Int?` in Task 3 and Task 4.
