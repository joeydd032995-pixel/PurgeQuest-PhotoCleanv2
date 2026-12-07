//
//  GlassBackground.swift
//  PurgeQuest
//
//  The one glass that carries text over a photograph or a video frame: the system's dark ultra-thin blur
//  under the fixed dark tint (`ThemePalette.Glass`, 82% of #080C0A). It follows neither the palette nor the
//  appearance, because a photo can be anything from black to white.
//
//  The blur is for looks and the tint is for legibility. The blur has no radius to set (UIVisualEffectView
//  and SwiftUI Material expose none), so what is pinned is the tint: over a pure white photo it still leaves
//  a dark ground (`ThemePalette.Glass.lightestGround`), and every on-glass text color clears 4.5:1 on it
//  (ThemePaletteTests). Draw glass with this view and nothing else: `repo_guard` (check 21) fails text in an
//  on-glass color in a file that does not use it, and a `BlurEffectView` anywhere but here.
//

import SwiftUI

struct GlassBackground<S: Shape>: View {
    private let shape: S

    init(in shape: S) {
        self.shape = shape
    }

    var body: some View {
        ZStack {
            BlurEffectView(style: .systemUltraThinMaterialDark)
            Color.glassFill
        }
        .clipShape(shape)
        // A background is never what a finger lands on. This matters where the glass sits inside a button's
        // label (the Room Summary's badges): a UIKit view there must not take the tap from the button.
        .allowsHitTesting(false)
    }
}
