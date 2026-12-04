import Testing
import Foundation
@testable import PurgeQuest

@Suite struct LookOfferTests {

    @Test func theOfferShowsUntilItIsDone() {
        #expect(LookOffer.shows(done: false))
        #expect(!LookOffer.shows(done: true), "opened or dismissed once, it does not come back")
    }

    @Test func theCopyIsPlainAndNamesWhatItDoes() {
        #expect(LookOffer.title == "Level up your look")
        #expect(LookOffer.action == "Level up")
        #expect(LookOffer.dismiss == "Not now")
        #expect(LookOffer.message.contains("Hero tab"), "it says where to find it again")
    }

    @Test func noWordOfTheCopyIsRetired() {
        for text in [LookOffer.title, LookOffer.message, LookOffer.action, LookOffer.dismiss] {
            #expect(!text.lowercased().contains("spare"), "the repo guard bans visible 'spare'")
        }
    }

    @Test func theFlagIsSavedAndClearedLikeTheRestOfTheProgress() throws {
        let suite = "LookOfferTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!LookOfferStore.isDone(in: defaults), "a first launch has done nothing")
        LookOfferStore.markDone(in: defaults)
        #expect(LookOfferStore.isDone(in: defaults))
        LookOfferStore.clear(in: defaults)
        #expect(!LookOfferStore.isDone(in: defaults), "Reset all data starts the offer over")
    }
}
