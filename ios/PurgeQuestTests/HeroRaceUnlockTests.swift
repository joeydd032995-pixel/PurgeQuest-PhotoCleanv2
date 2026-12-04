import Testing
import Foundation
@testable import PurgeQuest

/// Owner decision B on a saved hero: races are bought with gems, kept once worn, and never lost to a failed save.
/// The rules themselves are `RaceUnlocksTests` (Linux harness); this checks the hero keeps them.
@MainActor
struct HeroRaceUnlockTests {

    private struct DiskFull: Error {}

    private func makeHero(race: HeroRace = .valkyrie, gems: Int = 0) -> Hero {
        let hero = Hero()
        hero.appearance = .default(for: race)
        hero.gems = gems
        return hero
    }

    @Test func aNewHeroOwnsOnlyTheValkyrie() {
        let hero = makeHero()
        #expect(hero.ownsRace(.valkyrie))
        for race in HeroRace.allCases where race != .valkyrie {
            #expect(!hero.ownsRace(race), "\(race) must be bought")
        }
    }

    @Test func aHeroAlreadyWearingARaceKeepsItWithoutPaying() {
        let hero = makeHero(race: .lostSouls)
        #expect(hero.ownsRace(.lostSouls), "a player who chose it before the lock keeps it")
        #expect(!hero.ownsRace(.golem))
    }

    @Test func leavingARaceNeverMeansBuyingItBack() {
        let hero = makeHero(race: .elven)
        hero.appearance = .default(for: .valkyrie)
        #expect(hero.race == .valkyrie)
        #expect(hero.ownsRace(.elven), "worn once, owned for good")
        #expect(hero.unlockedRaces == [.elven])
    }

    @Test func changingTheLookWithoutChangingTheRaceRemembersNothing() {
        let hero = makeHero(race: .valkyrie)
        var look = hero.appearance
        look.eyeColor = .crimson
        hero.appearance = look
        #expect(hero.unlockedRaces.isEmpty)
        #expect(hero.unlockedRacesRaw == "")
    }

    @Test func buyingTakesTheGemsSavesAndKeepsTheRace() {
        let hero = makeHero(gems: RaceUnlocks.gemPrice + 25)
        var saves = 0
        let outcome = hero.buyRace(.golem) { saves += 1 }
        #expect(outcome == .bought)
        #expect(saves == 1)
        #expect(hero.gems == 25)
        #expect(hero.ownsRace(.golem))
        #expect(hero.race == .valkyrie, "buying a race does not change the hero's look")
    }

    @Test func tooFewGemsBuysNothingAndSavesNothing() {
        let hero = makeHero(gems: RaceUnlocks.gemPrice - 1)
        var saves = 0
        let outcome = hero.buyRace(.golem) { saves += 1 }
        #expect(outcome == .needsGems(missing: 1))
        #expect(saves == 0)
        #expect(hero.gems == RaceUnlocks.gemPrice - 1)
        #expect(!hero.ownsRace(.golem))
    }

    @Test func aFailedSavePutsTheGemsAndTheRaceBack() {
        let hero = makeHero(gems: RaceUnlocks.gemPrice * 2)
        let outcome = hero.buyRace(.seer) { throw DiskFull() }
        #expect(outcome == .saveFailed)
        #expect(hero.gems == RaceUnlocks.gemPrice * 2, "a failed save never costs the player")
        #expect(!hero.ownsRace(.seer))
        #expect(hero.unlockedRacesRaw == "")
    }

    @Test func aBoughtRaceSurvivesTheSavedForm() {
        let hero = makeHero(gems: RaceUnlocks.gemPrice * 2)
        hero.buyRace(.elven) {}
        hero.buyRace(.vampyri) {}
        let raw = hero.unlockedRacesRaw
        let reloaded = makeHero()
        reloaded.unlockedRacesRaw = raw
        #expect(reloaded.unlockedRaces == [.elven, .vampyri])
        #expect(reloaded.ownsRace(.elven) && reloaded.ownsRace(.vampyri))
    }
}
