//
//  TypeRole.swift
//  PurgeQuest
//
//  The type roles the app's text is set in, as data. Foundation-only, so the table (which face, how big, how heavy, how much
//  tracking, whether it is set in capitals, which Dynamic Type style it scales with) is proved in the Linux harness. The
//  SwiftUI side is `DungeonFont.swift`: `View.pqText(_:)` reads this table, so every number exists once.
//
//  Three roles are Cinzel, the engraved display face (`display`, `title`, `plate`), plus the wordmark, which is a logo and
//  not a role. Every other role is the system face at one of iOS's own text styles, so it scales with Dynamic Type for free
//  and a role's size is that style's default size.
//
//    display   screen titles and moment headlines. One per screen
//    title     section titles, monster names, sheets
//    plate     the label on the brass plate button
//    eyebrow   a small label above a figure or a group, set in capitals (SF, so it stays legible at 12 pt)
//    subhead   a name in small type (a family tile, a dive theme)
//    figureL / M / S   a number that is the reward: always bigger than its label, tabular digits
//
//  Line height is not part of the table: SwiftUI on iOS 18 can add `lineSpacing` but cannot set a line height, so a number
//  here would be a promise the view cannot keep.
//
//  Design: docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md, section 6.
//

import Foundation

/// Which face a role is set in. The two Cinzel faces are the TTFs bundled as data assets and registered at launch.
nonisolated enum TypeFace: Equatable, Sendable {
    case cinzelBold
    case cinzelSemibold
    case system

    var isCinzel: Bool { self != .system }

    /// The name the bundled TTF registers under (and the name of its data asset); nil for the system face.
    var fontName: String? {
        switch self {
        case .cinzelBold: return "Cinzel-Bold"
        case .cinzelSemibold: return "Cinzel-SemiBold"
        case .system: return nil
        }
    }
}

nonisolated enum TypeWeight: Equatable, Sendable {
    case regular
    case medium
    case semibold
    case bold
    case black
}

/// The Dynamic Type style a role scales with, and what iOS makes that style at the default content size.
nonisolated enum TypeTextStyle: CaseIterable, Sendable {
    case largeTitle
    case title2
    case headline
    case subheadline
    case caption

    var defaultSize: Double {
        switch self {
        case .largeTitle:  return 34
        case .title2:      return 22
        case .headline:    return 17
        case .subheadline: return 15
        case .caption:     return 12
        }
    }
}

nonisolated struct TypeSpec: Equatable, Sendable {
    let face: TypeFace
    /// Points at the default Dynamic Type size.
    let size: Double
    /// For a Cinzel role the face carries the weight, and this agrees with it.
    let weight: TypeWeight
    /// Extra space after each character, in points.
    let tracking: Double
    /// Set in capitals by the modifier (`textCase`), so a source string can stay in sentence case.
    let capitals: Bool
    let tabularDigits: Bool
    let textStyle: TypeTextStyle
}

nonisolated enum TypeRole: CaseIterable, Hashable, Sendable {
    case display
    case title
    case plate
    case eyebrow
    case subhead
    case figureL
    case figureM
    case figureS

    var spec: TypeSpec {
        switch self {
        case .display:
            return TypeSpec(face: .cinzelBold, size: 34, weight: .bold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .largeTitle)
        case .title:
            return TypeSpec(face: .cinzelSemibold, size: 22, weight: .semibold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .title2)
        case .plate:
            return TypeSpec(face: .cinzelBold, size: 17, weight: .bold, tracking: 0.4, capitals: false, tabularDigits: false, textStyle: .headline)
        case .eyebrow:
            return TypeSpec(face: .system, size: 12, weight: .semibold, tracking: 1.0, capitals: true, tabularDigits: false, textStyle: .caption)
        case .subhead:
            return TypeSpec(face: .system, size: 15, weight: .semibold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .subheadline)
        case .figureL:
            return TypeSpec(face: .system, size: 34, weight: .bold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .largeTitle)
        case .figureM:
            return TypeSpec(face: .system, size: 22, weight: .semibold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .title2)
        case .figureS:
            return TypeSpec(face: .system, size: 15, weight: .semibold, tracking: 0, capitals: false, tabularDigits: true, textStyle: .subheadline)
        }
    }

    /// The PurgeQuest wordmark (splash, onboarding). A logo, not text: it is not a role, so a screen cannot pick it for a title.
    static let wordmark = TypeSpec(face: .cinzelBold, size: 44, weight: .bold, tracking: 0, capitals: false, tabularDigits: false, textStyle: .largeTitle)

    /// The smallest text the app sets, in points (design rule 6). No role goes under it.
    static let floorSize: Double = 12

    /// Every Cinzel face the table names, sorted: the faces `DungeonFont.registerAll` registers.
    static var cinzelFaceNames: [String] {
        var names = Set<String>()
        for role in allCases {
            if let name = role.spec.face.fontName { names.insert(name) }
        }
        if let name = wordmark.face.fontName { names.insert(name) }
        return names.sorted()
    }
}
