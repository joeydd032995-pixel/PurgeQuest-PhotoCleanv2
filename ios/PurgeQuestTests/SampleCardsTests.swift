import Testing
import Foundation
@testable import PurgeQuest

/// Sub-plan 1.5c: what a player the app cannot help yet is shown. The cards, the pictures behind them and the one
/// promise about them (a sample is never recorded) are checked here, in the harness.
@Suite struct SampleCardsTests {

    /// Repository root: `PQ_REPO_ROOT` when set (the Linux harness links the test file elsewhere), else derived from this file.
    private static let repoRoot: URL = {
        if let root = ProcessInfo.processInfo.environment["PQ_REPO_ROOT"] { return URL(fileURLWithPath: root) }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }()
    private static let catalog = repoRoot.appendingPathComponent("ios/PurgeQuest/Assets.xcassets/SampleCards")

    @Test func thereAreThreeCardsAndTheLastOneIsAKeeper() {
        #expect(SampleCards.all.count == 3)
        #expect(SampleCards.all.map(\.verdict) == [.delete, .delete, .keep], "two to delete, then one to keep, so keeping is shown to be a choice")
    }

    @Test func everyCardHasItsOwnIdThatNoPhotoLibraryIdentifierCanHave() {
        let ids = SampleCards.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        for id in ids { #expect(SampleCards.isSample(id: id), "\(id)") }
        // A PhotoKit local identifier looks like this; so does nothing a sample is called.
        #expect(!SampleCards.isSample(id: "6D1C0B5E-2F4A-4E43-9C26-5B3E0B3E7A11/L0/001"))
        #expect(!SampleCards.isSample(id: ""))
        #expect(!SampleCards.isSample(id: "sample"))
    }

    @Test func theCaptionsSayWhichWayToSwipe() {
        for card in SampleCards.all {
            let way = card.verdict == .delete ? "left to delete" : "right to keep"
            #expect(card.caption.contains(way), "\(card.id): \(card.caption)")
            #expect(!card.caption.lowercased().contains("spare"), "the repo guard bans visible 'spare'")
        }
    }

    /// The pictures ship: each card names an imageset that has a Contents.json naming a PNG of the size the card says.
    @Test func everyCardsPictureIsInTheCatalogAtTheSizeItSays() throws {
        for card in SampleCards.all {
            let folder = Self.catalog.appendingPathComponent("\(card.assetName).imageset")
            let contents = try JSONSerialization.jsonObject(with: Data(contentsOf: folder.appendingPathComponent("Contents.json")))
            let images = try #require((contents as? [String: Any])?["images"] as? [[String: Any]], "\(card.assetName)")
            let file = try #require(images.first?["filename"] as? String, "\(card.assetName) names no file")
            let png = try Data(contentsOf: folder.appendingPathComponent(file))
            // PNG: 8 signature bytes, then the IHDR chunk, whose width and height are big-endian at offsets 16 and 20.
            #expect(png.count > 24 && Array(png.prefix(4)) == [0x89, 0x50, 0x4E, 0x47], "\(card.assetName) is not a PNG")
            func word(_ at: Int) -> Int { png[at..<(at + 4)].reduce(0) { $0 << 8 | Int($1) } }
            #expect(word(16) == card.width, "\(card.assetName) width")
            #expect(word(20) == card.height, "\(card.assetName) height")
        }
    }

    /// A sample earns nothing and is never recorded. The view that shows them is built without the means to: it has
    /// no database context, no hero, no dive and no photo-library code. This keeps it that way, so wiring any of
    /// them in later fails here and not in a player's library.
    @Test func theSampleRoomHasNoWayToRecordPayOrDeleteAnything() throws {
        let source = try String(contentsOf: Self.repoRoot.appendingPathComponent("ios/PurgeQuest/Views/Onboarding/SampleRoomView.swift"), encoding: .utf8)
        // Comments may name what the view does not do.
        let code = source.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        let forbidden = ["SwiftData", "ModelContext", "modelContext", "SparedMediaRecord", "DeletedMediaRecord", "deleteAssets",
                         "PhotoLibraryService", "Photos", "CombatViewModel", "Hero", "gems", "totalXP", "FetchDescriptor"]
        for word in forbidden {
            #expect(!code.contains(word), "SampleRoomView must not use \(word)")
        }
    }
}
