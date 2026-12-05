//
//  SampleCards.swift
//  PurgeQuest
//
//  The three cards a player is shown when the app cannot open their photo library (sub-plan 1.5c): a blurred
//  picture to delete, a screenshot to delete, and a sharp one to keep. They are pictures drawn for the app by
//  tools/ci/make_sample_cards.py and bundled in Assets.xcassets/SampleCards, never anything from the player's
//  library. This file is only the facts about them, so the Linux harness can check that they and their files agree.
//
//  A sample is never recorded: no kept-photo record, no deletion, no XP or gems, no quest progress. The view that
//  shows them (SampleRoomView) is built so it cannot do any of those, and a test keeps it that way.
//

import Foundation

nonisolated enum SampleCards {

    /// What a sample is meant to teach: the swipe a picture like it deserves.
    enum Verdict: Equatable, Sendable {
        case delete
        case keep
    }

    struct Card: Equatable, Sendable {
        /// Starts with `idPrefix`, so nothing can mistake it for a photo-library identifier.
        let id: String
        /// The image in Assets.xcassets/SampleCards.
        let assetName: String
        let monster: MonsterType
        /// The picture's size in pixels, as the script draws it.
        let width: Int
        let height: Int
        let verdict: Verdict
        /// How old the picture claims to be and how big, for the card's own line of facts.
        let yearsOld: Int
        let bytes: Int64
        /// One sentence under the card, in the words of the dive: what it is and which way to swipe.
        let caption: String
    }

    static let idPrefix = "sample."

    static let all: [Card] = [
        Card(id: "sample.1", assetName: "SampleCard-1", monster: .blurBeast, width: 900, height: 675,
             verdict: .delete, yearsOld: 1, bytes: 4_200_000,
             caption: "A blurry one. Swipe left to delete it."),
        Card(id: "sample.2", assetName: "SampleCard-2", monster: .screenshotSpecter, width: 600, height: 1200,
             verdict: .delete, yearsOld: 2, bytes: 1_100_000,
             caption: "A screenshot you have already read. Swipe left to delete it."),
        Card(id: "sample.3", assetName: "SampleCard-3", monster: .ancientArchive, width: 900, height: 675,
             verdict: .keep, yearsOld: 4, bytes: 3_600_000,
             caption: "An old photo that is still sharp. Swipe right to keep it.")
    ]

    /// Whether `id` is a sample's. A real photo-library identifier never is.
    static func isSample(id: String) -> Bool { id.hasPrefix(idPrefix) }
}
