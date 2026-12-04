//
//  PurgeQuestApp.swift
//  PurgeQuest
//

import SwiftUI
import SwiftData

@main
struct PurgeQuestApp: App {

    init() {
        DungeonFont.registerAll()
        // Publish the saved palette before the first view reads a color token.
        ThemeStore.shared.set(ColorTheme(storedValue: UserDefaults.standard.string(forKey: ColorTheme.storageKey)))
        // A tour launch starts the glossary over. Its ledger lives in UserDefaults, which a launch inherits from the
        // test before it, so without this only the first screenshot of a run would show the first-time notes.
        // `isTour` is a constant false in Release builds.
        if UITestSupport.isTour {
            GlossaryStore.clear()
            CoachMarkStore.clear()
            LookOfferStore.clear()
        }
    }

    @State private var appState = AppState()

    /// Light / Dark / System. Changed in Settings; System follows the device.
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw = AppearanceMode.system.rawValue

    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Hero.self,
            Achievement.self,
            CosmeticItem.self,
            Quest.self,
            DeletedMediaRecord.self,
            CombatSession.self,
            SparedMediaRecord.self,
            MediaFingerprintRecord.self,
            MonsterSightingRecord.self
        ])
        // UI tests run against an in-memory store so they never touch real data.
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: CommandLine.arguments.contains("-UITestForge") || UITestSupport.isTour)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Fallback to in-memory if disk fails (corrupt store, etc.)
            do {
                let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if CommandLine.arguments.contains("-UITestForge") {
                    ForgeUITestRoot()
                } else {
                    ContentView()
                }
                #else
                ContentView()
                #endif
            }
            .environment(appState)
            .preferredColorScheme(AppearanceMode(storedValue: appearanceRaw).colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }
}
