//
//  DungeonSurface.swift
//  PurgeQuest
//
//  The app's one panel surface and its one progress bar. Depth comes from a faint sheen along the
//  top edge and a low shadow, never from color, so both palettes and both appearances keep their
//  own character.
//

import SwiftUI

/// Corner radii. Three sizes only: a chip, a card, and the one hero panel a screen may have.
enum DungeonRadius {
    static let chip: CGFloat = 8
    static let card: CGFloat = 12
    static let hero: CGFloat = 16
}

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

/// A capsule progress bar: a recessed track and a filled run that springs when the value changes.
struct DungeonProgressBar: View {
    /// 0...1; values outside are clamped.
    let value: Double
    var tint: Color = .questAmber
    var height: CGFloat = 8

    private var clamped: Double { min(max(value, 0), 1) }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.dungeonVoid)
                    .overlay(Capsule().strokeBorder(Color.dungeonAsh, lineWidth: 1))
                Capsule()
                    .fill(LinearGradient(colors: [tint, tint.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                    // Any progress at all shows at least a dot, so "started" never reads as "empty".
                    .frame(width: clamped > 0 ? max(height, geometry.size.width * clamped) : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: clamped)
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int((clamped * 100).rounded())) percent")
    }
}
