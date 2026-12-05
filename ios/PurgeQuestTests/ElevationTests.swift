//
//  ElevationTests.swift
//  PurgeQuestTests
//
//  The four steps a surface can sit on, and how far apart the steps are in every look. Foundation-only, so these run in
//  the Linux harness. Design: docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md.
//

import Testing
import Foundation
@testable import PurgeQuest

struct ElevationTests {

    // MARK: The table

    @Test func thereAreFourStepsInOrder() {
        #expect(Elevation.allCases == [.canvas, .surface, .raised, .overlay])
    }

    @Test(arguments: Elevation.allCases)
    func darkNeverCastsAShadow(step: Elevation) {
        #expect(step.shadow(isDark: true) == nil, "\(step): Dark lifts with a lighter fill and a lit edge (D14)")
    }

    @Test func lightShadowsGrowWithTheStepAndOnlyFloatingThingsHaveOne() throws {
        #expect(Elevation.canvas.shadow(isDark: false) == nil)
        #expect(Elevation.raised.shadow(isDark: false) == nil, "a well sits in its card; it does not float")
        let surface = try #require(Elevation.surface.shadow(isDark: false))
        let overlay = try #require(Elevation.overlay.shadow(isDark: false))
        #expect(surface == ElevationShadow(alpha: 0.12, radius: 8, depth: 3))
        #expect(overlay == ElevationShadow(alpha: 0.16, radius: 20, depth: 8))
        #expect(overlay.alpha > surface.alpha)
        #expect(overlay.radius > surface.radius)
        #expect(overlay.depth > surface.depth)
    }

    @Test func theLitEdgeIsDarkOnlyAndStrongerOnTheOverlay() {
        for step in Elevation.allCases {
            #expect(step.litEdgeAlpha(isDark: false) == 0, "\(step): Light lifts with a shadow, not an edge")
        }
        #expect(Elevation.canvas.litEdgeAlpha(isDark: true) == 0)
        #expect(Elevation.raised.litEdgeAlpha(isDark: true) == 0)
        #expect(Elevation.surface.litEdgeAlpha(isDark: true) == 0.06)
        #expect(Elevation.overlay.litEdgeAlpha(isDark: true) == 0.10)
    }

    @Test func theSheenKeepsTodaysValuesOnPanelsAndIsAbsentElsewhere() {
        for step in [Elevation.surface, .overlay] {
            #expect(step.sheenAlpha(isDark: true) == 0.045, "\(step)")
            #expect(step.sheenAlpha(isDark: false) == 0.35, "\(step)")
        }
        for step in [Elevation.canvas, .raised] {
            #expect(step.sheenAlpha(isDark: true) == 0, "\(step)")
            #expect(step.sheenAlpha(isDark: false) == 0, "\(step)")
        }
    }

    // MARK: Fills

    @Test(arguments: ColorTheme.allCases)
    func everyStepFillsFromItsNeutral(theme: ColorTheme) {
        let n = ThemePalette.neutrals(for: theme)
        #expect(Elevation.canvas.fill(in: n) == n.canvas)
        #expect(Elevation.surface.fill(in: n) == n.surface)
        #expect(Elevation.raised.fill(in: n) == n.surfaceRaised)
        #expect(Elevation.overlay.fill(in: n) == n.overlay)
    }

    @Test(arguments: ColorTheme.allCases)
    func theOverlayIsTheCardInLightAndTheWellInDark(theme: ColorTheme) {
        let n = ThemePalette.neutrals(for: theme)
        #expect(n.overlay.light == n.surface.light, "\(theme) Light: it floats by its shadow, so it keeps the card's fill")
        #expect(n.overlay.dark == n.surfaceRaised.dark, "\(theme) Dark: it floats by being a step lighter, with a stronger lit edge")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func theOverlayIsAGroundTheExistingTextRulesAlreadyCover(theme: ColorTheme, isDark: Bool) {
        // The overlay adds no new color, so every floor that holds on canvas, surface and raised holds on it. This pins
        // that: if someone gives it a color of its own, the text and accent tests must be extended to it first.
        let n = ThemePalette.neutrals(for: theme)
        let overlay = n.overlay.resolved(isDark: isDark)
        let covered = n.textBackgrounds.contains { $0.pair.resolved(isDark: isDark) == overlay }
        #expect(covered, "\(theme) overlay (dark: \(isDark)) is not one of the grounds the text rules are measured on")
        for text in [n.textPrimary, n.textSecondary, n.textTertiary] {
            #expect(text.resolved(isDark: isDark).contrast(with: overlay) >= 4.5)
        }
    }

    // MARK: How far apart the steps are, measured (D13)

    private func ratio(_ a: ThemePair, _ b: ThemePair, isDark: Bool) -> Double {
        a.resolved(isDark: isDark).contrast(with: b.resolved(isDark: isDark))
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func aCardLiftsOffTheCanvas(theme: ColorTheme, isDark: Bool) {
        // Before: 1.06 / 1.09 in Light, 1.20 / 1.12 in Dark. Verdigris Dark's floor is lower: its ground is already close to
        // black, and lifting its card instead would carry the raised step up with it, which the dim text's 4.5:1 on the wells forbids.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = (isDark && theme == .verdigris) ? 1.15 : 1.19
        let got = ratio(n.surface, n.canvas, isDark: isDark)
        #expect(got >= floor, "\(theme) card on canvas is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func theHairlineDrawsTheCardEdge(theme: ColorTheme, isDark: Bool) {
        // Before: 1.32 to 1.47 in all four looks, which is why card edges read as nothing.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = isDark ? 1.86 : 1.69
        let got = ratio(n.hairline, n.surface, isDark: isDark)
        #expect(got >= floor, "\(theme) hairline on card is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases, [false, true])
    func aWellStillSeparatesFromItsCard(theme: ColorTheme, isDark: Bool) {
        // Unchanged by 7a: raising it further would break the dim text's 4.5:1 on it. The test keeps it from sliding.
        let n = ThemePalette.neutrals(for: theme)
        let floor: Double = isDark ? 1.11 : 1.16
        let got = ratio(n.surfaceRaised, n.surface, isDark: isDark)
        #expect(got >= floor, "\(theme) raised on card is \(got) (dark: \(isDark)), floor \(floor)")
    }

    @Test(arguments: ColorTheme.allCases)
    func theCanvasGradientRunsTheRightWayInEachAppearance(theme: ColorTheme) {
        // The canvas gradient starts at `canvasTop`. Dark: darker than the canvas, so the torch has something to light.
        // Light: between the canvas and the card, so the card still lifts off the top of the screen.
        let n = ThemePalette.neutrals(for: theme)
        #expect(n.canvasTop.dark.relativeLuminance < n.canvas.dark.relativeLuminance, "\(theme) Dark")
        #expect(n.canvasTop.light.relativeLuminance > n.canvas.light.relativeLuminance, "\(theme) Light")
        #expect(n.canvasTop.light.relativeLuminance < n.surface.light.relativeLuminance, "\(theme) Light")
        let got = ratio(n.surface, n.canvasTop, isDark: false)
        #expect(got >= 1.13, "\(theme) Light card on the top of the canvas is \(got)")
    }
}
