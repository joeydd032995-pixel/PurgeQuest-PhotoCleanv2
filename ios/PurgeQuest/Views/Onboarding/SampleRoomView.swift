//
//  SampleRoomView.swift
//  PurgeQuest
//
//  The first room for a player the app cannot open the library for (sub-plan 1.5c): three bundled sample cards on
//  the same card the real dive deals, so they can see what swiping is before they allow anything.
//
//  It is deliberately a small view of its own and not the dive in disguise. It has no database context, no hero, no
//  view model and no photo-library code, so a decision here cannot be recorded, paid or deleted by construction.
//  SampleCardsTests reads this file and fails if any of those is wired in. A choice only moves to the next card.
//

import SwiftUI
import UIKit

struct SampleRoomView: View {
    /// Called when the player leaves, early or after the third card: the permission screen is shown again.
    let onDone: () -> Void

    @State private var index = 0
    @State private var arrowsSeen = false
    @State private var dragModel = CardDragModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let items: [MediaItem] = SampleCards.all.map(SampleRoomView.mediaItem)

    private var isDone: Bool { index >= items.count }

    var body: some View {
        ZStack {
            DungeonBackgroundView()
            VStack(spacing: 12) {
                header
                if isDone {
                    finished
                } else {
                    cardArea
                    captionLine
                    decisionButtons
                }
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 12) {
            Button(action: onDone) {
                Image(systemName: "xmark")
                    .font(.callout.weight(.bold))
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(Color.dungeonStone))
                    .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(Color.dungeonAsh, lineWidth: 1))
                    .foregroundStyle(.textPrimary)
            }
            .accessibilityLabel("Leave the sample cards")

            VStack(alignment: .leading, spacing: 2) {
                Text("Sample room")
                    .font(.headline)
                    .foregroundStyle(.textPrimary)
                Text(isDone ? "All three seen" : "Card \(index + 1) of \(items.count). Nothing here is real.")
                    .font(.caption)
                    .foregroundStyle(.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var cardArea: some View {
        ZStack {
            // The card behind, as in the dive.
            if index + 1 < items.count {
                SwipeMediaCard(item: items[index + 1], isFront: false, onDelete: {}, onSpare: {})
                    .padding(.horizontal, 36)
                    .padding(.vertical, 28)
            }
            SwipeMediaCard(
                item: items[index],
                isFront: true,
                dragModel: dragModel,
                onDelete: { next() },
                onSpare: { next() }
            )
            .id(items[index].id)
            .transition(.scale.combined(with: .opacity))
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay { ScreenEdgeOverlay(model: dragModel) }
        .overlay {
            if index == 0 && !arrowsSeen { CoachMarkOverlay().transition(.opacity) }
        }
        .simultaneousGesture(TapGesture().onEnded { arrowsSeen = true })
        .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { _ in arrowsSeen = true })
    }

    private var captionLine: some View {
        Text(items[index].caption)
            .font(.callout)
            .foregroundStyle(.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)
            .frame(minHeight: 44)
    }

    private var decisionButtons: some View {
        HStack(spacing: 16) {
            decisionButton("Delete", symbol: "xmark", fill: .combatCrimsonDeep, edge: .combatCrimson,
                           hint: "Pretend to delete this sample. Nothing is deleted.") { next() }
            decisionButton("Keep", symbol: "checkmark.shield.fill", fill: .gemEmeraldDeep, edge: .gemEmerald,
                           hint: "Pretend to keep this sample. Nothing is saved.") { next() }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private func decisionButton(
        _ title: String, symbol: String, fill: Color, edge: Color, hint: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(RoundedRectangle(cornerRadius: DungeonRadius.card).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: DungeonRadius.card).stroke(edge, lineWidth: 1.5))
                .foregroundStyle(Color.white)
        }
        .buttonStyle(.plain)
        .accessibilityHint(hint)
    }

    /// After the third card. The one thing to do is to go back to the permission screen, where their own library is.
    private var finished: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal")
                .font(.system(size: 64))
                .foregroundStyle(.gemEmerald)
            Text("That is how a room works")
                .font(.dungeonTitle)
                .foregroundStyle(.textPrimary)
                .multilineTextAlignment(.center)
            Text("These were samples, so nothing was deleted, kept or earned. Allow photo access and your own library becomes the rooms.")
                .font(.callout)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Button("Back to photo access", action: onDone)
                .buttonStyle(.gold(fullWidth: true))
                .padding(.horizontal, 24)
            Spacer()
        }
    }

    // MARK: - Behaviour

    /// Both choices do the same: show the next card. Nothing is stored, counted or paid.
    private func next() {
        arrowsSeen = true
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { index += 1 }
    }

    private static func mediaItem(_ card: SampleCards.Card) -> MediaItem {
        var item = MediaItem(
            id: card.id,
            kind: .photo,
            creationDate: Calendar.current.date(byAdding: .year, value: -card.yearsOld, to: Date()),
            pixelWidth: card.width,
            pixelHeight: card.height,
            durationSeconds: 0,
            estimatedBytes: card.bytes,
            isFavorite: false,
            playbackStyle: 0
        )
        item.monsterType = card.monster
        item.thumbnail = UIImage(named: card.assetName)
        return item
    }
}

private extension MediaItem {
    /// The sample that stands behind this card, for its caption.
    var caption: String { SampleCards.all.first { $0.id == id }?.caption ?? "" }
}
