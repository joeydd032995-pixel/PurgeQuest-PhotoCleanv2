//
//  Hero+RaceUnlocks.swift
//  PurgeQuest
//
//  The bridge between the pure rule (`RaceUnlocks`) and the saved hero: which races this hero owns, and buying one
//  with gems. Kept apart from the rule so that stays Foundation-only.
//

import Foundation

// `nonisolated`, not `@MainActor`: `Hero.appearance`'s setter calls `rememberRace`, and that setter is not main-actor
// isolated. An explicit `@MainActor` here is a hard error at that call; inferred isolation would only be a warning.
// Views and tests on the main actor can still call all of it.
nonisolated extension Hero {

    /// The races bought with gems. (A race being worn, and the Valkyrie, are owned too: see `ownsRace`.)
    var unlockedRaces: Set<HeroRace> {
        get { RaceUnlocks.decode(unlockedRacesRaw) }
        set { unlockedRacesRaw = RaceUnlocks.encode(newValue) }
    }

    /// Whether this hero may wear `race`.
    func ownsRace(_ race: HeroRace) -> Bool {
        RaceUnlocks.isOwned(race, unlocked: unlockedRaces, wearing: self.race)
    }

    /// Keeps a race the hero has worn. Called when the hero's look changes race, so a player who moves from a race
    /// they had before the lock existed to the Valkyrie can go back without paying.
    func rememberRace(_ race: HeroRace) {
        guard !RaceUnlocks.isFree(race), !unlockedRaces.contains(race) else { return }
        unlockedRaces.insert(race)
    }

    /// Buys `race` with gems. `persist` saves the store; if it throws, the gems and the race are put back and the
    /// outcome is `.saveFailed`, so a failed save never costs the player anything.
    @discardableResult
    func buyRace(_ race: HeroRace, persist: () throws -> Void) -> RaceUnlocks.Outcome {
        let purchase = RaceUnlocks.buy(race, gems: gems, unlocked: unlockedRaces, wearing: self.race)
        guard purchase.outcome == .bought else { return purchase.outcome }
        let gemsBefore = gems
        let ownedBefore = unlockedRaces
        gems = purchase.gems
        unlockedRaces = purchase.unlocked
        do {
            try persist()
            return .bought
        } catch {
            gems = gemsBefore
            unlockedRaces = ownedBefore
            return .saveFailed
        }
    }
}
