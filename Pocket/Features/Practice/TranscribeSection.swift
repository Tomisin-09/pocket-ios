import SwiftUI

/// Active listening's **Transcribe** card (ADR 0374): one section for working a loop out by ear, where *Count
/// the notes* and *Saved on this loop* used to be. Its title says what it's for (*Transcribe this lick*), a
/// row of steps says where you are (*Count · Name · Tab*), and the rest is the piece, or what it will be.
///
/// - **Before a piece** (D2): a blank tab with *Your tab appears here*, what counting and naming make, the
///   passes counted this visit, and **Count the notes**, which opens the count sheet (D4).
/// - **With a piece** (D3): the piece drawn for reading (`PieceDrawing`, ADR 0234 D8), 0373's green line once
///   every note is named, the snags, *Watch it on the neck* (filled once all are named), **Name the notes**
///   (the only way in, 0234 D1) beside **Count again**, and **Versions**, where the other ways to play it
///   are kept (ADR 0375 D7).
/// - **In another key** (ADR 0305 D5) the names are the answer, so they're hidden, with the button that names
///   the notes in the key you hear, and *Count again* beside it: a count doesn't depend on the key.
///
/// Drawn from the stored piece every time, never kept as text (**edit pieces, never the picture**). The
/// Journal shows the piece in use under Pieces (ADR 0229), and the song map its tab (ADR 0232).
struct TranscribeSection: View {
    let loop: Loop
    /// The visit's count (ADR 0225), for the passes counted so far (D2).
    let counting: CountTheNotesModel
    let spelling: NoteSpelling
    /// Open the count sheet (D4): *Count the notes*, or *Count again* over a piece.
    let onCount: () -> Void
    /// Open Name the notes on the piece, at a note (0-based): the first, or a snag's (ADR 0234 D7).
    let onEdit: (Int) -> Void
    /// Open **Versions** (ADR 0233 D4). Offered once there's a piece, since *Play it another way* starts there
    /// (ADR 0375 D7).
    let onVersions: () -> Void
    /// Open *Watch it on the neck* (ADR 0254), or `nil` to leave it out: the host passes one only when
    /// there's something to watch (its D2).
    var onWatch: (() -> Void)?
    /// The key Active listening is playing in (ADR 0305). Shifted, the names are hidden: they're the answer.
    var heard = HeardKey(recording: .unknown, shift: 0)

    private var isChords: Bool { loop.loopType == .chords }

    var body: some View {
        // As you hear it (ADR 0305 D5): the names and the tab at the song's shift.
        let piece = loop.heardTranscription
        Section {
            // One card, as the mockup drew it: no dividers inside it but the one above Versions.
            TranscribeStepsView(steps: TranscribeCard.steps(labels: piece?.taps.map(\.label), chords: isChords))
                .listRowSeparator(.hidden)
            if let piece {
                if heard.isShifted {
                    hiddenNames(piece)
                } else {
                    saved(piece)
                }
            } else {
                beforeAPiece
            }
        } header: {
            Text(TranscribeCard.title(for: loop.loopType))
        } footer: {
            if piece != nil {
                Text(heard.isShifted ? heard.notKept : "The song map, its tab and the Journal's Pieces show this "
                     + "one. Other ways to play it live in Versions.")
                    .font(.futura(.caption))
            }
        }
    }

    // MARK: - Before a piece (D2)

    private var beforeAPiece: some View {
        VStack(alignment: .leading, spacing: 12) {
            // A Chords loop's piece is names by ear (0373 D7), so there's no tab to promise.
            if !isChords {
                BlankTabView(strings: TabLine.stringNames(openMidi: CountTheNotesModel.tunerTuning().openMidi))
            }
            Text(TranscribeCard.before(for: loop.loopType))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let line = TranscribeCard.passesSoFar(counting.passes.passes.count) {
                Text(line)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("transcribe.passesSoFar")
            }
            Button("Count the notes", action: onCount)
                .font(.futura(.subheadline, weight: .semibold))
                .buttonStyle(.bordered)
                .tint(PocketColor.practice)
                .accessibilityHint("Opens a sheet where you tap once for every note you hear")
                .accessibilityIdentifier("transcribe.count")
        }
        .padding(.vertical, 4)
        .listRowSeparator(.hidden)
    }

    // MARK: - With a piece (D3)

    @ViewBuilder private func saved(_ piece: PieceTranscription) -> some View {
        let caption = AllNamed.caption(piece.taps.map(\.label), chords: isChords)
        VStack(alignment: .leading, spacing: 10) {
            PieceDrawing(piece: piece, spelling: spelling)
            // Only once every note is named: before that, the piece's own line says *3 unnamed* (D3).
            if caption.isAllNamed {
                AllNamedCaption(caption: caption, font: .futura(.subheadline))
                    .accessibilityIdentifier("transcribe.allNamed")
            }
        }
        .listRowSeparator(.hidden)
        let snags = loop.snagsOnPiece
        if !snags.isEmpty {
            snagRows(snags)
                .listRowSeparator(.hidden)
        }
        // One row for the ways to work on the piece: as separate rows, the Form drew a divider between them
        // at an inset of its own.
        VStack(alignment: .leading, spacing: 10) {
            if let onWatch { watchButton(onWatch, filled: caption.isAllNamed) }
            pair(Button("Name the notes") { onEdit(0) }
                    .buttonStyle(.bordered)
                    .tint(PocketColor.practice)
                    .accessibilityIdentifier("count.saved.name"))
        }
        .font(.futura(.subheadline))
        .listRowSeparator(.hidden, edges: .top)
        // With one version too (ADR 0375 D7): *Play it another way* is in there.
        PieceVersionsRow(count: loop.keptTranscriptions.count + 1, action: onVersions)
            .font(.futura(.subheadline))
    }

    /// *Watch it on the neck* (ADR 0254), the width of the card. Filled once every note is named, when it's
    /// the next thing to do, the way the app fills a button (`practiceCTA` with `background` ink, 0373);
    /// quiet beside the naming before that.
    @ViewBuilder private func watchButton(_ action: @escaping () -> Void, filled: Bool) -> some View {
        let label = Label(WatchOnNeckSheet.title, systemImage: WatchOnNeckSheet.symbol)
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity)
        if filled {
            Button(action: action) { label.foregroundStyle(PocketColor.background) }
                .buttonStyle(.borderedProminent)
                .tint(PocketColor.practiceCTA)
                .accessibilityIdentifier("count.saved.watch")
        } else {
            Button(action: action) { label }
                .buttonStyle(.bordered)
                .tint(PocketColor.practice)
                .accessibilityIdentifier("count.saved.watch")
        }
    }

    /// A naming button with **Count again** after it, on one line while they fit and one under the other when
    /// they don't (a small phone, large text).
    private func pair(_ first: some View) -> some View {
        let again = Button("Count again", action: onCount)
            .buttonStyle(.bordered)
            .tint(PocketColor.textSecondary)
            .accessibilityHint("Opens the count. Saving a new pass keeps this one as an earlier version")
            .accessibilityIdentifier("transcribe.countAgain")
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                first
                again
            }
            VStack(alignment: .leading, spacing: 10) {
                first
                again
            }
        }
    }

    // MARK: - In another key (ADR 0305 D5)

    /// The piece's names are what you'd be working out, so they're hidden while you're shifted, along with
    /// everything drawn from them (the tab, the neck, the versions). What's left is the way to name it again
    /// here, *Count again*, and the plain word that those names aren't kept (the footer).
    @ViewBuilder private func hiddenNames(_ piece: PieceTranscription) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "eye.slash")
                .font(.title3)
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                let count = piece.taps.count
                let noun = isChords ? "chord" : "note"
                Text("\(Text("\(count) \(noun)\(count == 1 ? "" : "s")").bold()) · names hidden")
                    .font(.futura(.body))
                Text(heard.hiddenNames)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("count.saved.hidden")
        .listRowSeparator(.hidden)
        pair(Button(heard.nameButton) { onEdit(0) }
                .buttonStyle(.bordered)
                .tint(PocketColor.practice)
                .accessibilityIdentifier("count.saved.name"))
            .font(.futura(.subheadline))
            .listRowSeparator(.hidden)
    }

    // MARK: - Snags (ADR 0234 D7)

    /// **Snags on this piece**: where the player got stuck, each with the line they left, so coming back to
    /// a half-named lick starts from the note that stopped them. A snag made while playing the loop is here
    /// too, on the note it caught on. Tapping one opens Name the notes on it.
    private func snagRows(_ snags: [PieceSnag]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Snags on this piece")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
            ForEach(snags, id: \.snag.uid) { placed in
                Button {
                    if let note = placed.note { onEdit(note) }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        SnagCatch()
                            .stroke(PocketColor.oracle, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                            .frame(width: 16, height: 16)
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                            .accessibilityHidden(true)
                        Text(Self.words(for: placed, line: loop.line(forSnag: placed.snag.uid)?.text))
                            .font(.futura(.subheadline))
                            .foregroundStyle(PocketColor.textPrimary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .disabled(placed.note == nil)
            }
        }
        .accessibilityIdentifier("count.saved.snags")
    }

    /// "Note 12 · the line", or, with no line, what kind of snag it is. A snag too far from any note says
    /// when it is instead.
    nonisolated static func words(for placed: PieceSnag, line: String?) -> String {
        let place = placed.note.map { "Note \($0 + 1)" }
            ?? "At \(String(format: "%.1f", placed.snag.seconds)) s"
        let what = line ?? (placed.snag.markedWhileNaming == true ? "no line yet" : "snagged while playing")
        return "\(place) · \(what)"
    }
}
