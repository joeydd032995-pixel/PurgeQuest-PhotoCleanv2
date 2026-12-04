//
//  LevelUpChoice+Hero.swift
//  PurgeQuest
//
//  The bridge between the sheet's `LevelUpChoice` and the saved `Hero`. Kept apart from the rules so those stay
//  Foundation-only. Saving to the store and setting `LookOfferStore` is the sheet's job (`LevelUpLookView`).
//

import Foundation

@MainActor
extension LevelUpChoice {

    /// Starts from what the hero is now, so the sheet always opens on the truth, whatever was changed before.
    init(hero: Hero) {
        let current = hero.race
        self.init(name: hero.name, heroClass: hero.heroClass, race: current, look: hero.appearance)
    }

    /// Writes the choice onto the hero. The look carries the race, so the two never disagree.
    func apply(to hero: Hero) {
        var finalLook = look
        finalLook.race = race
        hero.name = resolvedName
        hero.heroClass = heroClass
        hero.appearance = finalLook
    }
}
