import Testing
import Foundation
@testable import PurgeQuest

/// The bridge between the "Level up your look" sheet and the saved hero. The rules themselves are in
/// `LevelUpChoiceTests` (Linux harness); this checks only that what the sheet shows and saves is the hero's own.
@MainActor
struct LevelUpChoiceHeroTests {

    /// A hero whose race is written into the saved look, as a hero that has been through the Forge or onboarding is.
    private func makeHero(name: String = "Brin", heroClass: HeroClass = .mageIce, race: HeroRace = .elven) -> Hero {
        let hero = Hero(name: name, heroClass: heroClass)
        hero.appearance = .default(for: race)
        return hero
    }

    @Test func theSheetOpensOnWhatTheHeroIsNow() {
        let hero = makeHero()
        var look = hero.appearance
        look.eyeColor = .crimson
        hero.appearance = look

        let choice = LevelUpChoice(hero: hero)
        #expect(choice.name == "Brin")
        #expect(choice.heroClass == .mageIce)
        #expect(choice.race == .elven)
        #expect(choice.look == hero.appearance)
        #expect(choice.isCustomised)
    }

    @Test func doneWritesTheNameTheClassAndTheLookOntoTheHero() {
        let hero = makeHero(name: "Hero", heroClass: .paladinHoly, race: .valkyrie)
        var choice = LevelUpChoice(hero: hero)
        choice.name = "  Mira "
        choice.heroClass = .hunter
        choice.choose(race: .elven)
        choice.apply(to: hero)

        #expect(hero.name == "Mira")
        #expect(hero.heroClass == .hunter)
        #expect(hero.race == .elven)
        #expect(hero.appearance == choice.look)
        #expect(hero.appearance.race == .elven, "the saved look carries the race")
    }

    @Test func doneWithNothingChangedLeavesTheHeroAsItWas() {
        let hero = makeHero()
        var look = hero.appearance
        look.eyeColor = .crimson
        look.paintVariant = 2
        hero.appearance = look
        let before = (hero.name, hero.heroClass, hero.appearance)

        LevelUpChoice(hero: hero).apply(to: hero)

        #expect(hero.name == before.0)
        #expect(hero.heroClass == before.1)
        #expect(hero.appearance == before.2, "opening the sheet and pressing Done never costs the player their look")
    }

    @Test func anEmptiedNameKeepsTheDefaultNotABlankHero() {
        let hero = makeHero(name: "Brin")
        var choice = LevelUpChoice(hero: hero)
        choice.name = "   "
        choice.apply(to: hero)
        #expect(hero.name == "Hero")
    }
}
