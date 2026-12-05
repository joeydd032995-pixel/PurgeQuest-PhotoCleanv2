//
//  SettingsView.swift
//  PurgeQuest
//

import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Query private var heroes: [Hero]
    @Query(sort: \DeletedMediaRecord.deletedAt, order: .reverse) private var deletions: [DeletedMediaRecord]

    @State private var confirmReset = false
    @State private var confirmForgetSpared = false
    @State private var showHeroCard = false
    @State private var showCredits = false
    /// How the last scan's thumbnails loaded; read when the screen opens.
    @State private var photoLoading = ThumbnailTallyStore.loadSummary()

    /// Light / Dark / System, shared with the app root.
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw = AppearanceMode.system.rawValue

    private var hero: Hero? { heroes.first }

    private var appearance: Binding<AppearanceMode> {
        Binding(
            get: { AppearanceMode(storedValue: appearanceRaw) },
            set: { appearanceRaw = $0.rawValue }
        )
    }

    /// Classic or Verdigris palette; ContentView rebuilds the screen when it changes.
    @AppStorage(ColorTheme.storageKey) private var colorThemeRaw = ColorTheme.classic.rawValue

    private var colorTheme: Binding<ColorTheme> {
        Binding(
            get: { ColorTheme(storedValue: colorThemeRaw) },
            set: { colorThemeRaw = $0.rawValue }
        )
    }

    var body: some View {
        @Bindable var appState = appState
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Settings")
                    .font(.dungeonScreenTitle)
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                section(title: "Appearance") {
                    Text("Mode")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.textSecondary)
                    Picker("Mode", selection: appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("System follows your iPhone's Light or Dark setting.")
                        .font(.caption)
                        .foregroundStyle(.textSecondary)

                    Text("Palette")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.textSecondary)
                        .padding(.top, 4)
                    Picker("Palette", selection: colorTheme) {
                        ForEach(ColorTheme.allCases) { theme in
                            Text(theme.title).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(colorTheme.wrappedValue.summary)
                        .font(.caption)
                        .foregroundStyle(.textSecondary)
                }

                section(title: "Cleanup") {
                    toggleRow(title: "Include Videos", subtitle: "Review photos and videos together", isOn: $appState.includeVideos)
                    toggleRow(title: "Video Focus Mode", subtitle: "Video-only review sessions", isOn: $appState.videoOnlyMode)
                    Button(role: .destructive) {
                        confirmForgetSpared = true
                    } label: {
                        Label("Show kept photos again", systemImage: "arrow.uturn.backward")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                section(title: "Lifetime Stats") {
                    statRow(label: "Photos deleted",  value: "\(hero?.totalPhotosPurged ?? 0)", icon: "photo.fill", tint: .questAmber)
                    statRow(label: "Videos deleted",  value: "\(hero?.totalVideosPurged ?? 0)", icon: "video.fill", tint: .videoSapphire)
                    statRow(label: "Total moved",    value: formattedFreed,                   icon: "internaldrive.fill", tint: .gemEmerald)
                    statRow(label: "Highest combo",  value: Wording.inARow(hero?.highestCombo ?? 0), icon: "bolt.fill", tint: .combatCrimson)
                    statRow(label: "Longest streak", value: Wording.days(hero?.streakDays ?? 0), icon: "flame.fill", tint: .questAmberDeep)
                }

                section(title: "Recently Deleted (last 7 days)") {
                    if deletions.isEmpty {
                        Text("Nothing deleted in the last 7 days.")
                            .font(.callout).foregroundStyle(.textSecondary)
                    } else {
                        ForEach(deletions.prefix(20)) { rec in
                            HStack {
                                Image(systemName: rec.mediaKind == .photo ? "photo.fill" : "video.fill")
                                    .foregroundStyle(rec.mediaKind == .photo ? Color.questAmber : Color.videoSapphire)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rec.monsterType.displayName)
                                        .font(.callout.weight(.semibold))
                                        .foregroundStyle(.textPrimary)
                                    Text("\(ByteCountFormatter.string(fromByteCount: rec.fileSizeBytes, countStyle: .file)) · \(rec.deletedAt.formatted(.relative(presentation: .named)))")
                                        .font(.caption2)
                                        .foregroundStyle(.textSecondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }
                        Button {
                            if let url = URL(string: "photos-redirect://") { UIApplication.shared.open(url) }
                        } label: {
                            Label("Open Photos · Recently Deleted", systemImage: "photo.stack")
                                .font(.callout.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.questAmber.opacity(0.15)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.questAmber.opacity(0.4), lineWidth: 1)))
                                .foregroundStyle(.questAmber)
                        }
                    }
                }

                section(title: "Privacy") {
                    Text("PurgeQuest runs **100% on-device**. Your photos and videos never leave your iPhone. There's no analytics server, no tracking, no cloud sync. Deleted items move to **Photos → Recently Deleted** and can be restored for 30 days.")
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }

                section(title: "Photo loading, last dive") {
                    Text(photoLoading ?? "No dive has been scanned yet.")
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                        .textSelection(.enabled)
                    Text("If photos show as Null Portrait, send this to the developer.")
                        .font(.caption)
                        .foregroundStyle(.textSecondary)
                }
                .accessibilityIdentifier("settings.photoLoading")

                section(title: "About") {
                    HStack { Text("Version"); Spacer(); Text("1.0.0").foregroundStyle(.textSecondary) }
                    Button {
                        showHeroCard = true
                    } label: {
                        Label("Hero Card", systemImage: "person.crop.rectangle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        showCredits = true
                    } label: {
                        Label("Credits", systemImage: "doc.text")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityIdentifier("settings.credits")
                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Label("Reset all PurgeQuest data", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Color.clear.frame(height: 30)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .scrollIndicators(.hidden)
        .background(DungeonBackgroundView())
        .onAppear { photoLoading = ThumbnailTallyStore.loadSummary() }
        .alert("Reset all data?", isPresented: $confirmReset) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) { resetAllData() }
        } message: {
            Text("This will erase your hero, achievements, and quests. Your Photos library is unaffected.")
        }
        .alert("Show kept photos again?", isPresented: $confirmForgetSpared) {
            Button("Cancel", role: .cancel) {}
            Button("Show again", role: .destructive) { forgetSpared() }
        } message: {
            Text("Photos you kept before will come back at the top of your next dive.")
        }
        .sheet(isPresented: $showHeroCard) {
            if let hero { HeroCardSheet(hero: hero) }
        }
        .sheet(isPresented: $showCredits) {
            CreditsSheet()
        }
    }

    private var formattedFreed: String {
        let mb = hero?.totalMBFreed ?? 0
        if mb >= 1024 { return String(format: "%.2f GB", mb / 1024.0) }
        return String(format: "%.0f MB", mb)
    }

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.heavy))
                .tracking(0.6)
                .foregroundStyle(.textSecondary)
                .padding(.leading, 6)
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DungeonRadius.card)
                    .fill(Color.dungeonStone)
                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
            )
        }
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle(isOn: isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.callout.weight(.semibold)).foregroundStyle(.textPrimary)
                    Text(subtitle).font(.caption).foregroundStyle(.textSecondary)
                }
            }
            .tint(.questAmber)
        }
    }

    private func statRow(label: String, value: String, icon: String, tint: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(tint).frame(width: 22)
            Text(label).foregroundStyle(.textPrimary)
            Spacer()
            Text(value).font(.callout.monospacedDigit().weight(.semibold)).foregroundStyle(tint)
        }
    }

    private func forgetSpared() {
        for r in (try? modelContext.fetch(FetchDescriptor<SparedMediaRecord>())) ?? [] {
            modelContext.delete(r)
        }
        try? modelContext.save()
    }

    private func resetAllData() {
        GameDataService.resetAllData(in: modelContext)
        appState.setDateScope(.all)
        appState.hasOnboarded = false
        appState.phase = .onboarding
    }
}

// MARK: - Hero Card

/// A summary of the hero, view-only on purpose. The hero art is CraftPix's (see docs/CREDITS.md) and its
/// license does not let an app save or export the art, so there is no share or save button here.
private struct HeroCardSheet: View {
    let hero: Hero
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 18) {
            Text("Your Hero Card")
                .font(.title2.weight(.bold))
                .foregroundStyle(.textPrimary)
            HeroCardArtwork(hero: hero)
                .padding(.horizontal, 24)

            Button("Close") { dismiss() }
                .foregroundStyle(.textSecondary)
                .padding(.bottom, 12)
        }
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DungeonBackgroundView())
    }
}

private struct HeroCardArtwork: View {
    let hero: Hero
    var body: some View {
        VStack(spacing: 14) {
            HeroSpriteView(hero: hero, size: 170)
                .frame(height: 170)
            Text(hero.name).font(.dungeonTitle).foregroundStyle(.textPrimary)
            Text("\(hero.race.displayName) · \(hero.heroClass.displayName) · LV \(hero.level)").font(.headline).foregroundStyle(.textSecondary)
            HStack(spacing: 10) {
                StatTile(icon: "internaldrive.fill", label: "Total moved",
                         value: hero.totalMBFreed >= 1024 ? String(format: "%.1f GB", hero.totalMBFreed / 1024) : String(format: "%.0f MB", hero.totalMBFreed),
                         tint: .gemEmerald)
                StatTile(icon: "bolt.fill", label: "Peak combo", value: Wording.inARow(hero.highestCombo), tint: .combatCrimson)
            }
            HStack(spacing: 10) {
                StatTile(icon: "photo.fill", label: "Photos", value: "\(hero.totalPhotosPurged)", tint: .questAmber)
                StatTile(icon: "video.fill", label: "Videos", value: "\(hero.totalVideosPurged)", tint: .videoSapphire)
            }
            Text("PurgeQuest")
                .font(.dungeonCaption.weight(.bold))
                .tracking(1.2)
                .foregroundStyle(.questAmber)
                .padding(.top, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: DungeonRadius.card)
                .fill(Color.dungeonStone)
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.questAmber.opacity(0.6), lineWidth: 1.5))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.questAmber.opacity(0.3), lineWidth: 1).padding(3))
        )
    }
}
