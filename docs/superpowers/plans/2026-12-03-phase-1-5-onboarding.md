# Phase 1.5 expanded: Onboarding rebuild, in three PRs (plan only)

**Status:** plan, written 3 December 2026 and checked again against `main` at `530bd36` (PR #53 merged) on 4 December. **1.5a is merged (PR #54, with owner decisions B and C). 1.5b and 1.5c are built in the PR that carries this edit; see "1.5a as built", "1.5b as built" and "1.5c as built" below for where each differs from the task text.** The owner answered decisions B and C on 4 December; the rest of section 3 is built on the defaults there, and any of them can be overturned in review. It expands sub-plan 1.5 of `2026-11-14-phase-1-clarity.md` (slice A). 1.1 and 1.2 are built and merged, so 1.5's one dependency (the first-card coach mark from 1.2) is in `main`.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** From install to the first card in three taps, with no one stuck at the permission screen, and with name, class and look offered as a reward after the first room instead of a gate before it.

**Architecture:** Additive first, destructive second. 1.5a adds "Level up your look" (a sheet that sets name, class, race and look on the hero) and a permanent way to open it. Only then does 1.5b cut the six onboarding pages to two and launch the dive straight from the permission screen. 1.5c adds the three bundled sample cards for the denied-access path. Pure rules are Foundation-only and run in the Linux harness; the SwiftUI stays thin and CI is the compile check.

**Tech stack:** SwiftUI, SwiftData, Swift Testing, the Linux harness (`tools/swift_harness/run.sh`), GitHub Actions (`ios.yml`, `ui-snapshots.yml`, `repo-guard.yml`).

## Global constraints

Every task includes the Global Constraints of the Phase 1 plan. The ones that bite here:

- Identifiers the UI tests depend on: the buttons "Continue" and "Enter the Dungeon", `onboarding.race.<race>`, "Choose Your Race", the tab names "Settings" and "Trophies", the launch argument `-UITestTour`. A task that changes one updates every test that uses it in the same task.
- Never skip, disable or quarantine a test to get green. One re-run of a CI job at most.
- No Swift toolchain exists in the authoring session. CI `build-and-analyze` (about 3 minutes) is the compile check; push early and read it before building further.
- New pure Foundation files go in **both** lists in `tools/swift_harness/run.sh`. SwiftData and UIKit tests are CI-only.
- 44 pt tap targets. No fixed font under 12 pt in new code. Light and Dark, measured.
- One PR per sub-plan, ready for review. Nothing merges without the owner's explicit ask.

---

## 1. What the code does today (read at `0928f99`, re-checked at `530bd36`)

Between the two, the only edits under the files this plan touches are the dive's environment canvas in `CombatView.swift` (PR #52) and the Room Summary's look-only changes (PR #53); line numbers below are the current ones.

| Fact | Where |
|---|---|
| Onboarding is six swipeable pages: intro, permission, race, class and name, look, swipe tutorial. 590 lines. | `Views/Onboarding/OnboardingView.swift` |
| Finishing it writes `pq.selectedClass`, `pq.race`, `pq.appearanceDraft`, `pq.heroName` to `UserDefaults`, calls `GameDataService.provision`, then `appState.completeOnboarding()`. | `OnboardingView.swift:518-536` |
| `provision` is the only reader of those keys (`applyOnboardingChoices`, private) and clears them after applying. `resetAllData` clears them too. | `GameDataService.swift:39-105` |
| A hero already exists at every launch, before onboarding is shown: `ContentView.bootstrap` calls `provision`, and `loadOrCreateHero` makes `Hero()`: name "Hero", Holy Paladin, Valkyrie look. | `ContentView.swift:108-112`, `GameDataService.swift:16-25`, `Hero.swift:261-264` |
| The permission page already handles every state (not asked, denied with Open Settings, restricted, limited, full), re-reads on foreground, and snaps a swipe past it back. Phase 0 did this (S-02). | `OnboardingView.swift:56-60,116-178`, `ContentView.swift:36-38` |
| `completeOnboarding()` sets `hasOnboarded` and `phase = .main`. A dive starts when `appState.combatRequested` becomes true: the Dashboard's `NavigationStack` pushes `CombatView` through `navigationDestination(isPresented:)`. | `AppState.swift:59-63`, `ContentView.swift:66-75`, `DashboardView.swift:372-377` |
| The coach mark is built (1.2): arrows on the first card of the first room until seen, flag `pq.coachmark.swipe.seen`, cleared by reset and by a tour launch. | `Models/CoachMark.swift`, `CombatView.swift:24,354-361` |
| After a room the dive shows `RoomSummaryView` (phase `.roomSummary`). | `CombatView.swift:129-138` |
| The Hero tab has "Forge Hero", which opens `HeroForgeView` full screen. The Forge changes race and look (with an `AncestryChange` choice when the look is customised) and gear. | `HeroTabView.swift:56-63,94-96`, `HeroForgeView.swift:410-441`, `ForgeDraft.swift:52-77` |
| **Nothing outside onboarding edits the hero's class or name.** A search of `Views/` for `heroClass` and `.name =` finds only `OnboardingView`. | grep, 3 December 2026 |
| The swipe tutorial page's `DemoSwipeCard` runs `while true` and never cancels (S-15, A-12). | `OnboardingView.swift:541-590` |
| Tests tied to onboarding: `OnboardingResetUITests` (walks Continue, Continue, "Choose Your Race", `onboarding.race.necromancer`, three Continues, "Enter the Dungeon", then expects the Hero tab to read "Lost Souls · Unholy Paladin · LV 1"); the tour's `captureLaunchScreens` (waits for "Continue"); `OnboardingProvisioningTests` (CI, in-memory store). | `OnboardingResetUITests.swift:33-71`, `AppearanceTourUITests.swift:509-516` |

## 2. Findings that change the master plan

The Phase 1 plan says 1.5 splits, if needed, into **1.5a cuts the screens and defers the look** and **1.5b adds the coached room and "Level up your look"**. Checking the code, that order is wrong, for one reason and two corrections.

1. **The reason: class and name would have no editor.** If 1.5a removes the class and name pages before "Level up your look" exists, a player can never choose a class or a name. Their effects are real (Holy Paladin gives +30% XP from elites). The Forge covers race and look only. So the additive half has to ship first. This plan reorders: **1.5a Level up your look, 1.5b the three screens, 1.5c the denied-access sample cards.** Each is shippable on its own, and the release gap the original split would leave never opens.
2. **Correction: "coached first room" is mostly built.** The coach mark is in `main`. What is left of "a coached first room" is only *launching the dive from the end of onboarding* (1.5b). It needs no new coaching code.
3. **Correction: the denied path is half done.** Phase 0 already gives the denied player an Open Settings plate, a foreground re-check and a gate that cannot be swiped past. What remains of S-02 is the owner's decision to show three sample cards first (1.5c). Until 1.5c ships, a denied player sees the permission screen as they do today, which is not a trap.

## 3. Decisions for the owner

Each has a recommended default. I will build with the defaults unless told otherwise.

| # | Decision | Default |
|---|---|---|
| A | Order and split of 1.5. | 1.5a Level up your look, then 1.5b the three screens, then 1.5c sample cards. Three PRs, as above. |
| B | Is class (and name) changeable later, or fixed once chosen? | **Changeable, free, from the Hero tab.** There is no cost or progression tied to class, and D1 says keeping is free; a fixed choice would also strand anyone who skips the offer. **Owner, 4 December: yes, class changes; and every race but the default Valkyrie is locked behind gems** (built in PR #54; see "1.5a as built", items 8 to 11). |
| C | Where "Level up your look" is offered. | A non-blocking **panel on the Room Summary** until the player has opened it or tapped "Not now", plus a permanent **"Level up your look" button on the Hero tab** beside "Forge Hero". Never a modal over the commit button. **Owner, 4 December: the recommended default.** |
| D | What a skipped choice means. | The hero is what `Hero()` already makes: "Hero", Holy Paladin, Valkyrie. Nothing new to build. |
| E | Does the Level-up sheet duplicate the Forge? | No. It edits name, class, race and the paint and three swatches the onboarding look page has today. The Forge stays the place for deep customisation, and the sheet points to it when a hero has equipped gear or a customised look. |
| F | (1.5c) Sample cards. | Three original pictures **drawn by a script in this repo** (`tools/ci/make_sample_cards.py`, deterministic, no stock art), committed as assets, provenance recorded in `docs/CREDITS.md`. If the owner would rather commission or supply them, 1.5c waits for the files. |
| G | When access is already granted (reinstall, tour), is the permission page skipped? | No. It stays as screen two with its plate reading "Enter the Dungeon", so the flow is always the same three screens and the tests stay deterministic. |

---

## 4. Sub-plan 1.5a: Level up your look (full task detail)

**Goal:** A sheet that sets the hero's name, class, race and look directly on the hero, offered after the first Room Summary and always reachable from the Hero tab. The six-page onboarding is untouched, so this PR changes no first-run behaviour.

### File map

| File | Change |
|---|---|
| Create `ios/PurgeQuest/Models/LookOffer.swift` (pure) | `LookOffer` (the rule and the copy) and `LookOfferStore` (the saved "done" flag) |
| Create `ios/PurgeQuestTests/LookOfferTests.swift` | Harness tests; add to both lists in `run.sh` |
| Modify `tools/swift_harness/run.sh` | `Models/LookOffer` in the source list (line 17), `LookOfferTests` in the test list (line 25) |
| Modify `ios/PurgeQuest/Services/GameDataService.swift` | `resetAllData` clears `LookOfferStore` |
| Modify `ios/PurgeQuest/PurgeQuestApp.swift` | A tour launch clears `LookOfferStore` |
| Modify `ios/PurgeQuestTests/DateScopeIntegrationTests.swift` | A reset brings the offer back (CI test) |
| Create `ios/PurgeQuest/Models/LevelUpChoice.swift` | The value the sheet edits, and how it is applied to a `Hero` |
| Create `ios/PurgeQuestTests/LevelUpChoiceTests.swift` (CI only, SwiftData) | Apply and race-change rules |
| Create `ios/PurgeQuest/Views/Onboarding/IdentityPickers.swift` | Race grid, class list and look rows moved out of `OnboardingView`, unchanged |
| Modify `ios/PurgeQuest/Views/Onboarding/OnboardingView.swift` | Uses `IdentityPickers`; the identifiers `onboarding.race.<race>` and "Choose Your Race" stay |
| Create `ios/PurgeQuest/Views/Hero/LevelUpLookView.swift` | The sheet |
| Modify `ios/PurgeQuest/Views/Hero/HeroTabView.swift` | A "Level up your look" button and the sheet |
| Modify `ios/PurgeQuest/Views/Combat/RoomSummaryView.swift` and `CombatView.swift` | The offer panel and the sheet |
| Create `ios/PurgeQuestUITests/LevelUpUITests.swift` and modify `.github/workflows/ios.yml`, `tools/ci/xcode-test.sh` | One UI test and its CI step |
| Modify `ios/PurgeQuestUITests/AppearanceTourUITests.swift` | A Light and Dark shot of the sheet |

### Task 1: The offer rule and its saved flag (pure)

**Files:** create `Models/LookOffer.swift`, `PurgeQuestTests/LookOfferTests.swift`; modify `run.sh`.

- [ ] **Step 1: Write the failing test.** Create `ios/PurgeQuestTests/LookOfferTests.swift`:

```swift
import Testing
import Foundation
@testable import PurgeQuest

@Suite struct LookOfferTests {

    @Test func theOfferShowsUntilItIsDone() {
        #expect(LookOffer.shows(done: false))
        #expect(!LookOffer.shows(done: true), "opened or dismissed once, it does not come back")
    }

    @Test func theCopyIsPlainAndNamesWhatItDoes() {
        #expect(LookOffer.title == "Level up your look")
        #expect(LookOffer.action == "Level up")
        #expect(LookOffer.dismiss == "Not now")
        #expect(LookOffer.message.contains("Hero tab"), "it says where to find it again")
    }

    @Test func noWordOfTheCopyIsRetired() {
        for text in [LookOffer.title, LookOffer.message, LookOffer.action, LookOffer.dismiss] {
            #expect(!text.lowercased().contains("spare"), "the repo guard bans visible 'spare'")
        }
    }

    @Test func theFlagIsSavedAndClearedLikeTheRestOfTheProgress() throws {
        let suite = "LookOfferTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!LookOfferStore.isDone(in: defaults), "a first launch has done nothing")
        LookOfferStore.markDone(in: defaults)
        #expect(LookOfferStore.isDone(in: defaults))
        LookOfferStore.clear(in: defaults)
        #expect(!LookOfferStore.isDone(in: defaults), "Reset all data starts the offer over")
    }
}
```

- [ ] **Step 2: Add both files to the harness and run it; it must fail to compile.** In `tools/swift_harness/run.sh`, append `Models/LookOffer` to the source list on line 17 and `LookOfferTests` to the test list on line 25. Run `tools/swift_harness/run.sh` (with Swift 6.2 locally, or push and read the `swift-pure-logic` job). Expected: build error, `cannot find 'LookOffer' in scope`.
- [ ] **Step 3: Write the minimal code.** Create `ios/PurgeQuest/Models/LookOffer.swift`:

```swift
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
```

- [ ] **Step 4: Run the harness.** Expected: `LookOfferTests` pass; the harness goes from 484 tests in 35 suites to 488 in 36.
- [ ] **Step 5: Wire the reset.** In `GameDataService.resetAllData`, after `CoachMarkStore.clear(in: defaults)` add `LookOfferStore.clear(in: defaults)`. In `PurgeQuestApp.init`, inside the `isTour` block after `CoachMarkStore.clear()` add `LookOfferStore.clear()`. In `DateScopeIntegrationTests`, after `resettingAllDataBringsTheSwipeArrowsBack`, add:

```swift
    /// And it offers "Level up your look" again.
    @Test func resettingAllDataBringsTheLookOfferBack() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        try withDefaults { defaults in
            LookOfferStore.markDone(in: defaults)
            try withExtendedLifetime(container) {
                GameDataService.resetAllData(in: context, defaults: defaults)
            }
            #expect(!LookOfferStore.isDone(in: defaults))
        }
    }
```

- [ ] **Step 6: The README keeps the harness count.** In `README.md` (the "Linux harness" row), change `484 tests in 35 suites` to `488 tests in 36 suites` and add "the Level up your look offer and its saved flag" to the list after "the undo rule (one step, five seconds)". Run `python3 -I tools/ci/repo_guard.py`; it must pass. Commit (`1.5a task 1: the Level up your look offer and its flag`).

### Task 2: What the sheet changes, and how it is applied (CI test)

**Files:** create `Models/LevelUpChoice.swift`, `PurgeQuestTests/LevelUpChoiceTests.swift`.

The rules, each from existing behaviour:

- A race change keeps a class the player chose. It moves the class to the new race's recommended one only if the class was still the old race's recommended one (so the untouched default follows the race, as it does in onboarding today, and a deliberate pick is never overwritten).
- A race change on an uncustomised look adopts the race's designed default (`AncestryChange.apply(.wholeLook, …)`); on a customised look it keeps the customisation (`.anatomyOnly`). The Forge asks; the sheet does not, because the Forge is where customisation lives (decision E).
- An empty name keeps "Hero", as onboarding does today (`OnboardingView.swift:531-532`).

- [ ] **Step 1: Write the failing test** (`LevelUpChoiceTests.swift`, SwiftData in-memory, like `OnboardingProvisioningTests`):

```swift
import Testing
import SwiftData
@testable import PurgeQuest

@MainActor
@Suite struct LevelUpChoiceTests {

    /// The app's full schema in memory, as `OnboardingProvisioningTests` builds it, with a default hero inserted.
    /// The context is returned with the container so the hero stays attached for the length of a test.
    private func makeHero() throws -> (container: ModelContainer, context: ModelContext, hero: Hero) {
        let schema = Schema([
            Hero.self, Achievement.self, CosmeticItem.self, Quest.self, DeletedMediaRecord.self,
            CombatSession.self, SparedMediaRecord.self, MediaFingerprintRecord.self, MonsterSightingRecord.self
        ])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let hero = Hero()
        context.insert(hero)
        return (container, context, hero)
    }

    @Test func aChoiceStartsFromTheHeroAsItIs() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            let choice = LevelUpChoice(hero: hero)
            #expect(choice.name == "Hero")
            #expect(choice.heroClass == .paladinHoly)
            #expect(choice.race == .valkyrie)
        }
    }

    @Test func applyingWritesNameClassRaceAndLookToTheHero() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            var choice = LevelUpChoice(hero: hero)
            choice.name = "  Mira  "
            choice.heroClass = .hunter
            choice.choose(race: .lostSouls)
            choice.apply(to: hero)
            #expect(hero.name == "Mira", "the name is trimmed")
            #expect(hero.heroClass == .hunter)
            #expect(hero.race == .lostSouls)
        }
    }

    @Test func anEmptyNameKeepsHero() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            var choice = LevelUpChoice(hero: hero)
            choice.name = "   "
            choice.apply(to: hero)
            #expect(hero.name == "Hero")
        }
    }

    @Test func theUntouchedClassFollowsTheRace() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            var choice = LevelUpChoice(hero: hero)
            choice.choose(race: .lostSouls)
            #expect(choice.heroClass == HeroRace.lostSouls.recommendedClass, "Holy Paladin was Valkyrie's own, so it moves")
        }
    }

    @Test func aClassThePlayerChoseSurvivesARaceChange() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            var choice = LevelUpChoice(hero: hero)
            choice.heroClass = .mageIce
            choice.choose(race: .lostSouls)
            #expect(choice.heroClass == .mageIce)
        }
    }

    @Test func aRaceChangeAdoptsTheDesignedLookUnlessTheLookWasCustomised() throws {
        let (container, context, hero) = try makeHero()
        try withExtendedLifetime((container, context)) {
            var plain = LevelUpChoice(hero: hero)
            plain.choose(race: .lostSouls)
            #expect(plain.look == HeroAppearance.default(for: .lostSouls))

            var customised = LevelUpChoice(hero: hero)
            customised.look.skinHueShift = 0.4
            customised.choose(race: .lostSouls)
            #expect(customised.look.skinHueShift == 0.4, "a customised look keeps its customisation")
            #expect(customised.look.race == .lostSouls)
        }
    }
}
```

  The enum cases the test names (`.hunter`, `.mageIce` in `Hero.swift:71,75`; `.lostSouls`, `.valkyrie` in `HeroRace.swift`) all exist.
- [ ] **Step 2: Run on CI; it fails to compile** (`cannot find 'LevelUpChoice'`). Push this step alone and read `build-and-analyze`.
- [ ] **Step 3: Write the minimal code** (`ios/PurgeQuest/Models/LevelUpChoice.swift`):

```swift
//
//  LevelUpChoice.swift
//  PurgeQuest
//
//  What the "Level up your look" sheet edits, and how it lands on the hero (sub-plan 1.5a). It writes straight to
//  the Hero: nothing passes through UserDefaults, unlike the onboarding choices it replaces.
//

import Foundation

struct LevelUpChoice: Equatable {
    var name: String
    var heroClass: HeroClass
    var race: HeroRace
    var look: HeroAppearance

    init(hero: Hero) {
        name = hero.name
        heroClass = hero.heroClass
        race = hero.race
        look = hero.appearance
    }

    /// Picks a race. The class moves with it only while it is still the old race's own; a customised look keeps its
    /// customisation and takes the new body, an untouched one takes the race's designed look.
    mutating func choose(race newRace: HeroRace) {
        guard newRace != race else { return }
        let customised = AncestryChange.hasCustomization(look, currentRace: race)
        if heroClass == race.recommendedClass { heroClass = newRace.recommendedClass }
        look = AncestryChange.apply(customised ? .anatomyOnly : .wholeLook, to: look, newRace: newRace)
        race = newRace
    }

    /// Writes the choice onto the hero. An empty name keeps "Hero".
    func apply(to hero: Hero) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        hero.name = trimmed.isEmpty ? "Hero" : trimmed
        hero.heroClass = heroClass
        var finalLook = look
        finalLook.race = race
        hero.appearance = finalLook
    }
}
```

- [ ] **Step 4: Run on CI.** Expected: `LevelUpChoiceTests` pass. Commit (`1.5a task 2: LevelUpChoice`).

### Task 3: Move the pickers out of `OnboardingView` (no behaviour change)

**Files:** create `Views/Onboarding/IdentityPickers.swift`; modify `OnboardingView.swift`.

Move, without editing their bodies, these members of `OnboardingView` into free views in `IdentityPickers.swift`: `racePage`'s grid and `raceCard` (as `RacePicker`), `classPage`'s list and `classRow` (as `ClassPicker`), and `lookPage`'s `paintChips`, `lookCapabilities` and `swatchRow` rows (as `LookPicker`). Each takes bindings instead of reading `@State`: `RacePicker(selection: Binding<HeroRace>, onSelect: (HeroRace) -> Void)`, `ClassPicker(selection: Binding<HeroClass>)`, `LookPicker(race: HeroRace, look: Binding<HeroAppearance>)`. `OnboardingView` keeps its pages, titles and the `TextField`, and embeds the three. The accessibility identifier `onboarding.race.<race>` and the title "Choose Your Race" stay on the onboarding page, not in the picker, so `OnboardingResetUITests` is untouched.

- [ ] **Step 1:** Make the move. **Step 2:** Push and read `build-and-analyze`; fix compile errors only. **Step 3:** Wait for `OnboardingResetUITests` (it walks the moved race page): it must pass unchanged. Commit (`1.5a task 3: identity pickers, moved`).

Why this is its own task: it is the one step that can break the first-run flow in this PR, and doing it alone means a red test points at a pure move.

### Task 4: The sheet

**Files:** create `Views/Hero/LevelUpLookView.swift`.

A sheet with a labelled "Hero name" `TextField` (S-15: today's field has no label), `ClassPicker`, then `RacePicker` and `LookPicker`, and one plate, "Done", at the bottom (`.buttonStyle(.gold(fullWidth: true))`). It takes a `Hero`, holds `@State var choice = LevelUpChoice(hero:)`, and on Done calls `choice.apply(to: hero)`, `try? modelContext.save()`, `LookOfferStore.markDone()`, and dismisses. A swipe-down dismiss writes nothing and marks nothing.

Guard (decision E): `@Query` the `CosmeticItem`s; if any `isEquipped`, or `AncestryChange.hasCustomization(choice.look, currentRace: choice.race)`, replace the race and look pickers with one line, "Your look is customised. Change it in the Hero Forge.", and a "Forge Hero" button that dismisses the sheet and opens the Forge. Name and class stay editable. At the first Room Summary neither condition can be true, so the first-time player always sees the full sheet.

- [ ] **Step 1:** Write it by composing the three pickers from task 3. **Step 2:** Push; read `build-and-analyze`. Commit (`1.5a task 4: the Level up your look sheet`).

### Task 5: Where it is offered

**Files:** modify `HeroTabView.swift`, `RoomSummaryView.swift`, `CombatView.swift`.

- **Hero tab (permanent).** Beside "Forge Hero", a second button of the same shape, "Level up your look" (label from `LookOffer.title`), opening `LevelUpLookView` as a `.sheet`. Add `@State private var showLevelUp = false` next to `showForge`. Accessibility label: "Open the hero's name, class and look".
- **Room Summary (the offer).** `RoomSummaryView` takes `onLevelUp: () -> Void` and `showsLookOffer: Bool`. When `showsLookOffer` is true, a panel (`DungeonPanelBackground`) is the first item of the scroll content: `LookOffer.title` in `.headline`, `LookOffer.message` in `.pqMeta`, a "Level up" button (`.gold`) and a quiet "Not now" button (`LookOffer.dismiss`, `.callout`, `.textSecondary`, 44 pt high). "Level up" calls `onLevelUp`; "Not now" marks the offer done. It sits above `header` so it never pushes the pinned commit bar.
- **CombatView.** `@State private var lookOfferDone = LookOfferStore.isDone()` and `@State private var showLevelUp = false`; pass `showsLookOffer: LookOffer.shows(done: lookOfferDone)` and `onLevelUp: { showLevelUp = true }`; present `LevelUpLookView(hero:)` with `.sheet(isPresented: $showLevelUp, onDismiss: { lookOfferDone = LookOfferStore.isDone() })`. The panel disappears once the sheet's Done marked it.

- [ ] **Step 1:** Make the edits. **Step 2:** Push; read `build-and-analyze`. Commit (`1.5a task 5: offered on the Room Summary and the Hero tab`).

### Task 6: One UI test and the tour shot

**Files:** create `PurgeQuestUITests/LevelUpUITests.swift`; modify `ios.yml`, `tools/ci/xcode-test.sh`, `AppearanceTourUITests.swift`.

- [ ] **Step 1:** The UI test, on the tour's in-memory store: launch `-UITestTour -UITestPhase main`; open the Hero tab; tap "Level up your look"; type "Mira" into the "Hero name" field; tap "Done"; expect the Hero tab to show a static text "Mira" and not "Hero". It does not touch the permission prompt.
- [ ] **Step 2:** In `ios.yml`, a step "Run Level up UI test" after "Run Forge UI tests", the same `xcodebuild` form with `-only-testing:PurgeQuestUITests/LevelUpUITests`. In `tools/ci/xcode-test.sh` add it to the `--ui` list.
- [ ] **Step 3:** In `AppearanceTourUITests`, a shot of the sheet in Light and Dark named `…-hero-level-up`. Measure it on the tour the same way the Phase 0 shots were: title contrast 4.5:1 or better, the "Done" plate above the fold on the smallest phone.
- [ ] **Step 4:** Update `docs/design/DESIGN_SYSTEM.md` "Not yet brought into line" if the sheet changes it (it should not), the Phase 1 plan's status line for 1.5, and this file's status line. Run `python3 -I tools/ci/repo_guard.py`. Commit.

### 1.5a acceptance

A player can change name, class, race and look from the Hero tab and from the first Room Summary; the choice lands on the hero with nothing in `UserDefaults`; a skipped offer leaves the default hero; reset brings the offer back; the six-page onboarding and `OnboardingResetUITests` are unchanged and green; every new surface has a Light and a Dark shot.

### 1.5a as built (PR #54)

What differs from the task text above, and why. The tasks above are left as written, because 1.5b and 1.5c are built on the same ideas.

1. **The rules are pure, so the Linux harness runs them.** `LevelUpChoice` holds only name, class, race and look, so its seven tests run in `swift-pure-logic` (task 2 had made all of them CI-only). Only the bridge to a `Hero` (`LevelUpChoice+Hero.swift`) needed SwiftData; its four tests run in the iOS job. The first CI run of the harness is the check: 499 tests in 37 suites. The README had said 484; it was already four short on `main`, and is now 499.
2. **The pickers take values and closures, not bindings.** `RacePicker(selected:previewHero:identifierPrefix:onSelect:)`, `ClassPicker(selected:onSelect:)` and `LookPicker(look:race:)`. What a tap means (a class that follows the race, a look that resets) is the caller's, and onboarding keeps its old behaviour exactly: a tap there still resets class and look. The race cards take an identifier prefix, so onboarding keeps `onboarding.race.<race>` and the sheet uses `levelup.race.<race>`.
3. **A kept look has a note, not a Forge button.** A hero who wears gear, or whose look has custom colours, sees race and look replaced by a short note that says where the Forge is. It is decided once, when the sheet opens, so choosing a paint job inside the sheet cannot take the controls away.
4. **The offer sits under the loot, not above the header.** Above the header it would move the exit button down in room 1 and back up in room 2.
5. **A hero still called "Hero" opens on an empty field,** with "Hero name" as the placeholder, so typing is the whole edit. An emptied field keeps the name "Hero" (decision D).
6. **A failed save puts the hero back.** Done uses the Forge's `ForgeSaveCoordinator`: the hero is restored, the sheet stays open and the reason is shown.
7. **Not covered by a UI test: the offer on the Room Summary.** Reaching it takes a dive, which the tour cannot reliably play. `LevelUpUITests` covers the Hero-tab path end to end (type a name, Done, the name shows); the offer's rule is in the harness, its placement is checked by the compile and by reading the diff. That gap is why the owner should look at it on a device or in a screenshot before 1.5b relies on it.
8. **Races are locked behind gems (owner decision B, 4 December).** The Valkyrie is free; each of the other seven is bought once for `ShopPricing.price(600)` = 1,500 gems and then stays the player's. The rule is `RaceUnlocks` (pure, 11 harness tests). Ownership is a new defaulted field on the hero record, `unlockedRacesRaw`, so the gems and the race they bought are saved in one `save()`. The 1,500 is my pick, one constant (`RaceUnlocks.baseGemPrice`) the owner can change.
9. **Nobody loses a race they have.** The race a hero wears is owned without paying, and a race the hero has worn is remembered when the look changes race (the `appearance` setter), so a player who moves from Lost Souls to the Valkyrie can go back. A failed save of a purchase puts the gems back (`Hero.buyRace`).
10. **The lock holds everywhere a race is chosen.** The sheet and the Forge show a lock and the price on each race the hero does not own, and send a tap on one to a single prompt (`RaceUnlockAlert`): "Unlock for 1500 gems", or how many gems are missing. A purchase is immediate and permanent, even if the Forge is then cancelled. A hero with gear or custom colours does not see race in the sheet, so they buy in the Forge.
11. **Onboarding can choose only the Valkyrie until 1.5b removes the page.** A new hero has no gems and no store yet, so the other seven races are shown locked and a tap does nothing but a haptic. `OnboardingResetUITests` no longer walks Lost Souls: it asserts that tapping Lost Souls leaves the Valkyrie selected, then expects "Valkyrie · Holy Paladin · LV 1". That is a change to a gating test, made because the product rule changed; its original point (a hero exists after a reset) is unchanged.

### 1.5b as built

What differs from the outline in section 5, and why.

1. **The tour set its race through the code that was deleted.** `AppearanceTourUITests` launches with `-pq.race golem` and the like (held weapons on every race, the Golem gear shot), and that argument reached the hero only because `applyOnboardingChoices` read `pq.race` out of `UserDefaults`. The outline did not list this. Deleting the function alone would have turned every one of those shots into a Valkyrie without failing anything, since the tour does not gate. The race is now applied in `UITestSupport.applyTourLoadout` (DEBUG and tour only), before gear and paint variant, in the order the old path ran.
2. **The first card's arrows are not asserted.** `CoachMarkOverlay` is `accessibilityHidden` by design (VoiceOver reads the Delete and Keep buttons instead), so no UI test can see "Swipe left to delete". The first card can also be a duplicate group, which has no arrows. And a dive that is scanning can stop answering accessibility queries (see the note in `AppearanceTourUITests`). So `OnboardingResetUITests` presses "Enter the Dungeon", waits 25 seconds with a plain sleep, and then looks for any control that only a dive has: "Exit dungeon" (cards and the Room Summary), "Return to Library", "Back to Library" (empty and error) or "Cancel" (still scanning). Finding one means the room opened by itself. The arrows are checked by the tour's `11a-coach-mark` shot (taken when the first card is a single card) and by `CoachMarkTests`, not by the gate.
3. **The count is three of the app's own taps, not "up to the prompt".** A new install presses "Continue", "Allow photo access" and, after the system's own "Allow Full Access", "Enter the Dungeon". `FirstRunFlow.appTapsToFirstRoom(startingWith: .notAsked)` returns exactly those three and `OnboardingTapCountTests` pins it, with two for a player who already allowed access and one ("Continue") for a player who denied it. CI cannot answer the system prompt, so the gate tests the path with access already granted: two taps.
4. **A rule the view reads, not only a test.** `FirstRunFlow` (pure, in the harness) holds the two steps, what the one plate says on each (`Continue`, `Enter the Dungeon`, or none when the library cannot be read) and the tap list above. `OnboardingView` takes its plate title from it, so the claim cannot drift from the screen.
5. **The first room is opened by the Library.** The last plate runs `provision`, sets `AppState.firstRoomPending` and ends onboarding; `DashboardView` opens the dive from its own `.task` (a mixed dive, `diveFocus` cleared) and clears the flag. `OnboardingResetUITests` is the check that it works; the outline's risk table budgets two CI cycles for it.
6. **Promise copy is a default for the owner to change.** The promise is "Reclaim your storage." in the screen's largest type, with "Your photos and videos hide as monsters. Swipe to decide what stays." under it. The Recently Deleted sentence now appears once, on the permission screen, where the player is about to give access. The emblem is 180 points wide (it was 220) so it is no longer the loudest thing on the page.
7. **The tour shows the permission screen in three states,** through a new DEBUG-only argument, `-UITestPhotoAccess <notDetermined|restricted|denied|limited|authorized>`: as a new install first sees it, after a refusal, and with access open. Each shot reports where its plate sits (`measure` notes in the test output).
8. **Smaller cleanups with no remaining caller:** `RaceUnlocks.onboardingNote` and its test entry (the race page it described is gone), `GameDataService.provision`'s `defaults` parameter, and the old tests of the saved onboarding keys. `OnboardingProvisioningTests` keeps the reset regression, the idempotence test and the Forge-race test, and gains one for the default hero and one that a reset brings the first-card arrows back.
9. **Not done: the Lost Souls walk did not move to `LevelUpUITests`.** The outline said it would. The locked-race rule stays pinned by `RaceUnlocksTests`, `HeroRaceUnlockTests` and `LevelUpChoiceTests`; the tap-on-a-locked-race prompt has no UI test now that its onboarding page is gone. I held it back because a sheet's lazy race grid is the kind of UI I cannot run here, and a failing gate would hide the diagnosis of the dive launch. It is the next thing to add.

---

## 5. Sub-plan 1.5b: three screens (outline; expanded after 1.5a merges)

The master plan's own rule is that code is written against the tree as it stands when the sub-plan runs, and 1.5b changes first-run state, so its code waits. What it will do:

1. **Cut the pager to two pages** (Promise, Permission). Delete `racePage`, `classPage`, `lookPage`, `swipeTutorialPage`, `DemoSwipeCard` (and with it the `while true` loop, S-15 and A-12), the `selected*`, `heroName`, `draftLook`, `previewHero` state, and `advance()`'s `UserDefaults` writes. The progress dots become two.
2. **Promise screen.** Replace the three grey lines with the promise as the loudest text, one plate "Continue" (identifier kept). Final copy goes through the owner; the Phase 0 permission copy ("Deleted items move to Recently Deleted for 30 days") stays.
3. **Permission screen.** When access is granted (`appState.photoAccess.canReview`), the plate reads **"Enter the Dungeon"** (identifier kept). Every other state is as built in Phase 0.
4. **Launch the dive.** New `AppState.firstRoomPending`. The plate calls `completeOnboarding()` and sets it. `DashboardView` consumes it in its `.task`: `appState.diveFocus = nil; appState.combatRequested = true; appState.firstRoomPending = false`. Setting `combatRequested` in the same transaction that builds the `NavigationStack` can be dropped by SwiftUI, so the launch is deferred to the Dashboard's first appearance. This is the highest-risk line of 1.5 and it gets its own UI assertion (below).
5. **Dead code.** Once nothing writes the onboarding choice keys, delete `applyOnboardingChoices`, `onboardingChoiceKeys` and `clearOnboardingChoices`, `OnboardingProvisioningTests`' key tests, and `resetAllData`'s `clearOnboardingChoices` call. `provision`'s other duties stay.
6. **Tests, in the same PR.**
   - `OnboardingResetUITests` is rewritten to the new path: Reset, then "Continue", then "Enter the Dungeon", then expect the first card with the arrows (`CoachMark.swipeLeftLabel`, "Swipe left to delete"), then leave the dive and expect the Hero tab to read "Valkyrie · Holy Paladin · LV 1" and not "No hero found.". It keeps the original regression's point (the store is seeded after a reset) and drops the Lost Souls walk, which moves to `LevelUpUITests`.
   - `AppearanceTourUITests.captureLaunchScreens` keeps waiting for "Continue" and adds the permission screen.
   - A new `OnboardingTapCountTests` (pure, harness) pins the flow: `FirstRunFlow.steps == [.promise, .permission]`.
7. **Acceptance.** From install to the first card in three of the app's own taps (Continue, Allow photo access, then the system's own "Allow Full Access"), counted by the UI test up to the system prompt, which CI cannot drive; a user who denies access is never stuck (as built); the hero exists with defaults from the first dive; the reset test passes against the new screens.

## 6. Sub-plan 1.5c: sample cards for the denied path (outline)

1. `tools/ci/make_sample_cards.py` draws three images (decision F), run in CI by the existing asset job; the PNGs are committed under `ios/PurgeQuest/Assets.xcassets/SampleCards`. `docs/CREDITS.md` records "made for the app by script".
2. A pure `FirstRoomSource` (harness) chooses `.library` when access can review and `.samples` otherwise, and `SampleCard.isSample(id:)` (ids prefixed `sample.`) lets the dive skip persistence.
3. `CombatViewModel` gains `bootstrapSamples`, which deals three `MediaItem`s with `id` `sample.1` to `sample.3` and bundled thumbnails. Decisions on them must not insert `SparedMediaRecord`, must not reach `deleteAssets`, and must pay nothing. Those three guards are the bulk of the work and each gets a CI test.
4. After the third card, the permission screen returns. Reset and a denial later both behave as built.

1.5c is the only part of 1.5 that touches the dive's core. If the owner prefers, it can slip to after slice A without blocking 1.0: a denied player already has Open Settings.

### 1.5c as built

The outline above said 1.5c would touch the dive's core. It does not, and this is the one place the build departs from the outline on purpose.

1. **A small view of its own, not the dive.** `SampleRoomView` deals the three cards on the same `SwipeMediaCard`, edge arrows and first-card coach mark the dive uses, but it has no `CombatViewModel`, no database context, no hero and no photo-library code. The outline's three guards (no `SparedMediaRecord`, no `deleteAssets`, no payment) are met by absence instead of by three checks in a shared path. `SampleCardsTests.theSampleRoomHasNoWayToRecordPayOrDeleteAnything` reads the view's source (comments stripped) and fails if any of `SwiftData`, `ModelContext`, `SparedMediaRecord`, `DeletedMediaRecord`, `deleteAssets`, `PhotoLibraryService`, `Photos`, `CombatViewModel`, `Hero`, gems, XP or `FetchDescriptor` appears in it. A choice, by swipe or by the Delete and Keep buttons, only moves to the next card.
2. **No `FirstRoomSource`, no `bootstrapSamples`.** Both belonged to the dive-core design. What is pure is `SampleCards` (the three cards: id, picture name, monster, size, intended verdict, caption, `isSample(id:)`) and `FirstRunFlow.offersSamples`, which says when the permission screen offers them: access is `.denied` or `.restricted`. A new install that has not been asked yet is asked first and is not offered samples before it can say yes.
3. **Where it sits.** On the permission screen, a quiet "Try three sample cards" control under the gold plate's own control (Open Settings), so the page still shows one plate. It opens a full-screen cover; "Back to photo access" or the close button returns to the permission screen, which updates by itself when access is granted.
4. **Three taps for a denied player is two.** `FirstRunFlow.appTapsToFirstRoom(startingWith: .denied)` is `["Continue", "Try three sample cards"]`, pinned in `OnboardingTapCountTests`. Their own photos still come from the same screen once access is on.
5. **The pictures** are drawn by `tools/ci/make_sample_cards.py` (a blurred landscape the player deletes, a screenshot of a list the player deletes, a sharp landscape the player keeps), committed under `Assets.xcassets/SampleCards`. The `assets` job runs the script with `--check`, which compares pixels (not file bytes) and the catalog's `Contents.json`, so a changed script cannot leave stale pictures behind. `docs/CREDITS.md` records "made for the app by script".
6. **Tests.** Pure, in the harness: `SampleCardsTests` (five) and the two denied-path tests in `OnboardingTapCountTests`. UI: `OnboardingResetUITests.testADeniedPlayerCanTryThreeSampleCardsAndComesBackToThePermissionScreen` (launch with `-UITestPhotoAccess denied`, Continue, assert Open Settings is there and Enter the Dungeon is not, tap the sample cards, Delete, Delete, Keep, Back to photo access, assert Open Settings is back and the sample cards are gone). The tour adds shots `05-onboarding-sample-card`, `06-onboarding-sample-keeper` and `07-onboarding-samples-done`.

## 7. Risks

| Risk | Mitigation |
|---|---|
| The dive does not open from the end of onboarding (SwiftUI drops a `navigationDestination` that is already true when the stack first builds) | Defer to the Dashboard's `.task`; a UI assertion that the first card and its arrows appear; budget two CI cycles |
| The reset flow breaks again (the regression `OnboardingResetUITests` exists for) | Keep the test; its point is "a hero exists after reset"; rewritten in the same PR as the change |
| Moving the pickers out of `OnboardingView` changes a layout | Task 3 is a pure move, alone, with the reset test as its check |
| Class perks become free to swap | Decision B, recorded; no economy depends on class |
| A race change in the sheet strands equipped gear | The sheet hides race and look when any `CosmeticItem` is equipped; the Forge already prunes unsupported gear |
| Nothing in this session can compile or run the app | CI is the proof; each task pushes early and reads `build-and-analyze` before the next |
| The system permission prompt cannot be driven by CI | The tap count is asserted up to the prompt; the prompt itself is checked on a device before release |

## 8. What I could not check

- Nothing here was compiled or run. The Swift in tasks 1 and 2 is written against the types as read (`CoachMark.swift`, `ForgeDraft.swift`, `Hero.swift`, `HeroRace.swift`); CI is the first real check.
- `LevelUpChoiceTests` builds the full in-memory schema the way `OnboardingProvisioningTests` does. Whether `Hero` alone would do was not tried.
- The Room Summary offer panel's height on the smallest supported phone is unmeasured. The tour shot in task 6 measures it; if the panel pushes the first room row below the fold, it collapses to one line.

## 9. Report-back checklist (per PR)

- The CI checks that ran and their result, with the new test names.
- The measured numbers for each new surface (contrast, the plate above the fold), in Light and Dark.
- What was not verified, said plainly.
- The tour artifact name and, if it could not be downloaded, that.
- That nothing was merged.
