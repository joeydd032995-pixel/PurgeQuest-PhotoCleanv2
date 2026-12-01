import Testing
import Foundation
@testable import PurgeQuest

@Suite struct CardFXTests {

    private func close(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool { abs(a - b) < tolerance }

    // MARK: Gate

    @Test func reduceMotionOrLowPowerMakesEveryEffectAStill() {
        #expect(FXGate(reduceMotion: false, lowPowerMode: false) == .live)
        #expect(FXGate(reduceMotion: true, lowPowerMode: false) == .still)
        #expect(FXGate(reduceMotion: false, lowPowerMode: true) == .still)
        #expect(FXGate(reduceMotion: true, lowPowerMode: true) == .still)
        #expect(FXGate.still.isStill)
        #expect(!FXGate.live.isStill)
    }

    // MARK: Light

    @Test func theLightDirectionIsAUnitVectorLeaningRight() {
        let d = LightSource.direction
        #expect(close(d.x * d.x + d.y * d.y, 1))
        #expect(d.x > 0, "the torch is left of centre, so light travels right")
        #expect(d.y > 0.9, "and mostly down")
    }

    @Test func aShadowOffsetFollowsTheLightAndScalesWithDepth() {
        let shallow = LightSource.shadowOffset(depth: 2)
        let deep = LightSource.shadowOffset(depth: 10)
        #expect(close(deep.x, shallow.x * 5))
        #expect(close(deep.y, shallow.y * 5))
        #expect(deep.x > 0 && deep.y > deep.x)
        let none = LightSource.shadowOffset(depth: 0)
        #expect(none.x == 0 && none.y == 0)
    }

    @Test func theHighlightRunsFromTheLitSideAndSwingsWithTheShift() {
        let rest = LightSource.highlightPoints()
        #expect(rest.start.y < rest.end.y, "from the top, where the torch is")
        #expect(rest.start.x < rest.end.x)
        #expect(close((rest.start.x + rest.end.x) / 2, 0.5) && close((rest.start.y + rest.end.y) / 2, 0.5))
        let swung = LightSource.highlightPoints(shiftDegrees: 20)
        #expect(swung.start.x < rest.start.x, "a positive shift swings the light's start point left and down")
        #expect(swung.start.y > rest.start.y)
    }

    // MARK: Torch

    @Test func theTorchSitsLeftOfCentreAndItsLightTravelsRight() {
        #expect(LightSource.torchX > 0 && LightSource.torchX < 0.5)
        #expect(LightSource.direction.x > 0, "left of centre, so the light travels right, as the card's does")
        #expect(LightSource.torchReach > 0)
    }

    @Test func theDarkTorchIsTheGlowTheOwnerChose() {
        #expect(close(LightSource.torchAlpha(isDark: true), 0.08), "Glow, chosen on 28 November 2026")
        #expect(LightSource.torchAlpha(isDark: false) > 0)
    }

    @Test func theTorchLightsTheDarkCanvasAndDoesNotStainTheLightOne() {
        for theme in ColorTheme.allCases {
            let canvas = ThemePalette.neutrals(for: theme).canvasTop
            let darkAlpha = LightSource.torchAlpha(isDark: true)
            let darkLit = LightSource.torchColor(isDark: true).over(canvas.dark, alpha: darkAlpha)
            #expect(darkLit.relativeLuminance > canvas.dark.relativeLuminance, "\(theme) Dark")
            let lightAlpha = LightSource.torchAlpha(isDark: false)
            let lightLit = LightSource.torchColor(isDark: false).over(canvas.light, alpha: lightAlpha)
            let lowest = canvas.light.relativeLuminance * 0.98
            #expect(lightLit.relativeLuminance > lowest, "\(theme) Light: a warm wash, not the stain the old pool was")
        }
    }

    @Test func textStaysReadableAtTheTorchsBrightestPoint() {
        for theme in ColorTheme.allCases {
            let n = ThemePalette.neutrals(for: theme)
            for isDark in [true, false] {
                let alpha = LightSource.torchAlpha(isDark: isDark)
                let lit = LightSource.torchColor(isDark: isDark).over(n.canvasTop.resolved(isDark: isDark), alpha: alpha)
                for text in [n.textPrimary, n.textSecondary, n.textTertiary] {
                    let ratio = text.resolved(isDark: isDark).contrast(with: lit)
                    #expect(ratio >= 4.5, "\(theme), dark: \(isDark)")
                }
            }
        }
    }

    @Test func theRimIsFaintAndNeverAFrame() {
        #expect(LightSource.rimHighlightAlpha > 0 && LightSource.rimHighlightAlpha <= 0.3)
        #expect(LightSource.rimShadeAlpha > 0 && LightSource.rimShadeAlpha <= 0.3)
    }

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

    // MARK: Progress and arming

    @Test func progressIsSignedAndClamped() {
        #expect(close(SwipeProgress(dx: -55, dy: 0, gate: .live).signed, -0.5))
        #expect(close(SwipeProgress(dx: 55, dy: 0, gate: .live).signed, 0.5))
        #expect(SwipeProgress(dx: -900, dy: 0, gate: .live).signed == -1)
        #expect(SwipeProgress(dx: 900, dy: 0, gate: .live).signed == 1)
        #expect(close(SwipeProgress(dx: -55, dy: 0, gate: .live).strength, 0.5))
        #expect(SwipeProgress(dx: -10, dy: 0, gate: .live).side == .delete)
        #expect(SwipeProgress(dx: 10, dy: 0, gate: .live).side == .keep)
    }

    @Test func noDragIsNotArmed() {
        let p = SwipeProgress(dx: 0, dy: 0, gate: .live)
        #expect(p.armed == nil)
        #expect(p.side == nil)
        #expect(p.signed == 0)
    }

    @Test func armsAtTheThresholdAndHoldsDownToNinetyPercent() {
        var p = SwipeProgress(dx: -109, dy: 0, gate: .live)
        #expect(p.armed == nil, "109 of 110 is not there yet")
        p = SwipeProgress(dx: -110, dy: 0, gate: .live, wasArmed: p.armed)
        #expect(p.armed == .delete, "arms exactly at the threshold")
        p = SwipeProgress(dx: -100, dy: 0, gate: .live, wasArmed: p.armed)
        #expect(p.armed == .delete, "91% still holds")
        p = SwipeProgress(dx: -98, dy: 0, gate: .live, wasArmed: p.armed)
        #expect(p.armed == nil, "89% lets go")
        p = SwipeProgress(dx: -100, dy: 0, gate: .live, wasArmed: p.armed)
        #expect(p.armed == nil, "and 91% does not arm again from nothing")
    }

    @Test func aWobbleAroundTheThresholdArmsOnce() {
        var armedCount = 0
        var wasArmed: SwipeProgress.Side? = nil
        for dx in [-111.0, -109.0, -111.0, -108.0, -112.0, -107.0] {
            let p = SwipeProgress(dx: dx, dy: 0, gate: .live, wasArmed: wasArmed)
            if p.armed != nil && wasArmed == nil { armedCount += 1 }
            wasArmed = p.armed
        }
        #expect(armedCount == 1, "one detent, not six")
    }

    @Test func crossingToTheOtherSideNeedsTheFullThreshold() {
        let p = SwipeProgress(dx: 100, dy: 0, gate: .live, wasArmed: .delete)
        #expect(p.armed == nil, "armed for delete does not carry over to keep at 91%")
        let q = SwipeProgress(dx: 110, dy: 0, gate: .live, wasArmed: .delete)
        #expect(q.armed == .keep)
    }

    // MARK: Tilt

    @Test func tiltFollowsTheDragAndIsClamped() {
        #expect(close(SwipeProgress(dx: 55, dy: 0, gate: .live).tiltY, 10.0 / 3))
        #expect(SwipeProgress(dx: 165, dy: 0, gate: .live).tiltY == 10)
        #expect(SwipeProgress(dx: 5000, dy: 0, gate: .live).tiltY == 10)
        #expect(SwipeProgress(dx: -5000, dy: 0, gate: .live).tiltY == -10)
        #expect(SwipeProgress(dx: 0, dy: 220, gate: .live).tiltX == -8)
        #expect(SwipeProgress(dx: 0, dy: -220, gate: .live).tiltX == 8)
        #expect(close(SwipeProgress(dx: 165, dy: 0, gate: .live).highlightShift, 20), "the light swings 20 degrees at full tilt")
    }

    @Test func tiltIsOffUnderTheGate() {
        let p = SwipeProgress(dx: 165, dy: 220, gate: .still)
        #expect(p.tiltY == 0)
        #expect(p.tiltX == 0)
        #expect(p.highlightShift == 0)
    }

    @Test func liftGrowsWithDistanceAndSurvivesTheGate() {
        #expect(SwipeProgress(dx: 0, dy: 0, gate: .live).lift == 0)
        #expect(close(SwipeProgress(dx: 30, dy: 40, gate: .live).lift, 50.0 / 60))
        #expect(SwipeProgress(dx: 600, dy: 0, gate: .live).lift == 1)
        #expect(close(SwipeProgress(dx: 30, dy: 40, gate: .still).lift, 50.0 / 60), "never remove the sense of lift")
    }

    // MARK: Pull

    @Test func pullIsDeleteOnlyAndStartsPastTheThreshold() {
        #expect(SwipeProgress(dx: -110, dy: 0, gate: .live).pull == 0, "nothing at the line itself")
        #expect(close(SwipeProgress(dx: -120, dy: 0, gate: .live).pull, -2.5), "a quarter of the 10 pt beyond")
        #expect(SwipeProgress(dx: -400, dy: 0, gate: .live).pull == -24, "capped at 24 pt")
        #expect(SwipeProgress(dx: 200, dy: 0, gate: .live).pull == 0, "keep has no pull: the barrier holds the card")
    }

    @Test func pullIsOffUnderTheGate() {
        #expect(SwipeProgress(dx: -400, dy: 0, gate: .still).pull == 0)
    }

    // MARK: Edge overlays

    @Test func edgeOverlaysNeverExceedTheirLimits() {
        for step in 0...20 {
            let s = Double(step) / 20
            for armed in [false, true] {
                #expect(EdgeOverlay.tearWidth(strength: s, armed: armed) <= 0.34 + 1e-12)
                #expect(EdgeOverlay.barrierWidth(strength: s, armed: armed) <= 0.24 + 1e-12)
            }
            #expect(EdgeOverlay.tearAlpha(strength: s) <= 0.55 + 1e-12)
            #expect(EdgeOverlay.barrierAlpha(strength: s) <= 0.5 + 1e-12)
        }
        #expect(EdgeOverlay.tearWidth(strength: 7, armed: true) <= 0.34 + 1e-12, "out-of-range strength is clamped")
        #expect(EdgeOverlay.tearAlpha(strength: -3) == 0)
    }

    @Test func armingWidensTheTearAndTheBarrier() {
        #expect(EdgeOverlay.tearWidth(strength: 1, armed: true) > EdgeOverlay.tearWidth(strength: 1, armed: false))
        #expect(EdgeOverlay.barrierWidth(strength: 1, armed: true) > EdgeOverlay.barrierWidth(strength: 1, armed: false))
        #expect(close(EdgeOverlay.tearWidth(strength: 1, armed: true), 0.34))
        #expect(close(EdgeOverlay.barrierWidth(strength: 1, armed: true), 0.24))
    }

    @Test func nothingShowsWithoutADrag() {
        #expect(EdgeOverlay.tearWidth(strength: 0, armed: false) == 0)
        #expect(EdgeOverlay.barrierWidth(strength: 0, armed: false) == 0)
        #expect(EdgeOverlay.tearAlpha(strength: 0) == 0)
        #expect(EdgeOverlay.barrierAlpha(strength: 0) == 0)
    }

    // MARK: Edge signal (what the screen-edge overlays are told)

    @Test func theScreenEdgesAreSilentAtRest() {
        let rest = EdgeSignal(progress: SwipeProgress(dx: 0, dy: 0, gate: .live))
        #expect(rest == EdgeSignal.rest)
        #expect(rest.tearStrength == 0 && rest.barrierStrength == 0)
        #expect(!rest.tearArmed && !rest.barrierArmed)
    }

    @Test func aDeleteDragOnlyFeedsTheTearAndAKeepDragOnlyTheBarrier() {
        let deleting = EdgeSignal(progress: SwipeProgress(dx: -55, dy: 12, gate: .live))
        #expect(close(deleting.tearStrength, 0.5))
        #expect(deleting.barrierStrength == 0)
        #expect(!deleting.tearArmed && !deleting.barrierArmed)
        let keeping = EdgeSignal(progress: SwipeProgress(dx: 55, dy: -12, gate: .live))
        #expect(close(keeping.barrierStrength, 0.5))
        #expect(keeping.tearStrength == 0)
        #expect(!keeping.tearArmed && !keeping.barrierArmed)
    }

    @Test func theEdgeThatMatchesTheDragArmsAtTheLine() {
        let delete = EdgeSignal(progress: SwipeProgress(dx: -125, dy: 0, gate: .live))
        #expect(delete.tearArmed && !delete.barrierArmed)
        #expect(delete.tearStrength == 1 && delete.barrierStrength == 0)
        let keep = EdgeSignal(progress: SwipeProgress(dx: 125, dy: 0, gate: .live))
        #expect(keep.barrierArmed && !keep.tearArmed)
        #expect(keep.barrierStrength == 1 && keep.tearStrength == 0)
    }
}
