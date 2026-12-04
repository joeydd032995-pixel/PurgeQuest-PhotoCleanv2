//
//  OnboardingProvisioningTests.swift
//  PurgeQuest
//
//  The hero and the seeded catalogs must be in the store whenever the main tabs open: at launch, after a
//  first-run onboarding, and after "Reset all PurgeQuest data" followed by onboarding (the Hero tab used to say
//  "No hero found." there, because the hero was only ever created at launch). Onboarding chooses nothing any more
//  (sub-plan 1.5b), so the hero it leaves is the default one.
//

import Testing
import SwiftData
import Foundation
@testable import PurgeQuest

@MainActor
struct OnboardingProvisioningTests {

    // MARK: - Helpers

    /// The app's full schema in memory, so seeding behaves as it does in the real store.
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([
            Hero.self,
            Achievement.self,
            CosmeticItem.self,
            Quest.self,
            DeletedMediaRecord.self,
            CombatSession.self,
            SparedMediaRecord.self,
            MediaFingerprintRecord.self,
            MonsterSightingRecord.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// Runs `body` against a fresh in-memory store and a private UserDefaults suite, so tests
    /// never touch real data or each other (Swift Testing runs them in parallel).
    private func withStore(_ body: (ModelContext, UserDefaults) throws -> Void) throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let suite = "OnboardingProvisioningTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try withExtendedLifetime(container) { try body(context, defaults) }
    }

    private func all<T: PersistentModel>(_ type: T.Type, in context: ModelContext) throws -> [T] {
        try context.fetch(FetchDescriptor<T>())
    }

    private struct Counts: Equatable {
        var heroes = 0
        var achievements = 0
        var cosmetics = 0
        var quests = 0
    }

    private func counts(in context: ModelContext) throws -> Counts {
        Counts(
            heroes: try all(Hero.self, in: context).count,
            achievements: try all(Achievement.self, in: context).count,
            cosmetics: try all(CosmeticItem.self, in: context).count,
            quests: try all(Quest.self, in: context).count
        )
    }

    // MARK: - Tests

    @Test func aFreshStoreGetsAHeroAndEverySeed() throws {
        try withStore { context, _ in
            let hero = GameDataService.provision(in: context)

            let heroes = try all(Hero.self, in: context)
            #expect(heroes.count == 1)
            #expect(heroes.first?.id == hero.id)

            let found = try counts(in: context)
            #expect(found.achievements > 0)
            #expect(found.cosmetics > 0)
            #expect(found.quests > 0)
        }
    }

    /// Onboarding no longer asks for a race, a class, a look or a name, so the hero the first room opens with is
    /// the default one, and the free race is the one it wears.
    @Test func theHeroOnboardingLeavesIsTheDefaultOne() throws {
        try withStore { context, _ in
            let hero = GameDataService.provision(in: context)

            #expect(hero.name == "Hero")
            #expect(hero.race == .valkyrie)
            #expect(hero.heroClass == .paladinHoly)
            #expect(hero.level == 1)
            #expect(hero.gems == 0)
            #expect(hero.ownsRace(.valkyrie))
        }
    }

    /// The reported bug: reset, go through onboarding again, open the Hero tab > "No hero found.". Finishing
    /// onboarding provisions again, and that is what this pins.
    @Test func resettingAndThenFinishingOnboardingStillLeavesAHero() throws {
        try withStore { context, defaults in
            // The app launches on an existing install and the player has earned some gems.
            let original = GameDataService.provision(in: context)
            original.gems = 500
            try context.save()
            // Read before the reset: SwiftData traps on a deleted model's properties.
            let originalID = original.id

            // Settings > "Reset all PurgeQuest data": onboarding starts from an empty store.
            GameDataService.resetAllData(in: context, defaults: defaults)
            let afterReset = try all(Hero.self, in: context)
            #expect(afterReset.isEmpty)

            // Onboarding's last plate.
            let hero = GameDataService.provision(in: context)

            let heroes = try all(Hero.self, in: context)
            #expect(heroes.count == 1)
            #expect(heroes.first?.id == hero.id)
            // A new character with none of the old progress.
            #expect(hero.id != originalID)
            #expect(hero.gems == 0)
            #expect(hero.race == .valkyrie)

            // The seeds come back too, so Armory, Trophies and the daily quests are not empty.
            let found = try counts(in: context)
            #expect(found.achievements > 0)
            #expect(found.cosmetics > 0)
            #expect(found.quests > 0)
        }
    }

    @Test func provisioningTwiceDoesNotDuplicateOrResetAnything() throws {
        try withStore { context, _ in
            let first = GameDataService.provision(in: context)
            first.gems = 250
            try context.save()
            let before = try counts(in: context)

            let second = GameDataService.provision(in: context)

            let after = try counts(in: context)
            #expect(second.id == first.id)
            #expect(second.gems == 250)
            #expect(after == before)
        }
    }

    /// The Forge and the "Level up your look" sheet can change race. Provisioning, which runs at every launch, must
    /// never put it back.
    @Test func aRaceChangedAfterOnboardingSurvivesTheNextLaunch() throws {
        try withStore { context, _ in
            let hero = GameDataService.provision(in: context)
            hero.race = .golem
            try context.save()

            let relaunched = GameDataService.provision(in: context)

            #expect(relaunched.id == hero.id)
            #expect(relaunched.race == .golem)
        }
    }

    /// After a reset the first room is a first room again: the arrows come back with the rest of the progress.
    @Test func resetForgetsOnboardingAndTheFirstCardArrows() throws {
        try withStore { context, defaults in
            GameDataService.provision(in: context)
            defaults.set(true, forKey: "pq.hasOnboarded")
            CoachMarkStore.markSeen(in: defaults)

            GameDataService.resetAllData(in: context, defaults: defaults)

            let heroes = try all(Hero.self, in: context)
            #expect(heroes.isEmpty)
            #expect(defaults.object(forKey: "pq.hasOnboarded") == nil, "onboarding should run again")
            #expect(!CoachMarkStore.hasSeen(in: defaults), "the first card should carry its arrows again")
        }
    }
}
