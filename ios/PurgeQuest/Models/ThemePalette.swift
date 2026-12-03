//
//  ThemePalette.swift
//  PurgeQuest
//
//  The Light and Dark palettes as plain data. Foundation-only so the contrast
//  rules can be unit tested on any platform; Color+Theme.swift turns each pair
//  into an adaptive SwiftUI Color.
//
//  Two palettes (ColorTheme), each with a Light and a Dark side:
//    Classic    charcoal / parchment (default)
//    Verdigris  the original "Verdigris Deep" green-black / pale sage
//  Light-mode accents are deepened so every accent that doubles as text keeps
//  4.5:1 on the light surfaces. Accents and the brand gold are shared. All three text tiers,
//  the dimmest included, clear 4.5:1 on the canvas, the cards and the wells.
//  Text that sits on a photograph uses `Glass`, which does not follow either axis.
//

import Foundation

/// An sRGB color with 0...1 components.
nonisolated struct ThemeRGB: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// 0xRRGGBB.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// WCAG 2.x relative luminance.
    var relativeLuminance: Double {
        func channel(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// WCAG contrast ratio (1...21) against another color, order-independent.
    func contrast(with other: ThemeRGB) -> Double {
        let a = relativeLuminance
        let b = other.relativeLuminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// This color drawn at `alpha` (0...1) over an opaque `background`, as the opaque color the eye sees.
    func over(_ background: ThemeRGB, alpha: Double) -> ThemeRGB {
        ThemeRGB(
            red: red * alpha + background.red * (1 - alpha),
            green: green * alpha + background.green * (1 - alpha),
            blue: blue * alpha + background.blue * (1 - alpha)
        )
    }
}

/// One design token: what it resolves to in each appearance.
nonisolated struct ThemePair: Equatable, Sendable {
    let light: ThemeRGB
    let dark: ThemeRGB

    init(light: ThemeRGB, dark: ThemeRGB) {
        self.light = light
        self.dark = dark
    }

    init(light: UInt32, dark: ThemeRGB) {
        self.init(light: ThemeRGB(hex: light), dark: dark)
    }

    /// The same color in both appearances.
    init(both color: ThemeRGB) {
        self.init(light: color, dark: color)
    }

    func resolved(isDark: Bool) -> ThemeRGB {
        isDark ? dark : light
    }
}

/// The palette-dependent colors: canvas, surfaces, hairline, text, and the ink used
/// on accent fills. Accents and the brand gold are shared by every palette.
nonisolated struct ThemeNeutrals: Sendable {
    /// Screen canvas.
    let canvas: ThemePair
    /// Top of the canvas gradient (a touch off the canvas for depth).
    let canvasTop: ThemePair
    /// Cards and panels.
    let surface: ThemePair
    /// Wells, stages and raised chips inside a card.
    let surfaceRaised: ThemePair
    /// Hairline borders.
    let hairline: ThemePair
    let textPrimary: ThemePair
    let textSecondary: ThemePair
    let textTertiary: ThemePair
    /// Ink for text and icons sitting on an accent fill: dark on the bright
    /// Dark-mode accents, cream on the deepened Light-mode ones.
    let onAccent: ThemePair
    /// Tint of the faint edge shading in Light mode (Dark mode always shades with black).
    let lightVignetteTint: ThemeRGB

    /// Backgrounds that body text sits on.
    var textBackgrounds: [(name: String, pair: ThemePair)] {
        [("canvas", canvas), ("surface", surface), ("surfaceRaised", surfaceRaised)]
    }
}

nonisolated enum ThemePalette {
    // MARK: Neutrals by palette

    /// Charcoal in Dark, parchment in Light.
    static let classic = ThemeNeutrals(
        canvas: ThemePair(light: 0xF4F4EC, dark: ThemeRGB(hex: 0x1B1A19)),
        canvasTop: ThemePair(light: 0xF9F9F2, dark: ThemeRGB(hex: 0x141413)),
        surface: ThemePair(light: 0xFBFAF4, dark: ThemeRGB(hex: 0x2A2927)),
        surfaceRaised: ThemePair(light: 0xECE9DB, dark: ThemeRGB(hex: 0x353431)),
        hairline: ThemePair(light: 0xD9D4C0, dark: ThemeRGB(hex: 0x45433F)),
        textPrimary: ThemePair(light: 0x1B1B17, dark: ThemeRGB(hex: 0xF2EFE9)),
        textSecondary: ThemePair(light: 0x5A574A, dark: ThemeRGB(hex: 0xBCB8B0)),
        textTertiary: ThemePair(light: 0x6B6859, dark: ThemeRGB(hex: 0xA19D94)),
        onAccent: ThemePair(light: 0xFFFBF0, dark: ThemeRGB(hex: 0x141413)),
        lightVignetteTint: ThemeRGB(red: 0.36, green: 0.29, blue: 0.12)
    )

    /// The original green-black ("Verdigris Deep") in Dark, pale sage in Light.
    static let verdigris = ThemeNeutrals(
        canvas: ThemePair(light: 0xEEF2EA, dark: ThemeRGB(red: 0.047, green: 0.082, blue: 0.071)),
        canvasTop: ThemePair(light: 0xF4F7F1, dark: ThemeRGB(red: 0.031, green: 0.059, blue: 0.047)),
        surface: ThemePair(light: 0xF9FBF6, dark: ThemeRGB(red: 0.078, green: 0.129, blue: 0.110)),
        surfaceRaised: ThemePair(light: 0xE2E9DE, dark: ThemeRGB(red: 0.106, green: 0.165, blue: 0.141)),
        hairline: ThemePair(light: 0xCCD6C7, dark: ThemeRGB(red: 0.149, green: 0.216, blue: 0.188)),
        textPrimary: ThemePair(light: 0x13201B, dark: ThemeRGB(red: 0.937, green: 0.949, blue: 0.937)),
        textSecondary: ThemePair(light: 0x44564E, dark: ThemeRGB(hex: 0x9CAEA4)),
        textTertiary: ThemePair(light: 0x596A62, dark: ThemeRGB(hex: 0x819389)),
        onAccent: ThemePair(light: 0xFFFBF0, dark: ThemeRGB(red: 0.047, green: 0.082, blue: 0.071)),
        lightVignetteTint: ThemeRGB(red: 0.12, green: 0.25, blue: 0.17)
    )

    static func neutrals(for theme: ColorTheme) -> ThemeNeutrals {
        switch theme {
        case .classic:   return classic
        case .verdigris: return verdigris
        }
    }

    // MARK: Accents (usable as text, icons and tints on the surfaces above)

    static let amber = ThemePair(light: 0x8A6210, dark: ThemeRGB(red: 0.890, green: 0.702, blue: 0.255))
    static let amberDeep = ThemePair(light: 0x6A4A0C, dark: ThemeRGB(red: 0.659, green: 0.498, blue: 0.157))
    static let crimson = ThemePair(light: 0xA93B2E, dark: ThemeRGB(red: 0.769, green: 0.357, blue: 0.306))
    static let crimsonDeep = ThemePair(light: 0x7E2A20, dark: ThemeRGB(red: 0.561, green: 0.243, blue: 0.200))
    static let emerald = ThemePair(light: 0x1F7452, dark: ThemeRGB(red: 0.239, green: 0.620, blue: 0.463))
    static let emeraldDeep = ThemePair(light: 0x14503A, dark: ThemeRGB(red: 0.141, green: 0.333, blue: 0.255))
    /// Verdigris jade. Historic name (`xpViolet`) kept for compatibility.
    static let jade = ThemePair(light: 0x0E7A6C, dark: ThemeRGB(red: 0.310, green: 0.769, blue: 0.608))
    static let sapphire = ThemePair(light: 0x2D6A8E, dark: ThemeRGB(red: 0.427, green: 0.608, blue: 0.710))

    // Bestiary family hues that the older palette did not have.
    static let indigo = ThemePair(light: 0x4A55A8, dark: ThemeRGB(hex: 0x8C97D6))
    static let coral = ThemePair(light: 0xA8452C, dark: ThemeRGB(hex: 0xE0785C))
    static let rose = ThemePair(light: 0xA8353F, dark: ThemeRGB(hex: 0xDE7074))

    // MARK: Role colors (UI_ASSESSMENT 7.3)

    // Four colors with one meaning each. They are the amber, crimson, emerald and sapphire families retuned so every
    // one clears 4.5:1 as text on the canvas, the surface and the raised surface in all four looks, and on its own 16%
    // tint (ThemePaletteTests). The Dark values are the ones the glass strip prints (`Glass.brass`, `Glass.patina`).

    /// Reward, focus, selected outline.
    static let brass = ThemePair(light: 0x7A5508, dark: ThemeRGB(hex: 0xE6B84A))
    /// Destruction and loss.
    static let ember = ThemePair(light: 0xA2392A, dark: ThemeRGB(hex: 0xF28F7A))
    /// Keep, success, measured results.
    static let patina = ThemePair(light: 0x10634E, dark: ThemeRGB(hex: 0x5ED0A8))
    /// Information and pending (gems too, once D4 lands).
    static let ice = ThemePair(light: 0x275F83, dark: ThemeRGB(hex: 0x86BEE0))

    /// The four role colors, for tests and documentation.
    static let roleColors: [(name: String, pair: ThemePair)] = [
        ("brass", brass), ("ember", ember), ("patina", patina), ("ice", ice)
    ]

    /// Wordmark and display titles: deep bronze on cream, bright gold on dark.
    static let goldTitle = ThemePair(light: 0x6B4E1C, dark: amber.dark)

    // MARK: Brand gold plate (identical in both appearances)

    nonisolated enum Gold {
        /// Ink printed on the gold plate.
        static let ink = ThemeRGB(hex: 0x2D1702)
        /// Outer rim of the plate.
        static let rim = ThemeRGB(hex: 0x8E7440)
        /// Bevel highlight line just inside the rim.
        static let bevel = ThemeRGB(hex: 0xFFF3C9)
        /// Top-to-bottom plate gradient stops.
        static let plateStops: [(color: ThemeRGB, location: Double)] = [
            (ThemeRGB(hex: 0xF2DF8F), 0.00),
            (ThemeRGB(hex: 0xE8CF78), 0.30),
            (ThemeRGB(hex: 0xDCBB6A), 0.60),
            (ThemeRGB(hex: 0xD0A85A), 0.85),
            (ThemeRGB(hex: 0xB98F52), 1.00)
        ]
    }

    // MARK: Glass over photographs (identical in both appearances)

    /// The strip that carries text over a photograph or a video frame. A photo can be anything from
    /// black to white, so the strip follows neither the palette nor the appearance: it is one dark
    /// glass, and the colors of the text on it are fixed to it (the Dark role values, which hold on
    /// any photo). Light-mode accents drawn on it measured 2.2:1.
    nonisolated enum Glass {
        /// The tint laid over a blur of the photo.
        static let fill = ThemeRGB(hex: 0x080C0A)
        /// How much of the photo the tint hides: enough that a white photo still leaves a dark ground.
        static let fillOpacity = 0.82
        /// The lightest the strip can get, over a pure white photo. It is the worst ground its text faces.
        static var lightestGround: ThemeRGB { fill.over(ThemeRGB(hex: 0xFFFFFF), alpha: fillOpacity) }

        /// Flavor text and the reason a monster appeared.
        static let text = ThemeRGB(hex: 0xF6F4EC)
        /// Size, age and small captions.
        static let textSecondary = ThemeRGB(hex: 0xD2D6CC)
        /// Rewards.
        static let brass = ThemeRGB(hex: 0xE6B84A)
        /// Measured results and gems.
        static let patina = ThemeRGB(hex: 0x5ED0A8)

        /// Every color a person reads on the strip, for tests.
        static let texts: [(name: String, color: ThemeRGB)] = [
            ("text", text), ("textSecondary", textSecondary), ("brass", brass), ("patina", patina)
        ]
    }

    // MARK: Reference lists (used by tests and documentation)

    /// Accents that appear as text or icons on canvas/surface in the app, and the four role colors.
    static let textAccents: [(name: String, pair: ThemePair)] = {
        let families: [(name: String, pair: ThemePair)] = [
            ("amber", amber), ("crimson", crimson), ("emerald", emerald), ("jade", jade),
            ("sapphire", sapphire), ("indigo", indigo), ("coral", coral), ("rose", rose)
        ]
        return families + roleColors
    }()
}
