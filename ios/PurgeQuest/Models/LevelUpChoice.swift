//
//  LevelUpChoice.swift
//  PurgeQuest
//
//  What the "Level up your look" sheet edits before Done (sub-plan 1.5a): the hero's name, class, race and
//  look. The rules live here, away from SwiftUI and SwiftData, so the Linux harness checks them; the thin
//  bridge to a `Hero` is `LevelUpChoice+Hero.swift`.
//
//  The race rules are the ones onboarding and the Forge already follow, not new ones:
//  - a class the player never chose follows the race (`HeroRace.recommendedClass`), a class they did choose stays;
//  - an untouched look takes the new race's designed look, a customised one keeps its colours and traits and only
//    changes anatomy (`AncestryChange`), because Done never throws away what the player made.
//

import Foundation

nonisolated struct LevelUpChoice: Equatable {

    /// The name a hero keeps when the field is left empty: the same one a new hero starts with.
    static let defaultName = "Hero"

    var name: String
    var heroClass: HeroClass
    var race: HeroRace
    var look: HeroAppearance

    /// True when changing race would discard something the player customised. The sheet then points to the Forge
    /// instead of offering race and look a second time.
    var isCustomised: Bool {
        AncestryChange.hasCustomization(look, currentRace: race)
    }

    /// The name that is saved: trimmed, and "Hero" when nothing is left.
    var resolvedName: String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? Self.defaultName : trimmed
    }

    /// Picks a race. The class follows only if it was still the old race's recommendation, and the look is
    /// replaced only if it was still the old race's untouched design.
    mutating func choose(race newRace: HeroRace) {
        guard newRace != race else { return }
        let classFollowsRace = heroClass == race.recommendedClass
        look = AncestryChange.apply(isCustomised ? .anatomyOnly : .wholeLook, to: look, newRace: newRace)
        if classFollowsRace { heroClass = newRace.recommendedClass }
        race = newRace
    }
}
