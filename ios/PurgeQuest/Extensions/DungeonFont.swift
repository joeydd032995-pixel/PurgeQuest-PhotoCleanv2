//
//  DungeonFont.swift
//  PurgeQuest
//
//  Cinzel, the engraved-capitals display face used only in dungeon-crawler
//  zones, and the type roles the app's text is set in. The TTFs ship as data
//  assets in the asset catalog and are registered at launch, so no Info.plist
//  entry is needed.
//
//  The roles are data in `Models/TypeRole.swift` (proved in the Linux harness);
//  this file turns a role into a SwiftUI font and the view modifier
//  `.pqText(_:)`, which also sets tracking and capitals because a `Font` cannot
//  carry either. This is the only file that calls `Font.custom` (repo_guard 20).
//

import SwiftUI
import UIKit

enum DungeonFont {
    /// Registers every bundled Cinzel face the roles name. Call once at app start.
    static func registerAll() {
        for assetName in TypeRole.cinzelFaceNames {
            guard let asset = NSDataAsset(name: assetName) else { continue }
            guard let provider = CGDataProvider(data: asset.data as CFData),
                  let font = CGFont(provider) else { continue }
            CTFontManagerRegisterGraphicsFont(font, nil)
        }
    }
}

extension Font {
    /// The smallest text in the app: Dynamic Type's `.caption` (12 pt at the default size). Captions and explanations
    /// use it; nothing is set in `.caption2` (11 pt), which repo_guard 20 enforces. DESIGN_SYSTEM rule 6.
    static let pqMeta = Font.caption
    /// The PurgeQuest wordmark (splash, onboarding): a logo, so a constant and not a role.
    static let pqWordmark: Font = TypeRole.wordmark.font
}

// MARK: - Roles

extension TypeTextStyle {
    /// Dynamic Type's style, for `Font.custom(_:size:relativeTo:)`.
    var fontTextStyle: Font.TextStyle {
        switch self {
        case .largeTitle:  return .largeTitle
        case .title2:      return .title2
        case .headline:    return .headline
        case .subheadline: return .subheadline
        case .caption:     return .caption
        }
    }

    /// The system font at this style. iOS scales it with Dynamic Type on its own.
    var systemFont: Font {
        switch self {
        case .largeTitle:  return .largeTitle
        case .title2:      return .title2
        case .headline:    return .headline
        case .subheadline: return .subheadline
        case .caption:     return .caption
        }
    }
}

extension TypeWeight {
    var fontWeight: Font.Weight {
        switch self {
        case .regular:  return .regular
        case .medium:   return .medium
        case .semibold: return .semibold
        case .bold:     return .bold
        case .black:    return .black
        }
    }
}

extension TypeSpec {
    /// A Cinzel face keeps its size and scales relative to its text style; the system face is the text style itself
    /// with the role's weight. Figures add tabular digits.
    var font: Font {
        let base: Font
        if let name = face.fontName {
            base = Font.custom(name, size: size, relativeTo: textStyle.fontTextStyle)
        } else {
            base = textStyle.systemFont.weight(weight.fontWeight)
        }
        return tabularDigits ? base.monospacedDigit() : base
    }
}

extension TypeRole {
    var font: Font { spec.font }
}

/// Sets a role's font, tracking and case together. A `Font` cannot carry tracking or capitals, which is why a role is a
/// modifier and not a `static let`.
private struct PQTextRole: ViewModifier {
    let role: TypeRole

    func body(content: Content) -> some View {
        let spec: TypeSpec = role.spec
        let textCase: Text.Case? = spec.capitals ? .uppercase : nil
        return content
            .font(spec.font)
            .tracking(spec.tracking)
            .textCase(textCase)
    }
}

extension View {
    /// Sets text in one of the type roles (`TypeRole`): `Text("Library").pqText(.display)`.
    func pqText(_ role: TypeRole) -> some View {
        modifier(PQTextRole(role: role))
    }
}
