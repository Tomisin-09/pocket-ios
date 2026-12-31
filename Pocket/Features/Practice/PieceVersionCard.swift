import SwiftUI

/// One version's card in **Versions** (ADR 0375 D1–D3). At its head, ✓ *In use* or how it relates to the one
/// in use (*Same notes, played another way*), with when it last changed. Then the piece drawn
/// (`PieceDrawing`): its own line, where it sits on the neck, 0373's green line once every note is named, and
/// the tab. Then the ways to work on it: **Name the notes**, **Play it another way**, and **Watch it on the
/// neck** when it has a note on the neck. An earlier version's **Use this version** and **Delete** go under
/// them, from the sheet, which owns what they do.
///
/// Drawn from the piece every time, never kept as text (**edit pieces, never the picture**).
struct PieceVersionCard<Earlier: View>: View {
    let piece: PieceTranscription
    let version: PieceVersion
    /// How it relates to the one in use (D3), or `nil` for the one in use.
    let relation: String?
    /// *Frets 5–8 · G to B strings* (D2).
    let whereItSits: String
    /// When it last changed.
    let date: String
    let chords: Bool
    let spelling: NoteSpelling
    /// Name the notes and Play it another way, or `nil` from the song map (D8).
    let onName: (() -> Void)?
    let onAnotherWay: (() -> Void)?
    /// Watch it on the neck, or `nil` when it has no note on the neck (ADR 0254 D2's gate).
    let onWatch: (() -> Void)?
    /// *Use this version* and *Delete*, for an earlier version.
    @ViewBuilder let earlier: Earlier

    private var isInUse: Bool { version == .inUse }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            head
            PieceDrawing(piece: piece, spelling: spelling, detail: AnyView(detail))
            if onName != nil || onAnotherWay != nil || onWatch != nil { actions }
            earlier
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.surfaceStandard))
        .overlay {
            // The one in use has a green edge (D1), the green of 0373's *All named*.
            if isInUse {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(PocketColor.confirmText.opacity(0.75), lineWidth: 2)
            }
        }
        // One container per card, so VoiceOver can move card to card.
        .accessibilityElement(children: .contain)
    }

    // MARK: - Head (D1, D3)

    /// ✓ *In use*, or the relation, with the date after it: on one line while they fit, the date under it
    /// when they don't.
    private var head: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                title
                Spacer(minLength: 8)
                dateText
            }
            VStack(alignment: .leading, spacing: 2) {
                title
                dateText
            }
        }
    }

    @ViewBuilder private var title: some View {
        if isInUse {
            Label("In use", systemImage: "checkmark.circle.fill")
                .font(.futura(.subheadline, weight: .bold))
                .foregroundStyle(PocketColor.confirmText)
                .accessibilityIdentifier("versions.inUse")
        } else if let relation {
            Text(relation)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("versions.relation.\(version.tag)")
        }
    }

    private var dateText: some View {
        Text(date)
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
    }

    // MARK: - Where it sits (D2)

    /// Under the piece's own line: where it sits, and the green line once every note is named. Before that,
    /// the piece's own line says *3 unnamed*, as on the Transcribe card (ADR 0374 D3).
    private var detail: some View {
        let caption = AllNamed.caption(piece.labels, chords: chords)
        return VStack(alignment: .leading, spacing: 2) {
            Text(whereItSits)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("versions.where.\(version.tag)")
            if caption.isAllNamed {
                AllNamedCaption(caption: caption, font: .futura(.footnote))
            }
        }
    }

    // MARK: - The ways to work on it (D2)

    /// All three on a line while they fit, else the two naming ones with Watch under them, else one under
    /// another (a small phone, large text), as the mockup let them wrap.
    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                nameButton
                anotherWayButton
                watchButton
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    nameButton
                    anotherWayButton
                }
                watchButton
            }
            VStack(alignment: .leading, spacing: 8) {
                nameButton
                anotherWayButton
                watchButton
            }
        }
        .font(.futura(.subheadline))
    }

    @ViewBuilder private var nameButton: some View {
        if let onName {
            Button("Name the notes", action: onName)
                .buttonStyle(.borderedInSheet)
                .tint(PocketColor.practice)
                .accessibilityIdentifier("versions.name.\(version.tag)")
        }
    }

    @ViewBuilder private var anotherWayButton: some View {
        if let onAnotherWay {
            Button("Play it another way", action: onAnotherWay)
                .buttonStyle(.borderedInSheet)
                .tint(PocketColor.textSecondary)
                .accessibilityHint("Makes a copy of this version and opens it on the neck, to place its notes "
                                   + "somewhere else")
                .accessibilityIdentifier("versions.another.\(version.tag)")
        }
    }

    @ViewBuilder private var watchButton: some View {
        if let onWatch {
            Button(action: onWatch) {
                Label(WatchOnNeckSheet.title, systemImage: WatchOnNeckSheet.symbol)
            }
            .buttonStyle(.borderedInSheet)
            .tint(PocketColor.textSecondary)
            .accessibilityIdentifier("versions.watch.\(version.tag)")
        }
    }
}
