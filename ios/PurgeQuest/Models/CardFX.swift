//
//  CardFX.swift
//  PurgeQuest
//
//  The numbers behind the combat card's depth and commit feel (design:
//  docs/superpowers/specs/2026-11-27-combat-card-depth-design.md, sections 3 and 4), the torch every screen
//  shares, and how the canvas goes down with a dive's rooms
//  (docs/superpowers/specs/2026-11-28-atmosphere-and-light-design.md, sections 4 and 5). Views render what this
//  decides and decide nothing themselves. Foundation only, so the Linux harness checks it.
//

import Foundation

/// Whether decorative effects run. Reduce Motion or Low Power Mode turns every one of them into a still.
nonisolated enum FXGate: Equatable {
    case live
    case still

    init(reduceMotion: Bool, lowPowerMode: Bool) {
        self = (reduceMotion || lowPowerMode) ? .still : .live
    }

    var isStill: Bool { self == .still }
}

/// One torch for every lit surface: the card, the panels and the canvas. It sits at the top, 15 degrees left of
/// vertical, so light travels down and slightly right and shadows fall the same way.
nonisolated enum LightSource {
    static let angleDegrees: Double = 15

    /// A unit vector in screen coordinates (y points down): the way the light travels.
    static var direction: (x: Double, y: Double) {
        let a = angleDegrees * .pi / 180
        return (sin(a), cos(a))
    }

    /// Where a shadow of this depth falls, in points.
    static func shadowOffset(depth: Double) -> (x: Double, y: Double) {
        let d = direction
        return (d.x * depth, d.y * depth)
    }

    /// Gradient end points, in the unit square, for a highlight that starts on the lit side. `shiftDegrees` swings
    /// the light, so a tilting card catches it differently.
    static func highlightPoints(shiftDegrees: Double = 0) -> (start: (x: Double, y: Double), end: (x: Double, y: Double)) {
        let a = (angleDegrees + shiftDegrees) * .pi / 180
        let sx = sin(a) / 2
        let sy = cos(a) / 2
        return ((0.5 - sx, 0.5 - sy), (0.5 + sx, 0.5 + sy))
    }

    // MARK: The torch every screen shares

    /// Where the torch sits on a screen's top edge, as a share of its width. Left of centre, so light travels right,
    /// as the card's does.
    static let torchX: Double = 0.30

    /// How far the torch's pool reaches, in points. It fades linearly to nothing at this distance.
    static let torchReach: Double = 420

    /// The torch's strength at its centre. Dark: the "Glow" the owner chose on 28 November 2026, a gold light. Light:
    /// a warm wash that must not darken the cream (the dark-brown pool it replaces lowered it by about 12%).
    static func torchAlpha(isDark: Bool) -> Double {
        isDark ? 0.08 : 0.14
    }

    /// The torch's colour: the brand's mid-plate gold in Dark, the plate's bevel highlight in Light. Both are existing
    /// tokens, so no new hue enters the app.
    static func torchColor(isDark: Bool) -> ThemeRGB {
        isDark ? ThemePalette.Gold.plateStops[2].color : ThemePalette.Gold.bevel
    }

    /// The faint rim a flat tile takes from the torch: white on the side the light comes from, black on the far side.
    static let rimHighlightAlpha: Double = 0.16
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

    /// What the canvas draws at a descent, before any environment. Descent 0 is the canvas every screen outside a dive has.
    /// The torch burns lower and the vignette darkens with every room, and in Dark it closes in. Light's vignette keeps its
    /// reach: its dimmest text has only a little contrast to spare at the corners.
    private static func depthLook(descent: Double, isDark: Bool) -> CanvasLook {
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
}

/// What the canvas draws at one descent: the torch's strength and the vignette's strength and reach. Views draw it
/// and decide nothing.
nonisolated struct CanvasLook: Equatable {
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

    /// The vignette's strength `radius` points from the screen's centre: none inside `vignetteStart`, full outside
    /// `vignetteEnd`, a straight ramp between, as the canvas's radial gradient draws it.
    func vignetteStrength(atRadius radius: Double) -> Double {
        let span: Double = vignetteEnd - vignetteStart
        guard span > 0 else { return radius >= vignetteEnd ? vignetteAlpha : 0 }
        let along: Double = min(max((radius - vignetteStart) / span, 0), 1)
        return vignetteAlpha * along
    }
}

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
nonisolated struct EdgeBlob: Equatable, Sendable {
    let x: Double
    let y: Double
    let radius: Double
}

/// What a drag looks like: how far toward Delete or Keep, how the card tilts and lifts, whether the commit line has
/// been crossed. `dx` is negative toward Delete. The gesture's raw translation, not any number here, decides a commit.
nonisolated struct SwipeProgress: Equatable {
    enum Side: Equatable { case delete, keep }

    /// The commit line, in points. Matches `SwipeMediaCard.commitThreshold`.
    static let threshold: Double = 110
    /// Arms at the full threshold and lets go below 90%, so jitter at the line cannot repeat a haptic.
    static let armAt: Double = 1.0
    static let disarmBelow: Double = 0.9
    static let maxTiltY: Double = 10
    static let maxTiltX: Double = 8
    /// The drag distance at which the photo has fully lifted.
    static let liftDistance: Double = 60
    /// Past the line, the card is drawn this fraction of the excess toward the tear, up to the cap (points).
    static let pullFactor: Double = 0.25
    static let pullCap: Double = 24
    /// Degrees the light swings per degree of Y tilt: 20 at full tilt.
    static let highlightSwing: Double = 2

    let dx: Double
    let dy: Double
    let gate: FXGate
    /// The side the card is armed for, with hysteresis from `wasArmed`.
    let armed: Side?

    init(dx: Double, dy: Double, gate: FXGate, wasArmed: Side? = nil) {
        self.dx = dx
        self.dy = dy
        self.gate = gate
        let side: Side? = dx < 0 ? .delete : (dx > 0 ? .keep : nil)
        let ratio = abs(dx) / Self.threshold
        if let side, ratio >= Self.armAt {
            armed = side
        } else if let side, wasArmed == side, ratio >= Self.disarmBelow {
            armed = side
        } else {
            armed = nil
        }
    }

    var side: Side? { dx < 0 ? .delete : (dx > 0 ? .keep : nil) }

    /// -1 (full Delete) to +1 (full Keep).
    var signed: Double { min(1, max(-1, dx / Self.threshold)) }

    /// 0 to 1, how far toward whichever side.
    var strength: Double { abs(signed) }

    var tiltY: Double {
        gate.isStill ? 0 : min(1, max(-1, dx / (Self.threshold * 1.5))) * Self.maxTiltY
    }

    var tiltX: Double {
        gate.isStill ? 0 : -min(1, max(-1, dy / (Self.threshold * 2))) * Self.maxTiltX
    }

    /// 0 to 1. Not gated: it is the drag itself, so the sense of lift never goes away.
    var lift: Double { min(1, (dx * dx + dy * dy).squareRoot() / Self.liftDistance) }

    /// A cosmetic nudge toward the tear, in points (negative is left). Delete only; the barrier holds the card.
    var pull: Double {
        guard !gate.isStill, dx < -Self.threshold else { return 0 }
        return -min(Self.pullCap, Self.pullFactor * (-dx - Self.threshold))
    }

    /// Degrees the frame's lit edge swings with the tilt.
    var highlightShift: Double { tiltY * Self.highlightSwing }
}

/// The reach of the two drag overlays, as fractions of the card's width. The tear is a jagged crimson void from the
/// left edge, the barrier a brass ward along the right. Both are strongest at the edge and fade to nothing inward,
/// and neither can ever pass its limit.
nonisolated enum EdgeOverlay {
    static let tearMaxWidth: Double = 0.34
    static let barrierMaxWidth: Double = 0.24
    static let tearEdgeAlpha: Double = 0.55
    static let barrierEdgeAlpha: Double = 0.5
    /// How much of the full width an unarmed overlay reaches; arming opens it to the whole.
    static let unarmedShare: Double = 0.8

    static func tearWidth(strength: Double, armed: Bool) -> Double {
        tearMaxWidth * clamp(strength) * (armed ? 1 : unarmedShare)
    }

    static func barrierWidth(strength: Double, armed: Bool) -> Double {
        barrierMaxWidth * clamp(strength) * (armed ? 1 : unarmedShare)
    }

    static func tearAlpha(strength: Double) -> Double { tearEdgeAlpha * clamp(strength) }

    static func barrierAlpha(strength: Double) -> Double { barrierEdgeAlpha * clamp(strength) }

    private static func clamp(_ value: Double) -> Double { min(1, max(0, value)) }
}

/// What the two screen-edge overlays are told while a card is dragged. The tear sits at the screen's left edge for a
/// Delete drag and the barrier at the right for a Keep drag, so they stay put while the card moves under them (drawn
/// on the card itself, they slid off the screen with it). Only the side being dragged is ever above zero.
nonisolated struct EdgeSignal: Equatable {
    var tearStrength: Double
    var tearArmed: Bool
    var barrierStrength: Double
    var barrierArmed: Bool

    init(tearStrength: Double, tearArmed: Bool, barrierStrength: Double, barrierArmed: Bool) {
        self.tearStrength = tearStrength
        self.tearArmed = tearArmed
        self.barrierStrength = barrierStrength
        self.barrierArmed = barrierArmed
    }

    init(progress: SwipeProgress) {
        let strength: Double = progress.strength
        tearStrength = progress.side == .delete ? strength : 0
        barrierStrength = progress.side == .keep ? strength : 0
        tearArmed = progress.armed == .delete
        barrierArmed = progress.armed == .keep
    }

    /// Nothing dragged: both overlays are gone.
    static let rest = EdgeSignal(tearStrength: 0, tearArmed: false, barrierStrength: 0, barrierArmed: false)
}
