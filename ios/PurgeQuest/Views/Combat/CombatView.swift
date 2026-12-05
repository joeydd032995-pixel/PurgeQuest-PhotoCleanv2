//
//  CombatView.swift
//  PurgeQuest
//

import SwiftUI
import SwiftData

struct CombatView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var heroes: [Hero]
    @Query private var quests: [Quest]

    @State private var combat = CombatViewModel()
    @State private var shakeOffset: CGFloat = 0
    @State private var fxTrigger: Int = 0
    @State private var confirmingExit = false
    /// Which game words have been explained, and the one being explained over the card on top right now.
    @State private var glossary = GlossaryStore.load()
    @State private var tipTerm: Glossary.Term? = nil
    /// Whether the swipe arrows have been seen. They show on the first card only, and not again.
    @State private var coachSeen = CoachMarkStore.hasSeen()
    /// Whether "Level up your look" has been opened or dismissed, and whether its sheet is up.
    @State private var lookOfferDone = LookOfferStore.isDone()
    @State private var showLevelUp = false
    /// The decision the Undo pill is offering to take back right now, if any.
    @State private var undoOffer: DecisionHistory.Entry? = nil
    /// The front card's drag, for the tear and the barrier at the screen's edges. Only `ScreenEdgeOverlay` reads it.
    @State private var dragModel = CardDragModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Room kept under a duplicate group for the Undo pill (44 pt tall, 12 pt off the bottom), so the pill never covers
    /// the group's Confirm button. Always kept while a group is up, so the pill coming and going moves nothing.
    private let undoPillReserve: CGFloat = 56

    var body: some View {
        ZStack {
            DungeonBackgroundView(intensity: dungeonIntensity, environment: diveEnvironment)
                // A new room eases the canvas once, by a spring with no bounce; under Reduce Motion it just changes.
                .animation(reduceMotion ? nil : .smooth(duration: 0.8), value: dungeonIntensity)
                .offset(x: shakeOffset)

            content
                .offset(x: shakeOffset)

            ParticleBurstView(trigger: combat.deleteFlashTrigger,
                              palette: [.combatCrimson, .questAmber, .questAmberDeep])
                .ignoresSafeArea()

            ParticleBurstView(trigger: combat.spareFlashTrigger,
                              palette: [.gemEmerald, .videoSapphire],
                              symbol: "shield.fill")
                .ignoresSafeArea()
        }
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showLevelUp) {
            if let hero = heroes.first {
                LevelUpLookView(hero: hero) { lookOfferDone = true }
            }
        }
        // A dive is full screen: the tab bar would sit over the card's buttons and invite a tab change
        // in the middle of a room. Leaving the dive brings it back.
        .toolbar(.hidden, for: .tabBar)
        .confirmationDialog("Leave this dive?", isPresented: $confirmingExit, titleVisibility: .visible) {
            Button("Leave dive", role: .destructive) { exit() }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("Nothing has been moved yet. The \(combat.markedCount) items you marked will be forgotten.")
        }
        .task {
            guard let hero = heroes.first else { return }
            // A dive can only deal with what the library shows. Without access it would find nothing and
            // report "All clear", so say what is wrong instead. (A hand-picked hunt reports its own.)
            if appState.pickedAssetIDs.isEmpty, !appState.photoAccess.canReview {
                combat.phase = .error(appState.photoAccess.message)
                return
            }
            // A hand-picked hunt (Photos picker on the dashboard) takes priority
            // over the automatic library sweep.
            if !appState.pickedAssetIDs.isEmpty {
                await combat.bootstrapPicked(assetIDs: appState.pickedAssetIDs, hero: hero, context: modelContext)
            } else {
                await combat.bootstrap(includeVideos: appState.includeVideos, videoOnly: appState.videoOnlyMode, focus: appState.diveFocus, scope: appState.dateScope, hero: hero, context: modelContext)
            }
        }
        .onChange(of: combat.screenShakeTrigger) { _, _ in
            shake()
        }
        // On `body`, not `fightingView`: that view is removed when the last card of a room is decided.
        // That also means this sees a room's first card arrive (nil to an id), at an unspecified moment
        // beside `fightingView`'s own `onAppear`. Only a card that was showing and is now decided counts as
        // "the word was seen", so the order of the two cannot mark a note explained before anyone read it.
        .onChange(of: combat.topItem?.id) { old, new in
            if old != nil, let shown = tipTerm { markExplained(shown) }
            // The first decision ends the arrows, and the Room note, which waited for them, may come on this card.
            if old != nil { dismissCoach() }
            tipTerm = new == nil ? nil : nextGlossaryTip()
        }
        // The Undo offer lasts `DiveRules.undoWindowSeconds` from each decision, and a new decision starts it
        // again. On `body` for the same reason as the observer above.
        .task(id: combat.decisionHistory.last?.recordedAt) {
            guard let entry = combat.decisionHistory.last else { undoOffer = nil; return }
            undoOffer = entry
            AccessibilityNotification.Announcement(Wording.undoAvailable(seconds: Int(DiveRules.undoWindowSeconds))).post()
            try? await Task.sleep(for: .seconds(DiveRules.undoWindowSeconds))
            if !Task.isCancelled { undoOffer = nil }
        }
    }

    /// "Not now": the offer goes and stays gone. The Hero tab keeps the same sheet.
    private func dismissLookOffer() {
        LookOfferStore.markDone()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { lookOfferDone = true }
    }

    /// Takes back the last decision (the Undo pill's action).
    private func undo() {
        guard let hero = heroes.first else { return }
        combat.undoLastDecision(hero: hero, context: modelContext)
    }

    /// How far down the dive is, for the canvas: 0 in the first room to 1 in the last (`LightSource.descent`). A tour
    /// launch can force it (`-UITestDepth`), because a screenshot cannot play four rooms first.
    private var dungeonIntensity: Double {
        if let tenths = UITestSupport.forcedDepthTenths {
            let clamped: Int = min(max(tenths, 0), 10)
            return Double(clamped) / 10
        }
        return LightSource.descent(room: combat.roomNumber, of: CombatViewModel.totalRoomsPerSession)
    }

    /// What the dive is clearing, for the canvas: the player's focus decides, and with none the dungeon theme may
    /// (`DiveEnvironment.resolve`). A tour launch can force it (`-UITestEnv`), because it cannot know which theme its
    /// synthetic library earns.
    private var diveEnvironment: DiveEnvironment {
        if let forced = UITestSupport.forcedEnvironment { return forced }
        return DiveEnvironment.resolve(focus: appState.diveFocus, theme: combat.theme)
    }

    @ViewBuilder
    private var content: some View {
        switch combat.phase {
        case .loading:
            loadingView
        case .empty:
            emptyView
        case .fighting:
            fightingView
        case .roomSummary, .purging:
            if let hero = heroes.first {
                RoomSummaryView(
                    combat: combat,
                    hero: hero,
                    quests: quests,
                    onContinue: { Task { await combat.skipRoom(hero: hero, context: modelContext, quests: quests) } },
                    onExit: { requestExit() },
                    showsLookOffer: LookOffer.shows(done: lookOfferDone),
                    onLevelUp: { showLevelUp = true },
                    onDismissLookOffer: { dismissLookOffer() }
                )
            }
        case .sessionComplete:
            sessionCompleteView
        case .defeated:
            defeatedView
        case .error(let msg):
            errorView(msg)
        }
    }

    private var loadingView: some View {
        VStack(spacing: 18) {
            ProgressView().tint(.questAmber).scaleEffect(1.4)
            Text(Wording.scanning(count: combat.scanCount))
                .font(.callout).foregroundStyle(.textSecondary)
            // The tab bar is hidden during a dive, so a scan that stalls needs its own way out.
            Button("Cancel") { exit() }
                .font(.callout.weight(.semibold))
                .foregroundStyle(.textSecondary)
                .frame(minHeight: 44)
                .padding(.top, 6)
        }
    }

    /// With a date range on, "nothing to review" may only mean nothing in those dates, so say so and
    /// offer the way out. Without one the screen is what it always was.
    private var emptyView: some View {
        let scope = appState.dateScope
        let access = appState.photoAccess
        return VStack(spacing: 16) {
            Image(systemName: "checkmark.seal")
                .font(.system(size: 64)).foregroundStyle(.gemEmerald)
            Text(scope.isActive ? "Nothing left in these dates" : access.emptyDiveTitle)
                .font(.dungeonTitle).foregroundStyle(.textPrimary)
                .multilineTextAlignment(.center)
            Text(scope.isActive
                 ? "\(scope.summary()) has nothing left to review.\nChange the dates from the Library."
                 : access.emptyDiveMessage)
                .font(.callout).foregroundStyle(.textSecondary).multilineTextAlignment(.center)
            Button("Back to Library") {
                exit()
            }
            .buttonStyle(.gold)
            if access == .limited {
                Button("Manage photo access") { SystemSettings.open() }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.textSecondary)
            }
            if scope.isActive {
                Button("Show all dates") {
                    appState.setDateScope(.all)
                    exit()
                }
                .font(.callout.weight(.semibold))
                .foregroundStyle(.textSecondary)
            }
        }
        .padding()
    }

    private var fightingView: some View {
        VStack(spacing: 12) {
            if combat.roomNumber == 1 {
                themeBanner
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
            }
            CombatHUD(
                heroHP: combat.heroCurrentHP,
                heroMaxHP: combat.heroMaxHP,
                combo: combat.combo,
                comboMultiplier: combat.comboMultiplier,
                progress: combat.progress,
                onExit: { requestExit() }
            )
            .padding(.horizontal, 14)
            .padding(.top, combat.roomNumber == 1 ? 0 : 8)

            if let term = tipTerm {
                GlossaryTip(term: term) {
                    markExplained(term)
                    tipTerm = nextGlossaryTip()
                }
                .padding(.horizontal, 14)
            }

            ZStack {
                // Not behind a duplicate group: that card sits higher to leave room for the Undo pill, and the card
                // behind would show its nameplate text under it. A group has no swipe, so it needs no stack.
                if let next = combat.nextItem, !combat.topItemIsGroup {
                    SwipeMediaCard(item: next, isFront: false, onDelete: {}, onSpare: {})
                        .padding(.horizontal, 36)
                        .padding(.vertical, 28)
                }
                if let top = combat.topItem, let hero = heroes.first {
                    if let group = combat.group(for: top) {
                        DuplicateGroupCard(group: group) { decisions in
                            combat.commitGroupDecisions(group, decisions: decisions, hero: hero, context: modelContext)
                        }
                        .id(top.id)
                        .transition(.scale.combined(with: .opacity))
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                        .padding(.bottom, 16 + undoPillReserve)
                    } else {
                        SwipeMediaCard(
                            item: top,
                            isFront: true,
                            isShade: combat.isShade(top),
                            comboTier: ComboTier(tenths: combat.comboMultiplier.tenths),
                            comboCue: combat.comboCue,
                            dragModel: dragModel,
                            onDelete: { combat.decideDelete(top, hero: hero) },
                            onSpare: {
                                if let hero = heroes.first { combat.decideSpare(top, hero: hero, context: modelContext) }
                            }
                        )
                        .id(top.id)
                        .transition(.scale.combined(with: .opacity))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The tear and the barrier, at the screen's own edges, above the card; nothing at rest.
            .overlay { ScreenEdgeOverlay(model: dragModel) }
            .overlay {
                if showCoach { CoachMarkOverlay().transition(.opacity) }
            }
            // Any touch or swipe on the first card puts the arrows away. They sit in an overlay that lets touches
            // through, and these gestures run alongside the card's own, so deciding works exactly as before.
            .simultaneousGesture(TapGesture().onEnded { dismissCoach() })
            .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { _ in dismissCoach() })

            // Duplicate groups resolve through their own per-copy controls.
            if !combat.topItemIsGroup {
                HStack(spacing: 16) {
                    decisionButton("Delete", symbol: "xmark", fill: .combatCrimsonDeep, edge: .combatCrimson,
                                   ink: .white, hint: "Mark this item for deletion") {
                        if let top = combat.topItem, let hero = heroes.first { combat.decideDelete(top, hero: hero) }
                    }
                    decisionButton("Keep", symbol: "checkmark.shield.fill", fill: .gemEmeraldDeep, edge: .gemEmerald,
                                   ink: .white, hint: "Keep this item. It stays in your library.") {
                        if let top = combat.topItem, let hero = heroes.first {
                            combat.decideSpare(top, hero: hero, context: modelContext)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
        }
        .onAppear { tipTerm = nextGlossaryTip() }
        // An overlay, so the pill coming and going never moves the card or the buttons. On a single card it sits
        // just above the Delete and Keep row (about 70 pt of row and margin, plus a gap). A duplicate group has
        // no such row, so there the pill drops to the bottom edge, in the room the group card leaves for it
        // (`undoPillReserve`). The first tour put the pill over the group's Confirm button, because the card then
        // filled the screen to the bottom.
        .overlay(alignment: .bottom) {
            if let offer = undoOffer, combat.canUndo() {
                UndoPill(kind: offer.kind, seconds: DiveRules.undoWindowSeconds, onUndo: undo)
                    .padding(.bottom, combat.topItemIsGroup ? 12 : 92)
                    .transition(reduceMotion ? .identity : .opacity)
            }
        }
    }

    /// One of the two decision buttons. Delete and Keep are made here from the same numbers, so they are always
    /// the same width and height (56 pt at least, more at larger text sizes) and neither is the quiet one. Both are
    /// filled with the deep shade and carry white text (7.2:1 or better in Dark, 9.4:1 in Light): the lighter Dark
    /// accents under white measured 4.24:1, and the theme's dark on-accent ink on deep green measured 2.15:1.
    private func decisionButton(
        _ title: String, symbol: String, fill: Color, edge: Color, ink: Color, hint: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(edge, lineWidth: 1))
                .litEdge(cornerRadius: DungeonRadius.card)
                .foregroundStyle(ink)
        }
        .accessibilityHint(hint)
    }

    // MARK: Game words, explained once

    /// The one word to explain over the card on top, if any: the room first, then an Elite or a Shade.
    private func nextGlossaryTip() -> Glossary.Term? {
        // Every note waits while the swipe arrows are up: one note on a card at a time. (The first tour build showed
        // the Elite note over the arrows on an Elite first card.)
        guard CoachMark.notesMayShow(arrowsShowing: showCoach) else { return nil }
        var visible: [Glossary.Term] = [.room]
        if let top = combat.topItem {
            if top.monsterType.isElite { visible.append(.elite) }
            if combat.isShade(top) { visible.append(.shade) }
        }
        return glossary.nextTip(among: visible)
    }

    /// Whether the swipe arrows are up: the first card of the first room, a single card (a duplicate group has its
    /// own buttons), and not seen before.
    private var showCoach: Bool {
        CoachMark.shows(isFirstCardOfDive: combat.isFirstCardOfDive, seen: coachSeen) && !combat.topItemIsGroup
    }

    /// Puts the arrows away for good. Touching the first card does not bring the Room note on at once: it waits
    /// for the next card.
    private func dismissCoach() {
        guard !coachSeen else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { coachSeen = true }
        CoachMarkStore.markSeen()
    }

    private func markExplained(_ term: Glossary.Term) {
        glossary = GlossaryStore.markSeen(term)
    }

    /// Dive-start banner naming the auto-detected dungeon theme.
    private var themeBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: combat.theme.symbol)
                .font(.headline.weight(.bold))
                .foregroundStyle(combat.theme.tintColor)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.dungeonStone))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(combat.theme.tintColor.opacity(0.5), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(combat.theme.displayName)
                    .font(.dungeonCaption.weight(.bold))
                    .foregroundStyle(.textPrimary)
                Text(combat.theme.tagline)
                    .font(.caption2)
                    .foregroundStyle(.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: DungeonRadius.card)
                .fill(Color.dungeonVoid.opacity(0.85))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(combat.theme.tintColor.opacity(0.45), lineWidth: 1))
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Dungeon theme: \(combat.theme.displayName). \(combat.theme.tagline)")
    }

    private var sessionCompleteView: some View {
        VStack(spacing: 16) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 56))
                .foregroundStyle(.questAmber)
                .frame(width: 116, height: 116)
                .background(
                    RoundedRectangle(cornerRadius: DungeonRadius.card)
                        .fill(Color.dungeonStone)
                        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.questAmber.opacity(0.6), lineWidth: 1))
                        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.questAmber.opacity(0.3), lineWidth: 1).padding(3))
                )
            Text("Dungeon Complete")
                .font(.dungeonTitle)
                .foregroundStyle(.textPrimary)
            VStack(spacing: 8) {
                summaryRow(label: "Photos deleted", value: "\(combat.sessionPhotosDeleted)", tint: .questAmber)
                summaryRow(label: "Videos deleted", value: "\(combat.sessionVideosDeleted)", tint: .videoSapphire)
                summaryRow(label: "Moved to Recently Deleted", value: ByteCountFormatter.string(fromByteCount: combat.sessionBytesFreed, countStyle: .file), tint: .gemEmerald)
                summaryRow(label: "XP earned", value: "+\(combat.sessionXP)", tint: .questAmber)
                summaryRow(label: "Gems earned", value: "+\(combat.sessionGems)", tint: .gemEmerald)
                if combat.diveBonusXP > 0 || combat.diveBonusGems > 0 {
                    summaryRow(label: "Dive bonus", value: "+\(combat.diveBonusXP) XP · +\(combat.diveBonusGems) gems", tint: .xpViolet)
                }
                summaryRow(label: "Peak combo", value: Wording.inARow(combat.peakCombo), tint: .combatCrimson)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone).overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1)))
            .padding(.horizontal, 24)

            if combat.hasMoreItems, let hero = heroes.first {
                Button {
                    combat.continueDeeper(hero: hero)
                } label: {
                    Label("Continue Deeper", systemImage: "arrow.down.to.line.compact")
                }
                .buttonStyle(.gold(fullWidth: true))
                .accessibilityHint("Start another pass without returning to the Library")
            }

            if combat.hasMoreItems {
                Button("Return to Library") {
                    exit()
                }
                .font(.headline)
                .padding(.vertical, 14).padding(.horizontal, 28)
                .background(
                    RoundedRectangle(cornerRadius: DungeonRadius.card)
                        .fill(Color.dungeonStone)
                        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
                )
                .foregroundStyle(Color.textPrimary)
            } else {
                Button("Return to Library") {
                    exit()
                }
                .buttonStyle(.gold)
            }
        }
        .padding()
    }

    private var defeatedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.slash.fill")
                .font(.system(size: 56))
                .foregroundStyle(.combatCrimson)
                .frame(width: 116, height: 116)
                .background(
                    RoundedRectangle(cornerRadius: DungeonRadius.card)
                        .fill(Color.dungeonStone)
                        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.combatCrimson.opacity(0.6), lineWidth: 1))
                        .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.combatCrimson.opacity(0.3), lineWidth: 1).padding(3))
                )
            Text("Salvage")
                .font(.dungeonTitle)
                .foregroundStyle(.textPrimary)
            Text("Your hero fell — but every confirmed deletion is already yours.")
                .font(.callout).foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 8) {
                summaryRow(label: "Photos deleted", value: "\(combat.sessionPhotosDeleted)", tint: .questAmber)
                summaryRow(label: "Videos deleted", value: "\(combat.sessionVideosDeleted)", tint: .videoSapphire)
                summaryRow(label: "Moved to Recently Deleted", value: ByteCountFormatter.string(fromByteCount: combat.sessionBytesFreed, countStyle: .file), tint: .gemEmerald)
                summaryRow(label: "XP secured", value: "+\(combat.sessionXP)", tint: .questAmber)
                summaryRow(label: "Gems secured", value: "+\(combat.sessionGems)", tint: .gemEmerald)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone).overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.gemEmerald.opacity(0.35), lineWidth: 1)))
            .padding(.horizontal, 24)

            if combat.lostBonusXP > 0 || combat.lostBonusGems > 0 || combat.releasedMarkedCount > 0 {
                VStack(spacing: 8) {
                    if combat.releasedMarkedCount > 0 {
                        summaryRow(label: "Marked, never confirmed", value: "\(combat.releasedMarkedCount) released unharmed", tint: .combatCrimson)
                    }
                    if combat.lostBonusXP > 0 || combat.lostBonusGems > 0 {
                        summaryRow(label: "Dive bonuses lost", value: "+\(combat.lostBonusXP) XP · +\(combat.lostBonusGems) gems", tint: .combatCrimson)
                    }
                    summaryRow(label: "Combo", value: "Reset to 1×", tint: .combatCrimson)
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonAsh.opacity(0.5)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.combatCrimson.opacity(0.5), lineWidth: 1)))
                .padding(.horizontal, 24)
            }

            if let hero = heroes.first, hero.gems >= CombatViewModel.rallyCostGems {
                Button {
                    combat.rally(hero: hero, context: modelContext)
                } label: {
                    Label("Rally for \(CombatViewModel.rallyCostGems) Gems", systemImage: "diamond.fill")
                }
                .buttonStyle(.gold(fullWidth: true))
                .padding(.horizontal, 24)
                .accessibilityHint("Spend gems to fully heal and resume the room")
            }

            Button("Return to Library") {
                exit()
            }
            .font(.headline)
            .padding(.vertical, 14).padding(.horizontal, 28)
            .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone).overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1)))
            .foregroundStyle(.textPrimary)
        }
        .padding()
    }

    private func summaryRow(label: String, value: String, tint: Color) -> some View {
        HStack {
            Text(label).foregroundStyle(.textSecondary)
            Spacer()
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(tint)
        }
    }

    private func errorView(_ msg: String) -> some View {
        let access = appState.photoAccess
        let blockedByAccess = !access.canReview
        return VStack(spacing: 16) {
            Image(systemName: blockedByAccess ? "lock.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 48)).foregroundStyle(.combatCrimson)
            Text(blockedByAccess ? access.title : "Something went wrong").font(.dungeonHeader).foregroundStyle(.textPrimary)
            Text(msg).font(.callout).foregroundStyle(.textSecondary).multilineTextAlignment(.center).padding(.horizontal, 24)
            if blockedByAccess, let action = access.actionTitle {
                Button(action) { fixAccess(access) }
                    .buttonStyle(.gold)
            }
            Button("Back to Library") { exit() }
                .padding(.vertical, 12).padding(.horizontal, 22)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone).overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1)))
                .foregroundStyle(.textPrimary)
        }
    }

    /// The error screen's button for a closed library: ask if access was never asked for (and leave the
    /// dive if it is granted, so the Library can start a fresh one), otherwise Settings is the only place
    /// to change it.
    private func fixAccess(_ access: PhotoAccess) {
        if access == .notAsked {
            Task {
                await appState.refreshPhotoAuth()
                if appState.photoAccess.canReview { exit() }
            }
        } else {
            SystemSettings.open()
        }
    }

    private func shake() {
        withAnimation(.linear(duration: 0.05)) { shakeOffset = -8 }
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.linear(duration: 0.05)) { shakeOffset = 8 }
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { shakeOffset = 0 }
        }
    }

    /// Leaving drops the cards marked in this room (nothing has been moved yet), so ask first, but only
    /// when there is something to lose.
    private func requestExit() {
        if combat.markedCount > 0 {
            confirmingExit = true
        } else {
            exit()
        }
    }

    private func exit() {
        try? modelContext.save()
        combat.endSessionActivity()
        appState.combatRequested = false
        appState.pickedAssetIDs = []
        appState.diveFocus = nil
        dismiss()
    }
}
