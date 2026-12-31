import SwiftUI

/// A bar of eighths over their counts (ADR 0431 D3): an arrow for the way the hand goes, or a dot on the keys, in a deeper
/// colour where it's louder. **Yours** answers a tap; a strum's is still, and its line says the same in words.
struct BandRhythmSlots: View {
    let slots: [OwnRhythm.Slot]
    let sound: ChordSound
    let beatsPerBar: Int
    var tap: ((Int) -> Void)?
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .callout) private var slotHeight: CGFloat = 58

    private var isInEighths: Bool { OwnRhythm.slotsPerBeat(beatsPerBar: beatsPerBar) == 1 }

    /// Up to eight to a row, then six; at the accessibility sizes two beats, or the three eighths of a group.
    private var perRow: Int {
        if typeSize.isAccessibilitySize { return isInEighths && slots.count.isMultiple(of: 3) ? 3 : 4 }
        return slots.count > 8 ? 6 : max(1, slots.count)
    }

    var body: some View {
        Grid(horizontalSpacing: 3, verticalSpacing: 3) {
            ForEach(Array(stride(from: 0, to: slots.count, by: perRow)), id: \.self) { first in
                GridRow {
                    ForEach(first..<min(first + perRow, slots.count), id: \.self) { index in
                        if let tap {
                            Button {
                                tap(index)
                                haptic(.light)
                            } label: {
                                slot(index)
                            }
                            .buttonStyle(.plainInSheet)
                            .accessibilityLabel(spoken(index))
                            .accessibilityValue(slots[index].spoken)
                            .accessibilityIdentifier("rhythmSlot\(index)")
                        } else {
                            slot(index)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, -8)               // Wider than the words over them: eight are 40 points each on a phone.
        .accessibilityElement(children: tap == nil ? .ignore : .contain)
        .accessibilityHidden(tap == nil)
    }

    private func slot(_ index: Int) -> some View {
        let slot = slots[index]
        let isDown = index.isMultiple(of: 2)
        return VStack(spacing: 6) {
            Image(systemName: sound == .keys ? "circle.fill" : isDown ? "arrow.down" : "arrow.up")
                .font(sound == .keys ? .caption : .body.weight(.bold))
                .frame(maxHeight: .infinity)
                .opacity(slot == .out ? 0 : 1)
            Text(count(index))
                .font(.futura(.footnote))
                .lineLimit(1)
        }
        .foregroundStyle(ink(slot))
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .frame(height: slotHeight)
        .background(RoundedRectangle(cornerRadius: 9).fill(fill(slot)))
        .contentShape(Rectangle())
    }

    private func ink(_ slot: OwnRhythm.Slot) -> Color {
        switch slot {
        case .out: PocketColor.textSecondary
        case .played: PocketColor.textPrimary
        case .louder: PocketColor.background
        }
    }

    private func fill(_ slot: OwnRhythm.Slot) -> Color {
        switch slot {
        case .out: PocketColor.surfaceSubtle
        case .played: wash
        case .louder: tint
        }
    }

    /// *1 & 2 &*, or in 6/8 each eighth's number.
    private func count(_ index: Int) -> String {
        if isInEighths { return "\(index + 1)" }
        return index.isMultiple(of: 2) ? "\(index / 2 + 1)" : "&"
    }

    private func spoken(_ index: Int) -> String {
        if isInEighths { return "Beat \(index + 1)" }
        return index.isMultiple(of: 2) ? "Beat \(index / 2 + 1)" : "The and of \(index / 2 + 1)"
    }
}
