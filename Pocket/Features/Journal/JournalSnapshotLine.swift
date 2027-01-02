import SwiftUI

/// The immutable context snapshot — where the owner's achievement stood at write time. A **loop**
/// entry with neither a mastery nor a measured command tempo has nothing to show, so its row is
/// omitted rather than rendered as a dangling `— · —`. Its rating shows only when it recorded one,
/// as an exercise's does: since ADR 0359 a loop keeps no rating, and only a Done screen's note
/// records the run's (D5), so a missing one is *none given*, not *unrated*. The command keeps its
/// "not measured" dash (ADR 0039).
///
/// A **session** entry (ADR 0143) has no tempo of its own — it spans several units at several
/// tempos — so what it snapshotted is *what was practised*, and that is what renders here. An
/// **orphan** (owner deleted, relationship nullified) shows nothing at all.
///
/// Shared by the Journal's rows and the notes beside a run on an iPad (`RunSidePane`), so a note's snapshot is worded
/// in one place.
struct JournalSnapshotLine: View {
    let entry: JournalEntry
    var textStyle: Font.TextStyle = .caption
    /// The tap action for one of a **session** entry's practised-unit pills (ADR 0143), or `nil` for a unit that no
    /// longer resolves.
    var openUnit: (SessionUnitRef) -> (() -> Void)? = { _ in nil }

    @ViewBuilder var body: some View {
        switch entry.ownerKind {
        case .exercise:
            HStack(spacing: 8) {
                // With the move its Done screen made, when it made one (ADR 0348): `96 → 102 BPM`.
                let tempo = LoopProgressFormat.bpmLabel(entry.commandBpmAtEntry, movedTo: entry.commandBpmMovedTo,
                                                        notesPerBeat: entry.commandNotesPerBeatAtEntry)
                Text(tempo)
                    .font(.pocketMono(textStyle))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityLabel(LoopProgressFormat.spoken(tempo))
                // An exercise entry has snapshotted its mastery since ADR 0169 and the feed has
                // never drawn it — only the editor's Snapshot section did. Rendered **only when
                // present**, unlike the loop branch's paired readout: ADR 0169 deliberately did not
                // back-fill, so an unconditional `MasteryReadout` would hang an em-dash off every
                // entry written before it shipped.
                if entry.masteryAtEntry != nil {
                    MasteryReadout(mastery: entry.masteryAtEntry)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isStaticText)
        case .loop:
            if entry.masteryAtEntry != nil || entry.commandTempoAtEntry != nil
                || entry.commandTempoMovedTo != nil {
                HStack(spacing: 8) {
                    if entry.masteryAtEntry != nil {
                        MasteryReadout(mastery: entry.masteryAtEntry)
                    }
                    // With the move its Done screen made, when it made one (ADR 0348): `85% → 90%`.
                    let tempo = LoopProgressFormat.percentLabel(entry.commandTempoAtEntry,
                                                                movedTo: entry.commandTempoMovedTo)
                    Text((entry.masteryAtEntry != nil ? "· " : "") + tempo)
                        .font(.pocketMono(textStyle))
                        .foregroundStyle(PocketColor.textSecondary)
                        .accessibilityLabel(LoopProgressFormat.spoken(tempo))
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isStaticText)
            }
        case .session:
            SessionUnitChips(units: entry.practisedUnits, openAction: openUnit)
        case .metronome:
            // The click that was running (ADR 0160) — "96 BPM · 4/4 · ♫ · gentle withdrawal", in the
            // same mono caption an exercise's BPM uses. Nothing renders if the columns are missing,
            // which only an entry written by a future bug could manage.
            if let sitting = entry.metronomeContext {
                Text(sitting.summary)
                    .font(.pocketMono(textStyle))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        case .standalone, .orphan:
            // Two different meanings, one rendering, and deliberately so (ADR 0155 §2): a standalone
            // note never had a subject and an orphan *lost* one, but neither has anything to
            // snapshot. They share a branch, not an identity — the store can still tell them apart
            // the moment either wants its own treatment.
            EmptyView()
        }
    }
}
