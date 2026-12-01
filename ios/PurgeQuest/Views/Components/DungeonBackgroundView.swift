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
//  `environment` dresses the canvas for what the dive is clearing (design spec, section 5.3): Blur a pale haze and a softer
//  vignette, Clutter a ragged edge, Large Video a heavier vignette, Archive a stronger torch. None of it moves.
//
//  History: the torch used to be drawn in the gold plate's dark-brown ink, which shifted the Dark top edge by about two
//  levels and darkened the Light one: no light at all. Light also had a far-corner shade for a few days; it took the
//  dimmest text to 4.2:1 at the corner, under the 4.5:1 floor, so it is gone (design spec, section 5.2).
//

import SwiftUI

struct DungeonBackgroundView: View, Animatable {
    /// The dive's descent: 0 in the first room, 1 in the last. Every other screen leaves it at 0.
    var intensity: Double = 0.0

    /// What the dive is clearing, as the canvas dresses it. Every other screen leaves it plain.
    var environment: DiveEnvironment = .plain

    var animatableData: Double {
        get { intensity }
        set { intensity = newValue }
    }

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // Every value is typed on its own line: one expression mixing Double, CGFloat and literals is more than the
        // compiler will type-check in reasonable time.
        let isDark: Bool = colorScheme == .dark
        let look: CanvasLook = LightSource.look(descent: intensity, isDark: isDark, environment: environment)
        let torch = Color(LightSource.torchColor(isDark: isDark))
        let torchAlpha: Double = look.torchAlpha
        let torchCenter = UnitPoint(x: CGFloat(LightSource.torchX), y: 0)
        let torchReach = CGFloat(LightSource.torchReach)
        let haze: Color = Color.white.opacity(look.hazeAlpha)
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
    }
}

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
