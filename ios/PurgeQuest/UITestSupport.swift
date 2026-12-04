//
//  UITestSupport.swift
//  PurgeQuest
//
//  Launch-argument hooks for the screenshot tour (AppearanceTourUITests). All of
//  it is compiled out of Release builds: `isTour` is a constant false there.
//
//    -UITestTour            in-memory store, no photo-permission prompt
//    -UITestPhase <phase>   splash | onboarding | main (default main)
//    -UITestEquip <ids>     comma-separated cosmetic ids to unlock and equip
//    -UITestMet <types>     comma-separated MonsterType raw values to mark as encountered
//    -UITestEvent <id>      seasonal event to show as running (e.g. halloween)
//    -pq.race <race>        the race the tour hero wears (a raw value such as golem), without buying it
//    -UITestVariant <n>     paint variant (1...3) of the hero's race; pick the race with -pq.race
//    -UITestPhotoAccess <state>  the photo access the tour reports: notDetermined, restricted, denied, limited or
//                           authorized (the default), so the permission screen can be photographed in each
//    -UITestDateScope <json>  date range to start with, in the form a range is saved in (kept in memory only)
//    -UITestCardPose <L|R><points>  draw the front card mid-drag, e.g. L125 (toward Delete) or R55 (toward Keep)
//    -UITestFamily <skin>   force a family skin (dragons, undead, relics, behemoths, phantoms, glitch) onto the front card
//    -UITestNoSkins         turn every family skin off, for comparison shots
//    -UITestDepth <tenths>  force the dive canvas's descent, 0 (the first room) to 10 (the last), e.g. 10
//    -UITestEnv <name>      force the dive canvas's environment: blur, clutter, video or archive
//

import Foundation
import SwiftData

enum UITestSupport {
    static var isTour: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("-UITestTour")
        #else
        return false
        #endif
    }

    /// The screen a tour launch should stop on, or nil outside a tour.
    static var requestedPhase: AppPhase? {
        #if DEBUG
        guard isTour else { return nil }
        switch UserDefaults.standard.string(forKey: "UITestPhase") {
        case "splash":     return .launching
        case "onboarding": return .onboarding
        default:           return .main
        }
        #else
        return nil
        #endif
    }

    /// The `PHAuthorizationStatus` raw value a tour reports for `-UITestPhotoAccess <name>`: 0 not determined, 1
    /// restricted, 2 denied, 3 authorized, 4 limited. Anything else, and no argument, is authorized, which is what
    /// a tour has always reported.
    static func photoStatusRaw(named name: String?) -> Int {
        switch name {
        case "notDetermined": return 0
        case "restricted":    return 1
        case "denied":        return 2
        case "limited":       return 4
        default:              return 3
        }
    }

    /// The photo access this launch reports: always authorized outside a tour.
    static var tourPhotoStatusRaw: Int {
        #if DEBUG
        guard isTour else { return 3 }
        return photoStatusRaw(named: UserDefaults.standard.string(forKey: "UITestPhotoAccess"))
        #else
        return 3
        #endif
    }

    /// Comma-separated ids from a launch argument, trimmed, without blanks.
    static func ids(from raw: String?) -> [String] {
        (raw ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// The seasonal event a tour launch pretends is running, or nil.
    static var forcedEventID: String? {
        #if DEBUG
        guard isTour else { return nil }
        return UserDefaults.standard.string(forKey: "UITestEvent")
        #else
        return nil
        #endif
    }

    /// The front card's drag pose for the tour, from `-UITestCardPose L125` (125 points toward Delete) or `R55`
    /// (55 toward Keep), or nil. The card is drawn as if held there with no finger down, because a UI test cannot hold
    /// a finger and take a screenshot at once.
    static var cardPoseWidth: Double? {
        #if DEBUG
        guard isTour,
              let raw = UserDefaults.standard.string(forKey: "UITestCardPose"),
              let first = raw.first,
              let points = Double(raw.dropFirst()) else { return nil }
        switch first {
        case "L": return -points
        case "R": return points
        default:  return nil
        }
        #else
        return nil
        #endif
    }

    /// The family skin a tour launch forces onto the front card, from `-UITestFamily dragons` (a `FamilySkinKind` raw
    /// value), or nil. The first card of a dive is whatever the room dealt, so the tour cannot wait for each family.
    static var forcedSkin: FamilySkinKind? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestFamily") else { return nil }
        return FamilySkinKind(rawValue: raw)
        #else
        return nil
        #endif
    }

    /// The combo a tour launch forces onto the front card's rim, from `-UITestCombo 20` (tenths: 15 is x1.5, 20 is
    /// x2.0), or nil. A tour cannot string together enough deletions to earn one before the screenshot.
    static var forcedComboTenths: Int? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestCombo") else { return nil }
        return Int(raw)
        #else
        return nil
        #endif
    }

    /// The descent a tour launch forces onto the dive's canvas, from `-UITestDepth 10` (tenths: 0 is the first room, 10 the
    /// last), or nil. A tour cannot play four rooms before the screenshot.
    static var forcedDepthTenths: Int? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestDepth") else { return nil }
        return Int(raw)
        #else
        return nil
        #endif
    }

    /// The environment a tour launch forces onto the dive's canvas, from `-UITestEnv blur` (blur, clutter, video or archive),
    /// or nil. A tour cannot know which dungeon theme its synthetic library earns.
    static var forcedEnvironment: DiveEnvironment? {
        #if DEBUG
        guard isTour, let raw = UserDefaults.standard.string(forKey: "UITestEnv") else { return nil }
        switch raw {
        case "blur":    return .blur
        case "clutter": return .clutter
        case "video":   return .largeVideo
        case "archive": return .archive
        default:        return nil
        }
        #else
        return nil
        #endif
    }

    /// True when a tour launch turns every family skin off (`-UITestNoSkins`), for comparison shots.
    static var skinsDisabled: Bool {
        #if DEBUG
        return isTour && CommandLine.arguments.contains("-UITestNoSkins")
        #else
        return false
        #endif
    }

    /// The date range a tour launch starts with, or nil: `-UITestDateScope '<json>'`. It is held in memory
    /// only, so it never lands in the simulator's defaults to colour the next test's launch.
    static var forcedDateScope: DateScope? {
        #if DEBUG
        guard isTour else { return nil }
        return dateScope(in: CommandLine.arguments)
        #else
        return nil
        #endif
    }

    /// The range after `-UITestDateScope` in `arguments`, or nil. It is read from the arguments
    /// themselves: through UserDefaults a `-key value` argument is taken for a property list, JSON is
    /// not one, and the range never arrived.
    static func dateScope(in arguments: [String]) -> DateScope? {
        guard let flag = arguments.firstIndex(of: "-UITestDateScope"), arguments.indices.contains(flag + 1) else { return nil }
        return DateScopeStore.decode(arguments[flag + 1])
    }

    /// Wears the requested items and marks the requested monsters as met, so the tour can
    /// photograph art that a fresh install cannot reach. Does nothing outside a tour.
    @MainActor
    static func applyTourLoadout(in context: ModelContext) {
        #if DEBUG
        guard isTour else { return }
        let defaults = UserDefaults.standard
        // The race a tour launch asks for. Onboarding used to carry this choice in from UserDefaults (and now chooses
        // nothing), so the tour sets it here, where it can never reach a release build.
        if let raw = defaults.string(forKey: "pq.race"),
           let hero = (try? context.fetch(FetchDescriptor<Hero>()))?.first {
            hero.race = HeroRace(legacyRaw: raw)
        }
        let equipIDs = ids(from: defaults.string(forKey: "UITestEquip"))
        if !equipIDs.isEmpty, let items = try? context.fetch(FetchDescriptor<CosmeticItem>()) {
            for id in equipIDs {
                guard let item = items.first(where: { $0.id == id }) else { continue }
                for other in items where other.type == item.type { other.isEquipped = false }
                item.isUnlocked = true
                item.isEquipped = true
            }
        }
        if let raw = defaults.string(forKey: "UITestVariant"), let variant = Int(raw),
           let hero = (try? context.fetch(FetchDescriptor<Hero>()))?.first {
            var look = hero.appearance
            look.paintVariant = min(max(variant, 1), hero.race.variantCount)
            hero.appearance = look
        }
        for raw in ids(from: defaults.string(forKey: "UITestMet")) {
            guard let type = MonsterType(rawValue: raw) else { continue }
            let record = MonsterSightingRecord(monsterType: type)
            record.encounteredCount = 1
            context.insert(record)
        }
        try? context.save()
        #endif
    }
}
