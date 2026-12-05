//
//  IdentityPickers.swift
//  PurgeQuest
//
//  The three pickers that choose who the hero is: race, class and look. They were pages of OnboardingView and are
//  shared now, so the "Level up your look" sheet (sub-plan 1.5a) and onboarding show the same controls from one
//  source. They only show a choice and report a tap. What a tap means (the class following the race, the look being
//  reset) is the caller's rule, so each picker has no state of its own.
//

import SwiftUI

// MARK: - Race

/// The eight illustrated races as a grid of cards. Wrap it in a ScrollView.
struct RacePicker: View {
    let selected: HeroRace
    /// Feeds the sprite on each card; only its race look is shown, never its gear.
    let previewHero: Hero
    /// Each card is `"<prefix>.<race raw value>"` for UI tests, e.g. `onboarding.race.valkyrie`.
    let identifierPrefix: String
    /// Whether the player may wear a race. The rest show a lock and their price in gems (`RaceUnlocks`) and are still
    /// tappable: a locked tap is reported like any other, and the caller decides what it means (offer to unlock it, or not).
    let isOwned: (HeroRace) -> Bool
    let onSelect: (HeroRace) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            ForEach(HeroRace.allCases, id: \.self) { race in
                card(race)
            }
        }
    }

    private func card(_ race: HeroRace) -> some View {
        let isSelected = selected == race
        let locked = !isOwned(race)
        return Button {
            HapticsService.shared.light()
            onSelect(race)
        } label: {
            VStack(spacing: 8) {
                HeroSpriteView(hero: previewHero, appearance: .default(for: race), size: 104, isAnimated: false)
                    .frame(height: 104)
                    .opacity(locked ? 0.55 : 1)
                Text(race.displayName)
                    .font(.headline)
                    .foregroundStyle(.textPrimary)
                Text(race.tagline)
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                if locked {
                    Label("\(RaceUnlocks.gemPrice) gems", systemImage: "lock.fill")
                        .font(.pqMeta.weight(.semibold))
                        .foregroundStyle(Color.brass)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DungeonRadius.card)
                    .fill(Color.dungeonStone)
                    .overlay(
                        RoundedRectangle(cornerRadius: DungeonRadius.card)
                            .stroke(isSelected ? race.accent : Color.dungeonAsh, lineWidth: isSelected ? 2 : 1)
                    )
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(race.accent)
                        .padding(8)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("\(identifierPrefix).\(race.rawValue)")
    }
}

// MARK: - Class

/// The seventeen classes in three discipline groups. Wrap it in a ScrollView.
struct ClassPicker: View {
    let selected: HeroClass
    let onSelect: (HeroClass) -> Void

    var body: some View {
        VStack(spacing: 16) {
            ForEach(HeroDiscipline.allCases, id: \.self) { discipline in
                VStack(alignment: .leading, spacing: 8) {
                    Label(discipline.displayName, systemImage: discipline.symbol)
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(HeroClass.allCases.filter { $0.discipline == discipline }, id: \.self) { hc in
                        row(hc)
                    }
                }
            }
        }
    }

    private func row(_ hc: HeroClass) -> some View {
        let isSelected = selected == hc
        return Button {
            HapticsService.shared.light()
            onSelect(hc)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: hc.symbol)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.goldInk : Color.questAmber)
                    .frame(width: 48, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: DungeonRadius.card).fill(isSelected ? AnyShapeStyle(Color.goldFill) : AnyShapeStyle(Color.dungeonStoneLight))
                    )
                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(isSelected ? Color.goldRim : Color.dungeonAsh, lineWidth: 1))
                VStack(alignment: .leading, spacing: 2) {
                    Text(hc.displayName)
                        .font(.headline)
                        .foregroundStyle(.textPrimary)
                    Text(hc.perkDescription)
                        .font(.caption)
                        .foregroundStyle(.textSecondary)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.gemEmerald)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: DungeonRadius.card)
                    .fill(Color.dungeonStone)
                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(isSelected ? Color.questAmber : Color.dungeonAsh, lineWidth: isSelected ? 2 : 1))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Look

/// The paint job and the three core recolours (skin, hair, armour dye). Wrap it in a ScrollView. The deep controls
/// stay in the Hero Forge.
struct LookPicker: View {
    @Binding var look: HeroAppearance
    let race: HeroRace

    var body: some View {
        VStack(spacing: 16) {
            paintChips
            let capabilities = lookCapabilities
            swatchRow("Skin tone", Array(SkinTone.allCases), selection: look.chosenSkinTone,
                      availability: capabilities.skin, offersAsPainted: true) { look = look.choosingSkin($0) }
            swatchRow("Hair color", Array(HairColor.allCases), selection: look.chosenHairColor,
                      availability: capabilities.hair, offersAsPainted: true) { look = look.choosingHair($0) }
            swatchRow("Armor dye", Array(ArmorDye.allCases), selection: look.armorDye,
                      availability: capabilities.armorDye, offersAsPainted: false) { if let dye = $0 { look.armorDye = dye } }
        }
    }

    private var paintChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PAINT JOB")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 10) {
                ForEach(1...max(race.variantCount, 1), id: \.self) { variant in
                    Button {
                        HapticsService.shared.light()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            look.paintVariant = variant
                        }
                    } label: {
                        Text("Paint \(variant)")
                            .font(.callout.weight(.semibold))
                            .padding(.vertical, 9)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: DungeonRadius.card)
                                    .fill(look.paintVariant == variant ? AnyShapeStyle(Color.goldFill) : AnyShapeStyle(Color.dungeonStone))
                                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(look.paintVariant == variant ? Color.goldRim : Color.dungeonAsh, lineWidth: 1))
                            )
                            .foregroundStyle(look.paintVariant == variant ? AnyShapeStyle(.goldInk) : AnyShapeStyle(.textPrimary))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// Which look controls change the sprite on the paint being previewed (see LookCapabilities).
    private var lookCapabilities: LookCapabilities {
        LookCapabilities.forPaint(
            race: race, variant: look.paintVariant,
            parts: ModularAssetCatalog.shared.parts(forPack: race.artBase(variant: look.paintVariant)))
    }

    /// One row of swatches. `selection` is the applied swatch, nil for the art as painted; skin and hair offer an
    /// "As painted" chip first. A row with nothing to change on this paint is dimmed and says why.
    private func swatchRow<T: ForgeSwatch>(
        _ title: String,
        _ options: [T],
        selection: T?,
        availability: LookAvailability,
        offersAsPainted: Bool,
        onSelect: @escaping (T?) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    if offersAsPainted {
                        AsPaintedChip(isSelected: selection == nil) {
                            HapticsService.shared.light()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { onSelect(nil) }
                        }
                    }
                    ForEach(options, id: \.self) { option in
                        Button {
                            HapticsService.shared.light()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { onSelect(option) }
                        } label: {
                            Circle()
                                .fill(option.color)
                                .frame(width: 40, height: 40)
                                .overlay(Circle().stroke(Color.black.opacity(0.35), lineWidth: 1))
                                .overlay(
                                    Circle().strokeBorder(
                                        selection == option ? Color.questAmber : Color.clear,
                                        lineWidth: 3
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(option.displayName)
                        .accessibilityAddTraits(selection == option ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 2)
            }
            .disabled(!availability.isAvailable)
            .opacity(availability.isAvailable ? 1 : 0.4)
            LookUnavailableNote(availability: availability)
        }
    }
}
