//
//  OnboardingView.swift
//  PurgeQuest
//
//  Two screens, then the first room (sub-plan 1.5b): the promise, and the photo permission. There is nothing to
//  choose here. Race, class and look arrive later as "Level up your look" (1.5a), and the hero is made with its
//  defaults when the last plate is pressed. What the plate says on each screen is `FirstRunFlow`'s rule, which the
//  Linux harness checks. A player who has said no to photo access is offered three sample cards (1.5c) from the
//  permission screen, and Settings stays the way to their own library.
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @State private var pageIndex: Int = 0
    @State private var requestingPermission: Bool = false
    @State private var showingSamples: Bool = false

    private var step: FirstRunFlow.Step {
        FirstRunFlow.steps[min(max(pageIndex, 0), FirstRunFlow.steps.count - 1)]
    }

    var body: some View {
        ZStack {
            DungeonBackgroundView()

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    ForEach(0..<FirstRunFlow.steps.count, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(i == pageIndex ? Color.questAmber : Color.dungeonAsh)
                            .frame(width: i == pageIndex ? 24 : 8, height: 6)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: pageIndex)
                    }
                }
                .padding(.top, 16)

                // The pager can be swiped as well as stepped with the plate. Both screens are always reachable:
                // the way past the permission screen is the plate, and it only exists once the library can be read.
                TabView(selection: $pageIndex) {
                    promisePage.tag(0)
                    permissionPage.tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: pageIndex)

                bottomBar
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
        }
        // The sample cards (sub-plan 1.5c): a player the app cannot open the library for sees what swiping is, and
        // the permission screen is under them when they leave.
        .fullScreenCover(isPresented: $showingSamples) {
            SampleRoomView { showingSamples = false }
        }
    }

    // MARK: - Pages

    /// The promise is the loudest text on the screen: it is what the player is here for.
    private var promisePage: some View {
        VStack(spacing: 22) {
            Spacer()
            WordmarkView()
            EmblemView()
                .frame(maxWidth: 180)
            VStack(spacing: 10) {
                Text("Reclaim your storage.")
                    .font(.dungeonTitle)
                    .foregroundStyle(.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("Your photos and videos hide as monsters.\nSwipe to decide what stays.")
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }

    private var permissionPage: some View {
        let access = appState.photoAccess
        return VStack(spacing: 22) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .foregroundStyle(.questAmber)
            Text("Allow photo access")
                .font(.dungeonHeader)
                .foregroundStyle(.textPrimary)
            Text("PurgeQuest reads your photo library to find clutter. Items you choose to delete are moved to **Recently Deleted** in Photos. You can restore them for 30 days.")
                .font(.callout)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            statusChip(access)
            permissionAction(access)
            if FirstRunFlow.offersSamples(on: .permission, access: access) {
                Button(FirstRunFlow.sampleControlTitle) { showingSamples = true }
                    .buttonStyle(.plain)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.textPrimary)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 44)
                    .background(DungeonPanelBackground())
            }
            Spacer()
        }
    }

    /// What the player can do about the current access. When it is open there is nothing to do here and
    /// "Enter the Dungeon", in the bottom bar, is the one plate. Otherwise this is the one plate, so the page
    /// never shows two.
    @ViewBuilder
    private func permissionAction(_ access: PhotoAccess) -> some View {
        switch access {
        case .notAsked:
            Button {
                Task {
                    requestingPermission = true
                    await appState.refreshPhotoAuth()
                    requestingPermission = false
                }
            } label: {
                HStack {
                    if requestingPermission { ProgressView() }
                    Text("Allow photo access")
                }
            }
            .buttonStyle(.gold(fullWidth: true))
            .padding(.horizontal, 24)
            .disabled(requestingPermission)
        case .denied:
            VStack(spacing: 10) {
                Button("Open Settings") { SystemSettings.open() }
                    .buttonStyle(.gold(fullWidth: true))
                Text("Turn on Photos for PurgeQuest, then come back. This page updates by itself.")
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
        case .restricted:
            Text(access.message)
                .font(.caption)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        case .limited:
            Button("Allow more photos") { SystemSettings.open() }
                .buttonStyle(.plain)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.textPrimary)
                .padding(.horizontal, 20)
                .frame(minHeight: 44)
                .background(DungeonPanelBackground())
        case .full:
            EmptyView()
        }
    }

    private func statusChip(_ access: PhotoAccess) -> some View {
        let (symbol, tint): (String, Color) = {
            switch access {
            case .full: return ("checkmark.circle.fill", .gemEmerald)
            case .limited: return ("exclamationmark.triangle.fill", .questAmber)
            case .denied, .restricted: return ("xmark.circle.fill", .combatCrimson)
            case .notAsked: return ("circle.dashed", .textSecondary)
            }
        }()
        return Label(access.chipText, systemImage: symbol)
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(tint.opacity(0.15)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(tint.opacity(0.5), lineWidth: 1)))
            .foregroundStyle(tint)
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        let plate = FirstRunFlow.plate(on: step, access: appState.photoAccess)
        return HStack {
            if pageIndex > 0 {
                Button {
                    withAnimation { pageIndex = max(0, pageIndex - 1) }
                } label: {
                    Text("Back").foregroundStyle(.textSecondary)
                }
            }
            Spacer()
            // While the library is closed, the permission page's own button is the one plate on screen.
            if let title = plate.title {
                Button {
                    advance(plate)
                } label: {
                    Text(title)
                }
                .buttonStyle(.gold)
            }
        }
        // Keeps the page from jumping when the plate appears and disappears.
        .frame(minHeight: 52)
    }

    private func advance(_ plate: FirstRunFlow.Plate) {
        switch plate {
        case .next:
            withAnimation { pageIndex = min(pageIndex + 1, FirstRunFlow.steps.count - 1) }
        case .enterTheDungeon:
            enterTheDungeon()
        case .noPlate:
            break
        }
    }

    /// Ends onboarding and opens the first room. The launch task ran before this screen was shown, so on a first
    /// run it made a default hero, and after "Reset all PurgeQuest data" it left the store empty: provision again so
    /// the hero and every seed are there when the main tabs appear. The room itself is opened by the Library, once
    /// it is on screen (see `AppState.firstRoomPending`).
    private func enterTheDungeon() {
        GameDataService.provision(in: modelContext)
        appState.firstRoomPending = true
        appState.completeOnboarding()
    }
}
