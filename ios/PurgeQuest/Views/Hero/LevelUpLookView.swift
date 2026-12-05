//
//  LevelUpLookView.swift
//  PurgeQuest
//
//  "Level up your look" (sub-plan 1.5a): the one place to change a hero's name, class and race after onboarding. It
//  is a sheet, so it opens over the Hero tab and over the first Room Summary alike, and Done is the only thing that
//  saves. The rules are `LevelUpChoice` (Foundation only, tested in the Linux harness); this file only shows them.
//
//  It does not repeat the Hero Forge. A hero whose look has custom colours, or who wears gear, keeps its look here
//  and the sheet says where to change it, so pressing Done can never cost the player something they made.
//

import SwiftUI
import SwiftData

/// The sheet's entry point. It reads what the hero is wearing once, so the form below can decide whether race and
/// look are offered at all.
struct LevelUpLookView: View {
    let hero: Hero
    /// Called after a successful save, before the sheet closes.
    var onDone: () -> Void = {}

    @Query private var cosmetics: [CosmeticItem]

    var body: some View {
        LevelUpLookForm(
            hero: hero,
            equipped: cosmetics.filter { $0.isEquipped && $0.type.isShownOnHero },
            onDone: onDone
        )
    }
}

private struct LevelUpLookForm: View {
    let hero: Hero
    let equipped: [CosmeticItem]
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var choice: LevelUpChoice
    /// Decided when the sheet opens and kept: picking a paint job here must not make the look "customised" and take
    /// the look controls away from under the player's finger.
    @State private var lookIsKept: Bool
    @State private var previewHero = Hero()
    @State private var saveError: String? = nil
    /// The locked race the player tapped (owner decision B): the unlock prompt shows while it is set.
    @State private var lockedTap: HeroRace? = nil

    init(hero: Hero, equipped: [CosmeticItem], onDone: @escaping () -> Void) {
        self.hero = hero
        self.equipped = equipped
        self.onDone = onDone
        var start = LevelUpChoice(hero: hero)
        // A hero still called "Hero" opens on an empty field (the placeholder says "Hero name"), not on text to delete.
        if start.name == LevelUpChoice.defaultName { start.name = "" }
        _choice = State(initialValue: start)
        _lookIsKept = State(initialValue: start.isCustomised || !equipped.isEmpty)
    }

    var body: some View {
        ZStack {
            DungeonBackgroundView()

            VStack(spacing: 0) {
                header

                HeroSpriteView(hero: hero, appearance: choice.look, equipped: equipped, size: 120, isAnimated: false)
                    .frame(height: 120)
                    .padding(.top, 4)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        nameField
                        if lookIsKept {
                            keptLookNote
                        } else {
                            section("RACE") {
                                RacePicker(selected: choice.race, previewHero: previewHero, identifierPrefix: "levelup.race",
                                           isOwned: { hero.ownsRace($0) }) { race in
                                    guard hero.ownsRace(race) else {
                                        HapticsService.shared.light()
                                        lockedTap = race
                                        return
                                    }
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { choice.choose(race: race) }
                                }
                            }
                        }
                        section("CLASS") {
                            ClassPicker(selected: choice.heroClass) { heroClass in
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { choice.heroClass = heroClass }
                            }
                        }
                        if !lookIsKept {
                            section("LOOK") {
                                LookPicker(look: $choice.look, race: choice.race)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 16)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { doneBar }
        .raceUnlockAlert(hero: hero, race: $lockedTap) { race in
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { choice.choose(race: race) }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(LookOffer.title)
                .font(.dungeonTitle)
                .foregroundStyle(.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.callout.weight(.bold))
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone))
                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
                    .foregroundStyle(.textPrimary)
            }
            .accessibilityLabel("Close without saving")
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var nameField: some View {
        section("HERO NAME") {
            TextField("Hero name", text: $choice.name)
                .textFieldStyle(.plain)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .padding(12)
                .background(Color.dungeonStone, in: RoundedRectangle(cornerRadius: DungeonRadius.card))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
                .accessibilityIdentifier("levelup.name")
        }
    }

    private var keptLookNote: some View {
        Text("Your look has custom colors or gear on it, so it stays as it is. Change it in the Hero Forge, on the Hero tab.")
            .font(.callout)
            .foregroundStyle(.textSecondary)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DungeonPanelBackground())
            .accessibilityIdentifier("levelup.lookKept")
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(.textSecondary)
            content()
        }
    }

    /// Done is the one plate on the sheet.
    private var doneBar: some View {
        VStack(spacing: 6) {
            if let saveError {
                Text(saveError)
                    .font(.footnote)
                    .foregroundStyle(.combatCrimson)
                    .multilineTextAlignment(.center)
            }
            Button("Done") { done() }
                .buttonStyle(.gold(fullWidth: true))
                .accessibilityIdentifier("levelup.done")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background { DungeonBarBackground() }
    }

    // MARK: - Saving

    /// Writes the choice, saves, and only then marks the offer dealt with. A save that fails puts the hero back as it
    /// was and keeps the sheet open with the reason, as the Forge does.
    private func done() {
        let original = LevelUpChoice(hero: hero)
        let outcome = ForgeSaveCoordinator.commit(
            apply: { choice.apply(to: hero) },
            persist: { try modelContext.save() },
            rollback: { original.apply(to: hero) }
        )
        switch outcome {
        case .saved:
            LookOfferStore.markDone()
            onDone()
            dismiss()
        case .failed(let message):
            saveError = message
        }
    }
}
