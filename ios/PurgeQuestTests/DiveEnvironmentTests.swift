//
//  DiveEnvironmentTests.swift
//  PurgeQuest
//
//  Which environment a dive's canvas is dressed in: the player's focus first, then the dungeon theme. The focus-to-environment
//  map is pure and lives in CardFXTests; these cover the theme, which imports SwiftUI and so cannot run in the Linux harness.
//

import Testing
import Foundation
@testable import PurgeQuest

@MainActor
struct DiveEnvironmentTests {

    @Test func withNoFocusThreeThemesNameAnEnvironmentAndTheRestKeepDepthOnly() {
        #expect(DiveEnvironment.resolve(focus: nil, theme: .clutterCatacombs) == .clutter)
        #expect(DiveEnvironment.resolve(focus: nil, theme: .vaultOfExcess) == .largeVideo)
        #expect(DiveEnvironment.resolve(focus: nil, theme: .archiveDepths) == .archive)
        for theme in [DungeonTheme.wildGallery, .dragonsHoard, .phantomTheater, .glitchAbyss] {
            #expect(DiveEnvironment.resolve(focus: nil, theme: theme) == .plain, "\(theme)")
        }
    }

    @Test func aFocusBeatsTheTheme() {
        #expect(DiveEnvironment.resolve(focus: .blur, theme: .archiveDepths) == .blur)
        #expect(DiveEnvironment.resolve(focus: .old, theme: .clutterCatacombs) == .archive)
        #expect(DiveEnvironment.resolve(focus: .largeVideo, theme: .wildGallery) == .largeVideo)
    }

    @Test func aFocusAloneDecidesWhateverTheTheme() {
        for theme in DungeonTheme.allCases {
            for bucket in RoomBucket.allCases {
                let resolved = DiveEnvironment.resolve(focus: bucket, theme: theme)
                #expect(resolved == DiveEnvironment(focus: bucket), "\(bucket) in \(theme)")
            }
        }
    }
}
