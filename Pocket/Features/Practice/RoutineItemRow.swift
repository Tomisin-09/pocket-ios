import SwiftUI

/// One block of a routine (ADR 0066): its number, what kind of thing it is, its name, and the line under it. Read-only
/// display: the editor owns reorder and delete. The words are `RoutineBlockLine`'s.
///
/// A unit block's *kind* (Focus/Warm-up/Play) follows from what was picked — an exercise or
/// a loop is focused work, an ear-training loop a warm-up, an improvise loop or a song a play
/// block (`RoutineUnitPick.block(order:)`) — and this row neither shows nor edits it; only a
/// rest is drawn as one. There's no category-picker to juggle across two entity types (it
/// collided with the exercise template names, e.g. a "Warm-up" template vs a warm-up block).
struct RoutineItemRow: View {
    let item: RoutineItem
    /// 1-based position in the routine, shown as a leading number so the sequence is clear at a
    /// glance (ADR 0071). `nil` hides it (e.g. contexts that don't want numbering).
    var number: Int?
    /// Whether to show the read-only `×N` repeat badge (ADR 0076). The editor turns it off because it
    /// shows its own always-visible, tappable `×N` **chip** in the same slot instead.
    var showsRepsBadge: Bool = true
    var wording = RoutineBlockLine.Wording.run

    var body: some View {
        // Made here and not in `init`, so the row still redraws when the block or its unit changes.
        RoutineBlockLineRow(line: RoutineBlockLine(item, wording: wording), number: number,
                            showsRepsBadge: showsRepsBadge)
    }
}

/// The row itself, for a block that may not be in the library: the preview of a routine you were sent lists what will
/// land before anything has (ADR 0393 D2).
struct RoutineBlockLineRow: View {
    let line: RoutineBlockLine
    var number: Int?
    var showsRepsBadge: Bool = true
    @Environment(\.dynamicTypeSize) private var textSize

    /// At the accessibility text sizes the words go under the number and the symbol, and have the whole row: beside them
    /// *Command* was broken in two on every block (ADR 0440 D7).
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                if let number {
                    Text("\(number)")
                        .font(.pocketMono(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .frame(minWidth: 18, alignment: .trailing)
                }
                icon
                if !textSize.isAccessibilitySize { words }
                Spacer(minLength: 4)
                badges
            }
            if textSize.isAccessibilitySize { words }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        // `children: .combine` swallows the badges' own labels, so the record state has to be said
        // here or it is invisible to VoiceOver — the badge is the only thing telling these blocks
        // apart in the list.
        .accessibilityLabel("\(line.title). \(line.detail ?? "")\(line.recordsTake ? ". Records a take" : "")")
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(line.title)
                .font(.futura(.body))
                .foregroundStyle(line.kind == .skipped ? PocketColor.textSecondary : PocketColor.textPrimary)
            if let detail = line.detail {
                Text(detail)
                    .font(.futura(.caption))
                    .foregroundStyle(line.kind == .unit ? PocketColor.practice : PocketColor.textSecondary)
            }
        }
    }

    @ViewBuilder private var badges: some View {
        // Drawn whatever `showsRepsBadge` says: the editor has its own chip in the repeat badge's place and none
        // for this, so hiding it there would hide the flag on the one screen where it's set (ADR 0179).
        if line.recordsTake {
            Image(systemName: "waveform")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.practice)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(Capsule().fill(PocketColor.practiceCardWash))
        }
        if showsRepsBadge && line.repeats {
            Text("×\(line.reps)")
                .font(.pocketMono(.caption))
                .foregroundStyle(PocketColor.practice)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(Capsule().fill(PocketColor.practiceCardWash))
                .accessibilityLabel("Repeats \(line.reps) times")
        }
    }

    /// A small type glyph — the exercise's template icon, a loop/rest symbol — washed in the
    /// practice tint (a rest is muted). Keeps the routine's rhythm scannable at a glance.
    private var icon: some View {
        Image(systemName: line.symbolName)
            .font(.futura(.body))
            .foregroundStyle(line.kind == .unit ? PocketColor.practice : PocketColor.textSecondary)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
            .frame(width: 34, height: 34)
            .background(Circle().fill(line.kind == .unit ? PocketColor.practiceCircleWash : PocketColor.barPlayed))
    }
}
