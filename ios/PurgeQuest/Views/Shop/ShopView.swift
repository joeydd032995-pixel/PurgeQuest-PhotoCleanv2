//
//  ShopView.swift
//  PurgeQuest
//

import SwiftUI
import SwiftData
import StoreKit

private enum ShopFilter: String, CaseIterable {
    case all = "All"
    case free = "Free"
    case video = "Video"
    case seasonal = "Seasonal"
    case skins = "Skins"
    case head = "Head"
    case armor = "Armor"
    case weapons = "Weapons"
    case staves = "Staves"
    case blades = "Blades & Bows"
    case shields = "Shields"
    case armorSets = "Armor Sets"
    case pets = "Pets"
    case effects = "FX"
    case upgrades = "Upgrades"
    case bundles = "Bundles"
}

struct ShopView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\CosmeticItem.priceGems)]) private var allCosmetics: [CosmeticItem]
    @Query private var heroes: [Hero]
    @Query private var achievements: [Achievement]

    @State private var filter: ShopFilter = .all
    @State private var purchaseError: String?
    @State private var infoMessage: String?
    @State private var isPurchasing: Bool = false
    @State private var store = StoreKitService.shared

    /// The item that just unlocked, so only its tile celebrates.
    @State private var unlockedItemID: String?
    /// Increments on every unlock; drives the shard burst on the winning tile.
    @State private var burstTick = 0
    /// Item held down for the full-size "wear it" preview; nil when idle.
    @State private var previewingItem: CosmeticItem?

    private var hero: Hero? { heroes.first }

    /// What the Armory lists. Helm, chest, legs and hands items are left out for now (see
    /// `CosmeticType.hiddenFromShop`); equipping and previewing look at this same list, so nothing
    /// hidden can be reached from here.
    private var cosmetics: [CosmeticItem] { allCosmetics.filter { $0.type.isSoldInShop } }

    /// Whether the Titan Blade's gating achievement has been earned.
    private var titanGateUnlocked: Bool {
        achievements.first { $0.id == DyeGate.titanWeaponAchievementID }?.isUnlocked ?? false
    }

    /// Currently equipped items, one per slot — the base outfit for tile previews.
    private var equippedItems: [CosmeticItem] { cosmetics.filter { $0.isEquipped } }

    /// The cheapest locked item just beyond the hero's gems — the next goal,
    /// given a subtle amber outline so it reads at a glance.
    private var nextGoalItemID: String? {
        filtered
            .filter { !$0.isUnlocked && $0.type != .upgrade && $0.priceGems > (hero?.gems ?? 0) && seasonalLockName(for: $0) == nil }
            .min(by: { $0.priceGems < $1.priceGems })?
            .id
    }

    /// Chips that only ever listed slots the Armory does not sell yet.
    private static let filtersForHiddenSlots: Set<ShopFilter> = [.head, .armor, .armorSets]

    /// The seasonal event running today, if any.
    private var activeEvent: SeasonalEvent? { SeasonalEventService.shared.activeEvent }

    /// The Seasonal chip only exists while an event is live.
    private var visibleFilters: [ShopFilter] {
        ShopFilter.allCases.filter {
            ($0 != .seasonal || activeEvent != nil) && !Self.filtersForHiddenSlots.contains($0)
        }
    }

    /// The event an unowned seasonal exclusive waits for, or nil when the item can be bought now.
    private func seasonalLockName(for item: CosmeticItem) -> String? {
        guard !item.isUnlocked,
              !SeasonalCatalog.isPurchasable(item.id, activeEventID: activeEvent?.id),
              let owner = SeasonalCatalog.event(owning: item.id) else { return nil }
        return owner.name
    }

    private var filtered: [CosmeticItem] {
        cosmetics.filter { c in
            switch filter {
            case .all: return true
            case .free: return c.priceGems == 0 || c.isUnlocked
            case .video: return c.isVideoThemed
            case .seasonal: return activeEvent?.exclusiveCosmeticIDs.contains(c.id) ?? false
            case .skins: return c.type == .skin
            case .head: return c.type == .head
            case .armor: return c.type == .armor
            case .weapons: return c.type == .weapon
            case .staves: return c.gearKind == .staff
            case .blades: return c.type == .weapon && c.gearKind != .staff
            case .shields: return c.type == .shield
            case .armorSets:
                return c.id.hasPrefix("armor.")
                    && (c.type == .head || c.type == .armor || c.type == .legs || c.type == .hands)
            case .pets: return c.type == .pet
            case .effects: return c.type == .effect
            case .upgrades: return c.type == .upgrade
            case .bundles: return false
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                filterBar
                contentSection
                Color.clear.frame(height: 30)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .scrollIndicators(.hidden)
        .background(DungeonBackgroundView())
        .overlay { previewLayer }
        .animation(.easeOut(duration: 0.2), value: previewingItem?.id)
        .task { await store.loadProducts() }
        .alert("Heads up", isPresented: purchaseErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(purchaseError ?? "")
        }
        .alert("Restored!", isPresented: infoMessageBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(infoMessage ?? "")
        }
    }

    // MARK: - Body sections (kept small so the type-checker stays fast)

    @ViewBuilder
    private var contentSection: some View {
        if filter == .bundles {
            storeKitSection
        } else {
            itemGrid
            if filter == .all { storeKitSection }
        }
    }

    private var itemGrid: some View {
        // Each column's cells align their tile to the top, so a tile with a one-line subtitle and its
        // neighbor with a two-line one share a top edge instead of centering on each other.
        LazyVGrid(columns: [GridItem(.flexible(), alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 12) {
            ForEach(filtered) { item in
                goalTile(for: item)
            }
        }
    }

    @ViewBuilder
    private var previewLayer: some View {
        if let item = previewingItem {
            GearPreviewOverlay(
                item: item,
                hero: hero,
                equipped: equippedItems,
                onClose: { previewingItem = nil }
            )
            .transition(.opacity)
        }
    }

    private var purchaseErrorBinding: Binding<Bool> {
        Binding(
            get: { purchaseError != nil },
            set: { if !$0 { purchaseError = nil } }
        )
    }

    private var infoMessageBinding: Binding<Bool> {
        Binding(
            get: { infoMessage != nil },
            set: { if !$0 { infoMessage = nil } }
        )
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Armory").font(.dungeonTitle).foregroundStyle(.textPrimary)
                Text("Spend storage gems on gear. Core gameplay stays free.")
                    .font(.caption).foregroundStyle(.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                GemCounterView(count: hero?.gems ?? 0)
                Button {
                    Task { await restore() }
                } label: {
                    Label("Restore", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.dungeonAsh, lineWidth: 1))
                        .foregroundStyle(.textSecondary)
                }
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(visibleFilters, id: \.self) { f in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { filter = f }
                    } label: {
                        Text(f.rawValue)
                            .font(.callout.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(filter == f ? AnyShapeStyle(Color.goldFill) : AnyShapeStyle(Color.dungeonStone))
                                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(filter == f ? Color.goldRim : Color.dungeonAsh, lineWidth: 1))
                            )
                            .foregroundStyle(filter == f ? .goldInk : .textPrimary)
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    // MARK: - StoreKit section

    @ViewBuilder
    private var storeKitSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "seal.fill").foregroundStyle(.questAmber)
                Text("Bundles")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.textPrimary)
                Spacer()
                if store.isLoading {
                    ProgressView().controlSize(.small)
                }
            }
            Text("Optional gem packs and cosmetic bundles.")
                .font(.caption).foregroundStyle(.textSecondary)

            if store.products.isEmpty && !store.isLoading {
                Text("App Store products will appear here once your StoreKit configuration is loaded in Xcode.")
                    .font(.footnote)
                    .foregroundStyle(.textSecondary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone))
            } else {
                VStack(spacing: 10) {
                    ForEach(store.products, id: \.id) { product in
                        IAPRow(product: product, isPurchasing: isPurchasing) {
                            await buy(product)
                        }
                    }
                }
            }
        }
        .padding(.top, 6)
    }

    // MARK: - Actions

    private func purchase(_ item: CosmeticItem) {
        guard let hero else { return }

        // Permanent upgrades: ownership lives on the hero record, never in
        // the equip slots. The Titan Blade needs its achievement earned first.
        if item.type == .upgrade {
            guard !item.isUnlocked else { return }
            guard titanGateUnlocked else {
                purchaseError = "Earn the Streak Warrior achievement (7-day streak) to buy the Titan Blade."
                HapticsService.shared.warning()
                return
            }
            if hero.gems >= item.priceGems {
                hero.gems -= item.priceGems
                item.isUnlocked = true
                hero.titanWeaponUnlocked = true
                celebrateUnlock(of: item)
            } else {
                purchaseError = "You need \(item.priceGems - hero.gems) more gems."
                HapticsService.shared.warning()
            }
            try? modelContext.save()
            return
        }

        if item.isUnlocked {
            for c in cosmetics where c.type == item.type { c.isEquipped = false }
            item.isEquipped = true
            if item.type == .skin { hero.equippedSkinID = item.id }
            HapticsService.shared.success()
        } else {
            if let eventName = seasonalLockName(for: item) {
                purchaseError = "\(item.name) returns with \(eventName)."
                HapticsService.shared.warning()
                return
            }
            if hero.gems >= item.priceGems {
                hero.gems -= item.priceGems
                item.isUnlocked = true
                celebrateUnlock(of: item)
            } else {
                purchaseError = "You need \(item.priceGems - hero.gems) more gems."
                HapticsService.shared.warning()
            }
        }
        try? modelContext.save()
    }

    /// Raises or reverts the full-size wear preview for a held tile.
    private func previewChange(_ item: CosmeticItem, holding: Bool) {
        previewingItem = holding ? item : nil
    }

    /// One Armory tile, built outside `body` to keep type-checking fast:
    /// wear preview gesture, unlock burst, and the next-goal outline.
    private func goalTile(for item: CosmeticItem) -> some View {
        let isGoal = item.id == nextGoalItemID
        let burstTrigger = unlockedItemID == item.id ? burstTick : 0
        let burstPalette: [Color] = item.isVideoThemed
            ? [.videoSapphire, .questAmber, .gemEmerald]
            : [.questAmber, .gemEmerald, .combatCrimson]
        let gateLocked = item.type == .upgrade && !titanGateUnlocked
        return CosmeticTile(
            item: item,
            gems: hero?.gems ?? 0,
            hero: hero,
            equipped: equippedItems,
            isGateLocked: gateLocked,
            seasonalLockEventName: seasonalLockName(for: item),
            onPreviewChange: { previewChange(item, holding: $0) },
            isNextGoal: isGoal
        ) {
            purchase(item)
        }
        .unlockBurst(trigger: burstTrigger, palette: burstPalette)
    }

    /// Marks the tile that just unlocked so its shard burst plays, and
    /// fires the multi-tap purchase haptic.
    private func celebrateUnlock(of item: CosmeticItem) {
        unlockedItemID = item.id
        burstTick += 1
        HapticsService.shared.comboBurst()
    }

    private func buy(_ product: Product) async {
        guard let hero else { return }
        isPurchasing = true
        defer { isPurchasing = false }
        let success = await store.purchase(product, applyGems: { gems in
            hero.gems += gems
            try? modelContext.save()
            HapticsService.shared.comboBurst()
        }, unlockCosmetics: { ids in
            for id in ids {
                if let target = cosmetics.first(where: { $0.id == id }) {
                    target.isUnlocked = true
                }
            }
            try? modelContext.save()
            HapticsService.shared.success()
        })
        if !success, let err = store.lastError {
            purchaseError = err
        }
    }

    private func restore() async {
        await store.restore()
        // Re-apply non-consumable cosmetic entitlements to local catalog.
        for raw in store.entitledProductIDs {
            guard let pid = StoreKitService.ProductID(rawValue: raw) else { continue }
            for cid in pid.unlocksCosmeticIDs {
                if let item = cosmetics.first(where: { $0.id == cid }) {
                    item.isUnlocked = true
                }
            }
        }
        try? modelContext.save()
        infoMessage = store.entitledProductIDs.isEmpty
            ? "No previous purchases were found on this Apple ID."
            : "Your previous purchases are unlocked."
    }
}

// MARK: - StoreKit row

private struct IAPRow: View {
    let product: Product
    let isPurchasing: Bool
    let onBuy: () async -> Void

    @State private var working: Bool = false

    private var isConsumable: Bool { product.type == .consumable }

    private var symbol: String {
        if product.id.contains("gems") { return "diamond.fill" }
        if product.id.contains("videoSlayer") { return "film.stack.fill" }
        if product.id.contains("aurora") { return "moon.haze.fill" }
        if product.id.contains("embers") { return "flame.fill" }
        return "seal.fill"
    }

    private var accent: Color {
        isConsumable ? .gemEmerald : .questAmber
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: DungeonRadius.card)
                    .fill(Color.dungeonStoneLight)
                Image(systemName: symbol)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(accent)
            }
            .frame(width: 52, height: 52)
            .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(product.displayName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                Text(product.description)
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Button {
                guard !working else { return }
                Task {
                    working = true
                    await onBuy()
                    working = false
                }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: DungeonRadius.chip)
                        .fill(accent)
                    if working || isPurchasing {
                        ProgressView().tint(.onAccent)
                    } else {
                        Text(product.displayPrice)
                            .font(.callout.weight(.heavy))
                            .foregroundStyle(.onAccent)
                            .monospacedDigit()
                    }
                }
                .frame(width: 88, height: 36)
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(accent.opacity(0.6), lineWidth: 1))
            }
            .disabled(working || isPurchasing)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: DungeonRadius.card)
                .fill(Color.dungeonStone)
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
        )
    }
}

private struct CosmeticTile: View {
    let item: CosmeticItem
    let gems: Int
    let hero: Hero?
    let equipped: [CosmeticItem]
    var isGateLocked: Bool = false
    /// Set for an unowned seasonal exclusive whose event is not running: the event it waits for.
    var seasonalLockEventName: String? = nil
    /// Reports hold/release so the Armory can raise and revert a full-size preview.
    var onPreviewChange: (Bool) -> Void = { _ in }
    /// The cheapest locked item just out of reach — drawn with a goal outline.
    var isNextGoal: Bool = false
    let onTap: () -> Void

    /// Tracks the hold so the preview overlay reverts the moment the finger lifts.
    /// True once the hold was recognized and the preview was raised.
    @State private var previewRaised = false

    /// Whether the mini avatar renders this slot; effects and upgrades aren't drawn on the figure.
    private var isWearable: Bool {
        switch item.type {
        case .skin, .head, .armor, .legs, .hands, .weapon, .shield, .pet: return true
        case .effect, .upgrade: return false
        }
    }

    /// The avatar's outfit with this tile's item swapped into its slot.
    private var previewEquipped: [CosmeticItem] {
        equipped.filter { $0.type != item.type } + [item]
    }

    /// Locked and priced beyond the hero's current gems — the tile dims,
    /// while its price tag stays fully visible.
    private var isUnaffordable: Bool {
        !item.isUnlocked && item.type != .upgrade && gems < item.priceGems && seasonalLockEventName == nil
    }

    // The tile is deliberately assembled from small, explicitly typed pieces:
    // as one expression, `body` outgrew the compiler's type-checking budget.
    var body: some View {
        Button(action: onTap) {
            tileContent
        }
        .buttonStyle(.plain)
        .onLongPressGesture(
            minimumDuration: 0.3,
            perform: { raisePreview() },
            onPressingChanged: { pressing in
                if !pressing { lowerPreview() }
            }
        )
        .accessibilityHint(isWearable ? "Hold to preview on your hero" : "")
    }

    /// Stage + labels over the price footer, on the status-bordered plate.
    private var tileContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            tileLabels
            tileFooter
        }
        .padding(12)
        .background(tileBackground)
    }

    /// Stage, name and subtitle — the part of the tile that dims when unaffordable.
    private var tileLabels: some View {
        Group {
            photoStage
            Text(item.name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
            Text(item.subtitle)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(2)
        }
        .opacity(isUnaffordable ? 0.5 : 1)
        .animation(.easeOut(duration: 0.25), value: isUnaffordable)
    }

    /// Price tag, plus the gem shortfall when the item is out of reach.
    private var tileFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            priceTag
            if isUnaffordable {
                shortfallLabel
            }
        }
    }

    /// Gems still needed to afford the item.
    private var gemShortfall: Int {
        item.priceGems - gems
    }

    private var shortfallLabel: some View {
        Text(Wording.moreGems(gemShortfall))
            .font(.caption2.weight(.bold).monospacedDigit())
            .foregroundStyle(Color.questAmber)
            .accessibilityLabel("You need \(gemShortfall) more gems")
    }

    // MARK: Plate and border

    /// Stone plate with the status border and an inner hairline.
    private var tileBackground: some View {
        RoundedRectangle(cornerRadius: DungeonRadius.card)
            .fill(Color.dungeonStone)
            .overlay(tileBorder)
            .overlay(tileInnerHairline)
    }

    /// Emerald when equipped, amber when it is the next goal, otherwise ash.
    private var tileBorder: some View {
        RoundedRectangle(cornerRadius: DungeonRadius.card)
            .stroke(borderColor, lineWidth: borderWidth)
            .animation(.easeOut(duration: 0.3), value: isNextGoal)
    }

    private var tileInnerHairline: some View {
        RoundedRectangle(cornerRadius: DungeonRadius.card)
            .stroke(innerHairlineColor, lineWidth: 1)
            .padding(2)
    }

    private var borderColor: Color {
        if item.isEquipped { return Color.gemEmerald.opacity(0.7) }
        if isNextGoal { return Color.questAmber.opacity(0.65) }
        return Color.dungeonAsh
    }

    private var borderWidth: CGFloat {
        isNextGoal && !item.isEquipped ? 1.5 : 1
    }

    private var innerHairlineColor: Color {
        item.isEquipped ? Color.gemEmerald.opacity(0.35) : Color.dungeonAsh.opacity(0.5)
    }

    /// Hold ~0.3 s to raise the full-size preview. `onPressingChanged(false)`
    /// fires on lift, drag-away, and cancellation alike, so every exit path
    /// reverts the overlay. Wearable items only.
    private func raisePreview() {
        guard isWearable, !previewRaised else { return }
        previewRaised = true
        HapticsService.shared.light()
        onPreviewChange(true)
    }

    private func lowerPreview() {
        guard previewRaised else { return }
        previewRaised = false
        onPreviewChange(false)
    }

    // MARK: Photo stage

    /// Wearable slots show a live mini-avatar preview wearing the item;
    /// non-wearable slots keep the large symbol on the stone backdrop.
    private var photoStage: some View {
        RoundedRectangle(cornerRadius: DungeonRadius.card)
            .fill(Color.dungeonStoneLight)
            .frame(height: 110)
            .overlay(
                RoundedRectangle(cornerRadius: DungeonRadius.card)
                    .stroke(Color.dungeonAsh, lineWidth: 1)
            )
            .overlay {
                if let hero, isWearable {
                    MiniAvatarView(hero: hero, equipped: previewEquipped, size: 150, isAnimated: false)
                        .frame(width: 88, height: 104)
                        .clipped()
                } else {
                    Image(systemName: item.iconName)
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(item.isVideoThemed ? AnyShapeStyle(Color.videoSapphire) : AnyShapeStyle(Color.questAmber))
                        .symbolRenderingMode(.hierarchical)
                }
            }
            .overlay(alignment: .topTrailing) {
                if item.isEquipped {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.gemEmerald)
                        .equippedGlow()
                        .padding(8)
                }
            }
    }

    @ViewBuilder
    private var priceTag: some View {
        if item.type == .upgrade {
            if item.isUnlocked {
                Label("Owned", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.bold))
                    .padding(.vertical, 6).padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.gemEmerald.opacity(0.18)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.gemEmerald.opacity(0.5), lineWidth: 1)))
                    .foregroundStyle(.gemEmerald)
            } else if isGateLocked {
                Label(DyeGate.requirementText(for: DyeGate.titanWeaponAchievementID), systemImage: "lock.fill")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .padding(.vertical, 6).padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.dungeonStoneLight).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.dungeonAsh, lineWidth: 1)))
                    .foregroundStyle(.textSecondary)
            } else {
                priceChip
            }
        } else if item.isEquipped {
            Label("Equipped", systemImage: "checkmark.seal.fill")
                .font(.caption.weight(.bold))
                .padding(.vertical, 6).padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.gemEmerald.opacity(0.18)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.gemEmerald.opacity(0.5), lineWidth: 1)))
                .foregroundStyle(.gemEmerald)
        } else if item.isUnlocked {
            Text("Tap to equip")
                .font(.caption.weight(.bold))
                .padding(.vertical, 6).padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.questAmber.opacity(0.18)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.questAmber.opacity(0.5), lineWidth: 1)))
                .foregroundStyle(.questAmber)
        } else if let eventName = seasonalLockEventName {
            Label("Returns with \(eventName)", systemImage: "calendar.badge.clock")
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .padding(.vertical, 6).padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.dungeonStoneLight).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.dungeonAsh, lineWidth: 1)))
                .foregroundStyle(.textSecondary)
        } else {
            priceChip
        }
    }

    private var priceChip: some View {
        HStack(spacing: 4) {
            Image(systemName: "diamond.fill").font(.caption2)
            Text("\(item.priceGems)").font(.caption.monospacedDigit().weight(.bold))
        }
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(gems >= item.priceGems ? Color.gemEmerald.opacity(0.18) : Color.dungeonStoneLight).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.gemEmerald.opacity(0.5), lineWidth: 1)))
        .foregroundStyle(gems >= item.priceGems ? .gemEmerald : .textSecondary)
    }
}

// MARK: - Long-press wear preview

/// Full-size "what would this look like on me" overlay raised while a tile is
/// held down. Purely visual — nothing is equipped, and lifting the finger
/// dismisses it.
private struct GearPreviewOverlay: View {
    let item: CosmeticItem
    let hero: Hero?
    let equipped: [CosmeticItem]
    let onClose: () -> Void

    private var previewEquipped: [CosmeticItem] {
        equipped.filter { $0.type != item.type } + [item]
    }

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.dungeonVoid.opacity(0.88))
                .ignoresSafeArea()

            VStack(spacing: 16) {
                if let hero {
                    CharacterAvatarView(hero: hero, equipped: previewEquipped, size: 280)
                        .frame(maxHeight: 400)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }

                VStack(spacing: 6) {
                    Label("Preview", systemImage: "eye.fill")
                        .font(.caption.weight(.bold))
                        .tracking(1)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: DungeonRadius.chip).fill(Color.questAmber.opacity(0.16)).overlay(RoundedRectangle(cornerRadius: DungeonRadius.chip).stroke(Color.questAmber, lineWidth: 1)))
                        .foregroundStyle(.questAmber)
                    Text(item.name)
                        .font(.dungeonHeader)
                        .foregroundStyle(.textPrimary)
                        .multilineTextAlignment(.center)
                    Text("Release or tap anywhere to close — nothing is equipped.")
                        .font(.caption)
                        .foregroundStyle(.textSecondary)
                    Button("Done", action: onClose)
                        .buttonStyle(.gold)
                        .accessibilityHint("Closes the preview")
                }
                .padding(.horizontal, 24)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onClose() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Preview of \(item.name) on your hero. Release or tap to close.")
    }
}
