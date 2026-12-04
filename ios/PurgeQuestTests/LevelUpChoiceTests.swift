import Testing
import Foundation
@testable import PurgeQuest

/// The rules behind "Level up your look" (sub-plan 1.5a). Pure: no store, no UI.
@MainActor
@Suite struct LevelUpChoiceTests {

    private func fresh(_ race: HeroRace = .valkyrie) -> LevelUpChoice {
        LevelUpChoice(name: "Hero", heroClass: race.recommendedClass, race: race, look: .default(for: race))
    }

    @Test func aClassThePlayerNeverChoseFollowsTheRace() {
        var choice = fresh(.valkyrie)
        choice.choose(race: .elven)
        #expect(choice.race == .elven)
        #expect(choice.heroClass == HeroRace.elven.recommendedClass)
        choice.choose(race: .golem)
        #expect(choice.heroClass == HeroRace.golem.recommendedClass, "it keeps following until the player picks one")
    }

    @Test func aClassThePlayerChoseStaysWhenTheRaceChanges() {
        var choice = fresh(.valkyrie)
        choice.heroClass = .mageIce   // not the Valkyrie's recommendation, so a deliberate pick
        choice.choose(race: .elven)
        #expect(choice.heroClass == .mageIce)
        #expect(choice.race == .elven)
    }

    @Test func anUntouchedLookTakesTheNewRacesDesignedLook() {
        var choice = fresh(.valkyrie)
        #expect(!choice.isCustomised)
        choice.choose(race: .golem)
        #expect(choice.look == .default(for: .golem))
        #expect(!choice.isCustomised, "the new look is the new race's own design, not a customisation")
    }

    @Test func aCustomisedLookKeepsItsColoursAndOnlyChangesAnatomy() {
        var choice = fresh(.valkyrie)
        choice.look.eyeColor = .crimson
        choice.look.paintVariant = 3
        #expect(choice.isCustomised)
        choice.choose(race: .golem)
        #expect(choice.look.race == .golem)
        #expect(choice.look.eyeColor == .crimson, "Done never throws away what the player made")
        #expect(choice.look.paintVariant == 3)
        #expect(choice.isCustomised)
    }

    @Test func pickingTheRaceAlreadyChosenChangesNothing() {
        var choice = fresh(.seer)
        choice.look.eyeColor = .crimson
        let before = choice
        choice.choose(race: .seer)
        #expect(choice == before)
    }

    @Test func theNameIsTrimmedAndAnEmptyNameKeepsHero() {
        var choice = fresh()
        choice.name = "  Mira  "
        #expect(choice.resolvedName == "Mira")
        choice.name = "   "
        #expect(choice.resolvedName == "Hero")
        choice.name = ""
        #expect(choice.resolvedName == LevelUpChoice.defaultName)
    }

    @Test func everyRaceCanBeReachedFromEveryOtherWithoutLosingTheClassRule() {
        for from in HeroRace.allCases {
            for to in HeroRace.allCases where to != from {
                var choice = fresh(from)
                choice.choose(race: to)
                #expect(choice.race == to)
                #expect(choice.look.race == to, "\(from) → \(to): the look must carry the race")
                #expect(choice.heroClass == to.recommendedClass, "\(from) → \(to): an untouched class follows")
            }
        }
    }
}
