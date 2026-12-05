//
//  FirstRunFlow.swift
//  PurgeQuest
//
//  What a first-time player passes through before the first card (sub-plan 1.5b): two screens, the promise and
//  the photo permission, and then the first room itself. Race, class and look are not asked here; they arrive
//  later as "Level up your look" (1.5a). The hero is made with its defaults when onboarding ends.
//
//  This file holds the rules the screens read, so the claim "install to the first card in three taps" is checked
//  by a test and not only by a sentence in a plan. Foundation only, so the Linux harness checks it.
//

import Foundation

nonisolated enum FirstRunFlow {

    /// The screens, in order. The progress dots draw one per step.
    enum Step: Equatable, Sendable {
        case promise
        case permission
    }

    static let steps: [Step] = [.promise, .permission]

    /// What the one gold plate at the foot of the screen is, on a step, given what the app may do with the library.
    enum Plate: Equatable, Sendable {
        /// "Continue": on to the next screen.
        case next
        /// "Enter the Dungeon": onboarding ends and the first room opens.
        case enterTheDungeon
        /// No plate: the screen's own control (allow access, open Settings) is the way on, so the page never shows
        /// two plates.
        case noPlate

        /// The words on the plate. They are also the button's accessibility name, which the UI tests look for.
        var title: String? {
            switch self {
            case .next:            return "Continue"
            case .enterTheDungeon: return "Enter the Dungeon"
            case .noPlate:         return nil
            }
        }
    }

    static func plate(on step: Step, access: PhotoAccess) -> Plate {
        switch step {
        case .promise:
            return .next
        case .permission:
            // The library has to be open before a dive can deal a card.
            return access.canReview ? .enterTheDungeon : .noPlate
        }
    }

    /// The words on the quiet control a player the app cannot help yet is offered (sub-plan 1.5c).
    static let sampleControlTitle = "Try three sample cards"

    /// Whether the permission screen offers the sample cards: when access is off and the player cannot be sent
    /// into a dive of their own library. A new install that has not been asked is asked first; it is not offered
    /// samples before it has had the chance to say yes.
    static func offersSamples(on step: Step, access: PhotoAccess) -> Bool {
        step == .permission && (access == .denied || access == .restricted)
    }

    /// The controls the player presses, in order, from the first screen to the first card, when the library is in
    /// the state `access` at the start. A system prompt is the system's own button and is not listed.
    ///
    /// The three of them for a new install are "Continue", "Allow photo access" and "Enter the Dungeon"; the
    /// system's "Allow Full Access" sits between the second and the third. A player who has said no gets a card in
    /// two: "Continue" and the sample cards. (Their own photos come once access is on, from the same screen.)
    static func appTapsToFirstRoom(startingWith access: PhotoAccess) -> [String] {
        var taps: [String] = []
        if let title = plate(on: .promise, access: access).title { taps.append(title) }
        if access == .notAsked { taps.append("Allow photo access") }
        // Once the prompt is answered with access, the permission screen's plate is the way in.
        let after: PhotoAccess = access == .notAsked ? .full : access
        if let title = plate(on: .permission, access: after).title { taps.append(title) }
        if offersSamples(on: .permission, access: after) { taps.append(sampleControlTitle) }
        return taps
    }
}
