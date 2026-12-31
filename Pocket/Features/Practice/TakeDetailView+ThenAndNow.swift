import SwiftUI

/// What *Then and now* opens with: the two to start on, and every take there is to choose from.
struct ThenAndNow {
    let pair: TakePair
    let takes: [TakeSide]
    /// The one the row names.
    let offer: TakeSide

    /// `nil` where there's no other take of what this is a take of, or nothing on this phone to play.
    @MainActor
    init?(_ take: Recording, among siblings: [Recording]) {
        let this = TakeSide(take)
        let others = take.others(in: siblings) { RecordingStore.fileSize(fileName: $0) != nil }.map(TakeSide.init)
        guard let offer = TakePair.offer(beside: this, from: others) else { return nil }
        self.offer = offer
        pair = TakePair(this, offer)
        takes = ([this] + others).sorted { $0.recorded > $1.recorded }
    }
}

/// The way from a take to an older one of the same thing (ADR 0397 D2).
extension TakeDetailView {
    @ViewBuilder var thenAndNowRow: some View {
        if let offer = thenAndNow?.offer {
            Button {
                player.stop()
                // Again on the tap: the take can have been renamed since the screen opened.
                thenAndNow = ThenAndNow(take, among: siblings)
                hearingBoth = thenAndNow != nil
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Then and now")
                            .font(.futura(.headline))
                            .foregroundStyle(PocketColor.textPrimary)
                        Text("Hear it beside \(offer.name), \(offer.recorded.formatted(date: .long, time: .omitted))")
                            .font(.futura(.subheadline))
                            .foregroundStyle(PocketColor.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .padding(12)
                .background(PocketColor.surfaceSubtle, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .accessibilityIdentifier(UITestHooks.thenAndNowRow)
        }
    }
}
