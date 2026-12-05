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
        case .canvas, .raised:   return 0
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
