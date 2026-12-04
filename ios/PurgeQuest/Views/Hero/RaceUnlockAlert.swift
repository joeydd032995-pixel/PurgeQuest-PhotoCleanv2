//
//  RaceUnlockAlert.swift
//  PurgeQuest
//
//  The prompt a locked race opens (owner decision B): what it costs, what the hero has, and either "Unlock" or how
//  many gems are missing. One modifier for the "Level up your look" sheet and the Hero Forge, so the buying rules are
//  `Hero.buyRace` and nothing else. A purchase is immediate and permanent, even if the screen it was made on is then
//  cancelled: the player paid for the race, not for a draft.
//

import SwiftUI
import SwiftData

private struct RaceUnlockAlert: ViewModifier {
    let hero: Hero
    /// The locked race the player tapped, or nil. The alert shows while it is set.
    @Binding var race: HeroRace?
    /// Called with the race after it was bought, so the screen can select it.
    let onBought: (HeroRace) -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var saveFailed = false

    private var canAfford: Bool { hero.gems >= RaceUnlocks.gemPrice }

    func body(content: Content) -> some View {
        content
            .alert(
                race.map(RaceUnlocks.unlockTitle) ?? "",
                isPresented: Binding(get: { race != nil }, set: { if !$0 { race = nil } })
            ) {
                if let tapped = race, canAfford {
                    Button(RaceUnlocks.unlockAction()) { buy(tapped) }
                    Button("Not now", role: .cancel) {}
                } else {
                    Button("OK", role: .cancel) {}
                }
            } message: {
                if let tapped = race {
                    Text(canAfford
                         ? RaceUnlocks.unlockMessage(tapped, gems: hero.gems)
                         : RaceUnlocks.needsGemsMessage(tapped, missing: RaceUnlocks.gemPrice - hero.gems))
                }
            }
            .alert("Could not unlock the race", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Nothing was spent. Try again.")
            }
    }

    private func buy(_ tapped: HeroRace) {
        switch hero.buyRace(tapped, persist: { try modelContext.save() }) {
        case .bought, .alreadyOwned:
            HapticsService.shared.success()
            onBought(tapped)
        case .needsGems:
            HapticsService.shared.warning()
        case .saveFailed:
            HapticsService.shared.warning()
            saveFailed = true
        }
    }
}

extension View {
    /// Shows the unlock prompt for a tapped locked race. Set `race` to open it.
    func raceUnlockAlert(hero: Hero, race: Binding<HeroRace?>, onBought: @escaping (HeroRace) -> Void) -> some View {
        modifier(RaceUnlockAlert(hero: hero, race: race, onBought: onBought))
    }
}
