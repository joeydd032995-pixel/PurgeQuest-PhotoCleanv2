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
//  the canvas eases to its new look once (rule 8: a value changed). A caller under Reduce Motion passes no animation.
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
