import Testing
import Foundation
@testable import PurgeQuest

/// Sub-plan 1.5b: a first-time player passes two screens and is dealt the first card. These pin the flow and the
/// count that the plan promises ("install to the first card in three taps"), so adding a screen or a plate back
/// breaks a test and not only the sentence.
@Suite struct OnboardingTapCountTests {

    private let everyAccess: [PhotoAccess] = [.notAsked, .full, .limited, .denied, .restricted]

    @Test func firstRunIsThePromiseAndThePermissionAndNothingElse() {
        #expect(FirstRunFlow.steps == [.promise, .permission])
    }

    @Test func thePromiseAlwaysHasOnePlateThatGoesOn() {
        for access in everyAccess {
            #expect(FirstRunFlow.plate(on: .promise, access: access) == .next, "\(access)")
        }
    }

    @Test func thePermissionScreenEntersTheDungeonOnlyOnceTheLibraryCanBeReviewed() {
        #expect(FirstRunFlow.plate(on: .permission, access: .full) == .enterTheDungeon)
        #expect(FirstRunFlow.plate(on: .permission, access: .limited) == .enterTheDungeon)
    }

    /// Without access the screen's own control (allow, open Settings) is the one plate, so the page never shows two,
    /// and a plate that would open an empty dive is never offered.
    @Test func withoutAccessThePermissionScreenOffersNoSecondPlate() {
        for access in [PhotoAccess.notAsked, .denied, .restricted] {
            #expect(FirstRunFlow.plate(on: .permission, access: access) == .noPlate, "\(access)")
            #expect(FirstRunFlow.plate(on: .permission, access: access).title == nil, "\(access)")
        }
    }

    @Test func aNewInstallReachesTheFirstRoomInThreeAppTaps() {
        // The system's own "Allow Full Access" sits between the second and the third.
        #expect(FirstRunFlow.appTapsToFirstRoom(startingWith: .notAsked)
                == ["Continue", "Allow photo access", "Enter the Dungeon"])
    }

    @Test func aPlayerWhoAlreadyAllowedAccessNeedsTwo() {
        #expect(FirstRunFlow.appTapsToFirstRoom(startingWith: .full) == ["Continue", "Enter the Dungeon"])
        #expect(FirstRunFlow.appTapsToFirstRoom(startingWith: .limited) == ["Continue", "Enter the Dungeon"])
    }

    @Test func aDeniedPlayerIsNotSentIntoAnEmptyRoom() {
        for access in [PhotoAccess.denied, .restricted] {
            let taps = FirstRunFlow.appTapsToFirstRoom(startingWith: access)
            #expect(taps == ["Continue"], "\(access): Settings is the way on, and the plate comes back when access does")
        }
    }

    /// The UI tests find the plate by these words, and so do people using VoiceOver.
    @Test func thePlateTitlesAreTheWordsTheTestsLookFor() {
        #expect(FirstRunFlow.Plate.next.title == "Continue")
        #expect(FirstRunFlow.Plate.enterTheDungeon.title == "Enter the Dungeon")
        #expect(FirstRunFlow.Plate.noPlate.title == nil)
    }
}
