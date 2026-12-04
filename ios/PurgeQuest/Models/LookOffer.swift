//
//  LookOffer.swift
//  PurgeQuest
//
//  "Level up your look": the offer that appears on the Room Summary until the player has opened it or said
//  "Not now" (sub-plan 1.5a). It is the reward that replaces the race, class and look pages that used to stand
//  before the first card. Foundation only, so the Linux harness checks it.
//

import Foundation

nonisolated enum LookOffer {

    /// Whether the offer shows on a Room Summary: until it has been dealt with once.
    static func shows(done: Bool) -> Bool { !done }

    static let title = "Level up your look"
    static let message = "Pick a name, a class and a look for your hero. You can change them any time from the Hero tab."
    static let action = "Level up"
    static let dismiss = "Not now"
}

/// Where the "done" flag lives: `UserDefaults`, under one key, like the coach mark and the glossary.
nonisolated enum LookOfferStore {
    static let key = "pq.levelUpLook.done"

    static func isDone(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: key)
    }

    static func markDone(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: key)
    }

    static func clear(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }
}
