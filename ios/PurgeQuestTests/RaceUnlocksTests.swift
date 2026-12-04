import Testing
import Foundation
@testable import PurgeQuest

/// Owner decision B: every race but the Valkyrie costs gems, once. Pure: no store, no UI.
@Suite struct RaceUnlocksTests {

    private let others = HeroRace.allCases.filter { $0 != .valkyrie }

    @Test func onlyTheValkyrieIsFree() {
        #expect(RaceUnlocks.freeRace == .valkyrie)
        #expect(HeroRace.allCases.filter(RaceUnlocks.isFree) == [.valkyrie])
        #expect(others.count == 7)
    }

    @Test func aRaceCostsTheShopsRateOnItsBase() {
        #expect(RaceUnlocks.gemPrice == ShopPricing.price(base: RaceUnlocks.baseGemPrice))
        #expect(RaceUnlocks.gemPrice == 1500, "600 base at the shop's x2.5")
    }

    @Test func aRaceIsOwnedWhenFreeWornOrBought() {
        #expect(RaceUnlocks.isOwned(.valkyrie, unlocked: [], wearing: .valkyrie))
        #expect(RaceUnlocks.isOwned(.golem, unlocked: [], wearing: .golem), "a hero already wearing it keeps it")
        #expect(RaceUnlocks.isOwned(.elven, unlocked: [.elven], wearing: .valkyrie))
        #expect(!RaceUnlocks.isOwned(.elven, unlocked: [], wearing: .valkyrie))
        #expect(!RaceUnlocks.isOwned(.elven, unlocked: [.golem], wearing: .golem), "owning one race opens no other")
    }

    @Test func buyingTakesTheGemsAndKeepsTheRace() {
        let price = RaceUnlocks.gemPrice
        let result = RaceUnlocks.buy(.elven, gems: price + 40, unlocked: [.golem], wearing: .valkyrie)
        #expect(result.outcome == .bought)
        #expect(result.gems == 40)
        #expect(result.unlocked == [.golem, .elven], "earlier purchases stay")
    }

    @Test func exactlyEnoughGemsIsEnough() {
        let price = RaceUnlocks.gemPrice
        #expect(RaceUnlocks.buy(.seer, gems: price, unlocked: [], wearing: .valkyrie).outcome == .bought)
        #expect(RaceUnlocks.buy(.seer, gems: price, unlocked: [], wearing: .valkyrie).gems == 0)
    }

    @Test func tooFewGemsBuysNothingAndSaysHowManyMore() {
        let price = RaceUnlocks.gemPrice
        let result = RaceUnlocks.buy(.vampyri, gems: price - 70, unlocked: [], wearing: .valkyrie)
        #expect(result.outcome == .needsGems(missing: 70))
        #expect(result.gems == price - 70, "no gems leave")
        #expect(result.unlocked.isEmpty)
    }

    @Test func buyingWhatIsAlreadyOwnedCostsNothing() {
        let free = RaceUnlocks.buy(.valkyrie, gems: 5, unlocked: [], wearing: .elven)
        #expect(free.outcome == .alreadyOwned && free.gems == 5)
        let worn = RaceUnlocks.buy(.golem, gems: 9_999, unlocked: [], wearing: .golem)
        #expect(worn.outcome == .alreadyOwned && worn.gems == 9_999, "the race a hero wears is not charged for")
        let bought = RaceUnlocks.buy(.elven, gems: 9_999, unlocked: [.elven], wearing: .valkyrie)
        #expect(bought.outcome == .alreadyOwned && bought.gems == 9_999)
    }

    @Test func theSavedFormRoundTripsAndNeverStoresTheFreeRace() {
        let races: Set<HeroRace> = [.elven, .golem, .valkyrie]
        let raw = RaceUnlocks.encode(races)
        #expect(!raw.contains(HeroRace.valkyrie.rawValue))
        #expect(RaceUnlocks.decode(raw) == [.elven, .golem])
        #expect(RaceUnlocks.encode([.golem, .elven]) == RaceUnlocks.encode([.elven, .golem]), "the order never changes the text")
        #expect(RaceUnlocks.encode([]) == "")
        #expect(RaceUnlocks.decode("") == [])
    }

    @Test func aDamagedSavedFormKeepsWhatItCanRead() {
        let raw = "forest_ranger,not_a_race,,\(HeroRace.valkyrie.rawValue)"
        #expect(RaceUnlocks.decode(raw) == [.elven])
    }

    @Test func everyRaceCanBeBoughtFromAFreshHeroWithEnoughGems() {
        for race in others {
            let result = RaceUnlocks.buy(race, gems: RaceUnlocks.gemPrice, unlocked: [], wearing: .valkyrie)
            #expect(result.outcome == .bought, "\(race) should be for sale")
            #expect(RaceUnlocks.isOwned(race, unlocked: result.unlocked, wearing: .valkyrie))
        }
    }

    @Test func theWordsNameTheRaceThePriceAndWhatIsMissing() {
        #expect(RaceUnlocks.unlockTitle(.elven) == "Unlock \(HeroRace.elven.displayName)?")
        #expect(RaceUnlocks.unlockMessage(.elven, gems: 200).contains("1500"))
        #expect(RaceUnlocks.unlockMessage(.elven, gems: 200).contains("You have 200"))
        #expect(RaceUnlocks.unlockAction() == "Unlock for 1500 gems")
        #expect(RaceUnlocks.needsGemsMessage(.elven, missing: 70).contains("70 more"))
        for text in [RaceUnlocks.unlockTitle(.golem), RaceUnlocks.unlockMessage(.golem, gems: 0), RaceUnlocks.unlockAction(),
                     RaceUnlocks.needsGemsMessage(.golem, missing: 1), RaceUnlocks.onboardingNote] {
            #expect(!text.lowercased().contains("spare"), "the repo guard bans visible 'spare'")
        }
    }
}
