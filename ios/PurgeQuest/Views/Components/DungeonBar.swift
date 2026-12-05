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
