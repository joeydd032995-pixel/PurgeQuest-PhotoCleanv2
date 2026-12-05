//
//  Color+Theme.swift
//  PurgeQuest
//
//  Adaptive design tokens, resolved along two independent axes:
//    appearance  Light or Dark (follows the system, or the user's choice), and
//    palette     Classic (charcoal / parchment) or Verdigris (green-black / sage),
//                chosen in Settings and published through `ThemeStore`.
//  Values live in ThemePalette so contrast is unit tested; the names below are
//  the long-standing ones, so existing views pick up both axes automatically.
//
//  Two kinds of gold on purpose:
//   - `questAmber` is gold *as an accent*: text, icons and tints. It deepens in
//     Light so it stays legible on light surfaces.
//   - `goldInk` / `LinearGradient.goldPlate` is the brand gold *plate*
//     (buttons, badges, emblem) and looks the same everywhere.
//  No neon, pastel, or rainbow tones anywhere, and no purple. The one blue-violet is the
//  indigo (`behemothIndigo`) that the Bestiary mockup uses for Storage Behemoths.
//

import SwiftUI
import UIKit

extension UIColor {
    convenience init(_ rgb: ThemeRGB, alpha: CGFloat = 1) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: alpha)
    }

    /// A dynamic color that resolves to `pair.light` or `pair.dark` with the
    /// appearance of whatever it is drawn in.
    static func adaptive(_ pair: ThemePair) -> UIColor {
        UIColor { traits in
            UIColor(traits.userInterfaceStyle == .dark ? pair.dark : pair.light)
        }
    }
}

/// The palette-dependent colors for one `ColorTheme`, built once so that every
/// read returns the same instance (and UIKit never has to re-resolve a stale one).
private struct ThemeColors {
    let canvas: Color
    let canvasTop: Color
    let surface: Color
    let surfaceRaised: Color
    let hairline: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let onAccent: Color
    let vignetteInk: Color
    let overlay: Color
    /// One cached color per step, built from the pure rule so the mapping lives in one place (`Elevation.fill(in:)`).
    private let fills: [Elevation: Color]

    func fill(_ elevation: Elevation) -> Color {
        fills[elevation] ?? surface
    }

    init(_ neutrals: ThemeNeutrals) {
        canvas = Color(neutrals.canvas)
        canvasTop = Color(neutrals.canvasTop)
        surface = Color(neutrals.surface)
        surfaceRaised = Color(neutrals.surfaceRaised)
        hairline = Color(neutrals.hairline)
        textPrimary = Color(neutrals.textPrimary)
        textSecondary = Color(neutrals.textSecondary)
        textTertiary = Color(neutrals.textTertiary)
        onAccent = Color(neutrals.onAccent)
        // The vignette's ink, opaque. How strong it is and how far it reaches belong to `LightSource.look`.
        vignetteInk = Color(ThemePair(
            light: LightSource.vignetteInk(isDark: false, neutrals: neutrals),
            dark: LightSource.vignetteInk(isDark: true, neutrals: neutrals)
        ))
        overlay = Color(neutrals.overlay)
        var steps: [Elevation: Color] = [:]
        for step in Elevation.allCases { steps[step] = Color(step.fill(in: neutrals)) }
        fills = steps
    }

    static let classic = ThemeColors(ThemePalette.classic)
    static let verdigris = ThemeColors(ThemePalette.verdigris)

    /// The palette the user chose (see `ThemeStore`).
    static var current: ThemeColors {
        ThemeStore.shared.current == .verdigris ? verdigris : classic
    }
}

extension Color {
    /// A color that resolves to `pair.light` or `pair.dark` with the current appearance.
    init(_ pair: ThemePair) {
        self.init(uiColor: UIColor.adaptive(pair))
    }

    /// A fixed color, identical in both appearances.
    init(_ rgb: ThemeRGB) {
        self.init(uiColor: UIColor(rgb))
    }

    // Neutrals: these follow the chosen palette as well as the appearance.
    static var dungeonVoid: Color       { ThemeColors.current.canvas }          // canvas
    static var dungeonStone: Color      { ThemeColors.current.surface }         // cards and panels
    static var dungeonStoneLight: Color { ThemeColors.current.surfaceRaised }   // wells (recessed in Light)
    static var dungeonAsh: Color        { ThemeColors.current.hairline }        // hairline border
    /// The fill of something that floats (a bottom bar, the glossary tip). Light: the card's fill; Dark: the well's.
    static var dungeonOverlay: Color    { ThemeColors.current.overlay }
    /// The fill of an elevation step, for the current palette. `DungeonPanelBackground` reads it; views should not.
    static func dungeonFill(_ elevation: Elevation) -> Color { ThemeColors.current.fill(elevation) }
    /// The ink a Light shadow is drawn in: the canvas's own faint warm or green tint, never pure black. Dark casts none.
    static var dungeonShadowInk: Color  { ThemeColors.current.vignetteInk }

    // Text
    static var textPrimary: Color       { ThemeColors.current.textPrimary }
    static var textSecondary: Color     { ThemeColors.current.textSecondary }
    static var textTertiary: Color      { ThemeColors.current.textTertiary }

    /// Ink for text/icons on an accent fill (dark on bright dark-mode accents, cream on deep light-mode ones).
    static var onAccent: Color          { ThemeColors.current.onAccent }

    /// The ink of the canvas's edge shading: black in Dark, a faint palette tint in Light. Opaque: how strong it is
    /// comes from `LightSource.look`.
    static var canvasVignetteInk: Color { ThemeColors.current.vignetteInk }

    // Accents (gamified zones only): shared by every palette.
    static let questAmber        = Color(ThemePalette.amber)           // treasure gold
    static let questAmberDeep    = Color(ThemePalette.amberDeep)
    static let combatCrimson     = Color(ThemePalette.crimson)         // brick
    static let combatCrimsonDeep = Color(ThemePalette.crimsonDeep)
    static let gemEmerald        = Color(ThemePalette.emerald)         // reward jade
    static let gemEmeraldDeep    = Color(ThemePalette.emeraldDeep)
    /// Arcane accent (verdigris jade). Historic name kept for compatibility.
    static let xpViolet          = Color(ThemePalette.jade)
    static let videoSapphire     = Color(ThemePalette.sapphire)        // steel blue

    // Bestiary family hues
    static let behemothIndigo    = Color(ThemePalette.indigo)
    static let dragonCoral       = Color(ThemePalette.coral)
    static let glitchRose        = Color(ThemePalette.rose)

    // Role colors (UI_ASSESSMENT 7.3): one meaning each. New code uses these. The older names above stay until the
    // 7.9 migration moves their last call sites.
    static let brass  = Color(ThemePalette.brass)    // reward, focus, selected outline
    static let ember  = Color(ThemePalette.ember)    // destruction and loss
    static let patina = Color(ThemePalette.patina)   // keep, success, measured results
    static let ice    = Color(ThemePalette.ice)      // information and pending

    /// Wordmark and display titles.
    static let goldTitle         = Color(ThemePalette.goldTitle)

    // Brand gold plate: the same in every palette and appearance.
    static let goldInk           = Color(ThemePalette.Gold.ink)
    static let goldRim           = Color(ThemePalette.Gold.rim)
    static let goldBevel         = Color(ThemePalette.Gold.bevel)
    /// Mid-plate gold, for small fills (badges, chips) that need the brand gold.
    static let goldFill          = Color(ThemePalette.Gold.plateStops[2].color)

    // Text on the glass strip over a photograph. The strip is one dark glass in every palette and
    // appearance (a photo can be white), so these are fixed colors rather than pairs. Light-mode
    // accents drawn there measured 2.2:1; these clear 4.5:1 over a white photo.
    static let onGlass           = Color(ThemePalette.Glass.text)
    static let onGlassMuted      = Color(ThemePalette.Glass.textSecondary)
    static let brassOnGlass      = Color(ThemePalette.Glass.brass)
    static let patinaOnGlass     = Color(ThemePalette.Glass.patina)
    /// The tint laid over the blur behind that text.
    static let glassFill         = Color(ThemePalette.Glass.fill).opacity(ThemePalette.Glass.fillOpacity)
}

extension ShapeStyle where Self == Color {
    static var dungeonVoid: Color       { .dungeonVoid }
    static var dungeonStone: Color      { .dungeonStone }
    static var dungeonStoneLight: Color { .dungeonStoneLight }
    static var dungeonAsh: Color        { .dungeonAsh }
    static var questAmber: Color        { .questAmber }
    static var questAmberDeep: Color    { .questAmberDeep }
    static var combatCrimson: Color     { .combatCrimson }
    static var combatCrimsonDeep: Color { .combatCrimsonDeep }
    static var gemEmerald: Color        { .gemEmerald }
    static var gemEmeraldDeep: Color    { .gemEmeraldDeep }
    static var xpViolet: Color          { .xpViolet }
    static var videoSapphire: Color     { .videoSapphire }
    static var behemothIndigo: Color    { .behemothIndigo }
    static var dragonCoral: Color       { .dragonCoral }
    static var glitchRose: Color        { .glitchRose }
    static var brass: Color             { .brass }
    static var ember: Color             { .ember }
    static var patina: Color            { .patina }
    static var ice: Color               { .ice }
    static var textPrimary: Color       { .textPrimary }
    static var textSecondary: Color     { .textSecondary }
    static var textTertiary: Color      { .textTertiary }
    static var onAccent: Color          { .onAccent }
    static var goldTitle: Color         { .goldTitle }
    static var goldInk: Color           { .goldInk }
    static var onGlass: Color           { .onGlass }
    static var onGlassMuted: Color      { .onGlassMuted }
    static var brassOnGlass: Color      { .brassOnGlass }
    static var patinaOnGlass: Color     { .patinaOnGlass }
}

// Barely-tonal fills only. Harsh glow gradients are gone; these read as flat
// color with a hint of depth for progress fills and framed panels.
extension LinearGradient {
    /// The canvas gradient; follows the chosen palette.
    static var dungeonBackground: LinearGradient {
        let colors = ThemeColors.current
        return LinearGradient(
            colors: [colors.canvasTop, colors.canvas],
            startPoint: .top, endPoint: .bottom
        )
    }
    static let amberGlow = LinearGradient(
        colors: [.questAmber, .questAmberDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let crimsonGlow = LinearGradient(
        colors: [.combatCrimson, .combatCrimsonDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let emeraldGlow = LinearGradient(
        colors: [.gemEmerald, .gemEmeraldDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    /// The brand gold plate (Continue button, badges). Lighter at the top,
    /// bronze at the lower edge, identical in every palette and appearance.
    static let goldPlate = LinearGradient(
        stops: ThemePalette.Gold.plateStops.map { Gradient.Stop(color: Color($0.color), location: $0.location) },
        startPoint: .top, endPoint: .bottom
    )
}
