//
//  RaceUnlocks.swift
//  PurgeQuest
//
//  Which races a hero may wear (owner decision B, 4 December 2026). The Valkyrie is free; each of the other seven
//  is bought once with gems and is then the player's for good, and a race the hero already wears is theirs without
//  paying, so nobody loses the look they have today. The price goes through `ShopPricing` like every other price in
//  the game, so a change to the economy is one number here. Foundation only, so the Linux harness checks it.
//

import Foundation

nonisolated enum RaceUnlocks {

    /// The race every hero starts with and may always wear.
    static let freeRace: HeroRace = .valkyrie

    /// The catalog base price of a race; the price a player pays is `ShopPricing.price(base:)` of it (1,500 gems).
    /// The same for all seven: a race is a whole body of art, so it is priced as the top of the Armory is, not as a dye.
    static let baseGemPrice = 600

    static var gemPrice: Int { ShopPricing.price(base: baseGemPrice) }

    static func isFree(_ race: HeroRace) -> Bool { race == freeRace }

    /// Whether a race may be worn: the free one, the one being worn now (so no existing hero loses their look), or one
    /// bought before.
    static func isOwned(_ race: HeroRace, unlocked: Set<HeroRace>, wearing current: HeroRace) -> Bool {
        isFree(race) || race == current || unlocked.contains(race)
    }

    enum Outcome: Equatable {
        case alreadyOwned
        case bought
        case needsGems(missing: Int)
        /// The purchase was undone because it could not be saved: no gems were spent.
        case saveFailed
    }

    struct Purchase: Equatable {
        var outcome: Outcome
        var gems: Int
        var unlocked: Set<HeroRace>
    }

    /// What buying `race` does to a hero with `gems`. Nothing changes unless the outcome is `.bought`.
    static func buy(_ race: HeroRace, gems: Int, unlocked: Set<HeroRace>, wearing current: HeroRace) -> Purchase {
        if isOwned(race, unlocked: unlocked, wearing: current) {
            return Purchase(outcome: .alreadyOwned, gems: gems, unlocked: unlocked)
        }
        let price = gemPrice
        guard gems >= price else {
            return Purchase(outcome: .needsGems(missing: price - gems), gems: gems, unlocked: unlocked)
        }
        var next = unlocked
        next.insert(race)
        return Purchase(outcome: .bought, gems: gems - price, unlocked: next)
    }

    // MARK: - Saved form

    /// The bought races as one string for the hero record: raw values, sorted, comma-separated. The free race is
    /// never stored, because it needs no record.
    static func encode(_ races: Set<HeroRace>) -> String {
        races.filter { !isFree($0) }.map(\.rawValue).sorted().joined(separator: ",")
    }

    /// The reverse. Anything it does not recognise, and the free race, is dropped.
    static func decode(_ raw: String) -> Set<HeroRace> {
        Set(raw.split(separator: ",").compactMap { HeroRace(rawValue: String($0)) }.filter { !isFree($0) })
    }

    // MARK: - Words

    static func unlockTitle(_ race: HeroRace) -> String { "Unlock \(race.displayName)?" }

    static func unlockMessage(_ race: HeroRace, gems: Int) -> String {
        "\(race.displayName) costs \(gemPrice) gems, once. It stays yours, and you can switch back any time. You have \(gems)."
    }

    static func unlockAction() -> String { "Unlock for \(gemPrice) gems" }

    static func needsGemsMessage(_ race: HeroRace, missing: Int) -> String {
        "\(race.displayName) costs \(gemPrice) gems. You need \(missing) more. Clear rooms to earn them, or find gem packs in the Armory."
    }

    static let onboardingNote = "Valkyrie is yours to start. The other seven races unlock with gems, from the Hero tab."
}
