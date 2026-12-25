import SwiftUI

/// A line of an answer's explanation, and how strongly it reads.
struct QuizLine: Identifiable, Equatable {
    enum Tone: Equatable {
        case primary, secondary, accent
    }

    let text: String
    var tone: Tone = .primary

    var id: String { text }

    var colour: Color {
        switch tone {
        case .primary: PocketColor.textPrimary
        case .secondary: PocketColor.textSecondary
        case .accent: PocketColor.toolkit
        }
    }
}

/// How an answer shows (ADR 0378 D4): a mark says right or wrong, a green ✓ or a red ✗, and the headline
/// names the right answer, green when it was picked and in ink when it wasn't, a wrong pick starting it
/// with *It's* or *Here's*. The lines and pictures under it explain it by showing. *Hear it* plays the
/// answer, *Hear yours* the pick, and *Next* goes on.
///
/// The ✗ came after the phone (2026-12-19). A wrong answer's headline was as green as a right one's, with
/// only the ✓ missing, and Tomisin took wrong answers for right ones.
struct QuizAnswerCard<Extra: View>: View {
    let headline: String
    let wasRight: Bool
    var lines: [QuizLine] = []
    var after: [QuizLine] = []
    let isLast: Bool
    let hasYours: Bool
    let hearIt: () -> Void
    let hearYours: () -> Void
    /// On to the next question, and whether the answer moved the page as it came.
    let next: (_ pageMoved: Bool) -> Void
    @ViewBuilder var extra: () -> Extra

    @Environment(\.quizIsShort) private var isShort
    @Environment(\.quizPageScrolls) private var pageScrolls
    @Environment(\.quizTallestRow) private var tallestRow

    /// On its side the answer lays the page out again, and so it does where the neck's strings closed up to fit it.
    private var pageMoved: Bool { isShort || pageScrolls || tallestRow != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // The mark leads the first line: at AX5 a headline wraps to three, and centred, the ✗ sat beside
            // the middle one, apart from where the sentence starts.
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: wasRight ? "checkmark" : "xmark")
                    .font(.futura(.title3, weight: .bold))
                    .foregroundStyle(wasRight ? PocketColor.confirmText : PocketColor.wrongMark)
                    .accessibilityLabel(wasRight ? "Right" : "Wrong")
                // Its whole height, as the lines below take theirs: the page's spacer takes what's left, and
                // where a short page shared it out, AX5 cut *It's a minor 2nd* to *It's a min…*.
                Text(headline)
                    .font(.futura(.title2, weight: .bold))
                    .foregroundStyle(wasRight ? PocketColor.confirmText : PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(UITestHooks.quizHeadline)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(lines) { line in text(line) }
            extra()
            ForEach(after) { line in text(line) }
            buttons
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.surfaceStandard))
        // VoiceOver hears the answer as it shows: the mark's word, then the headline, which names the right
        // answer (D4).
        .onAppear { AccessibilityNotification.Announcement((wasRight ? "Right. " : "Wrong. ") + headline).post() }
    }

    private func text(_ line: QuizLine) -> some View {
        Text(line.text)
            .font(.futura(.subheadline))
            .foregroundStyle(line.colour)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { hearButtons; nextButton }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) { hearButtons }
                nextButton
            }
            // At AX5 on the SE the two side by side were wider than the screen, and took the page with them.
            VStack(alignment: .leading, spacing: 8) {
                hearButtons
                nextButton
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder private var hearButtons: some View {
        QuizPlayLabelButton(title: QuizCopy.hearIt, action: hearIt)
            .accessibilityIdentifier(UITestHooks.quizHearIt)
        if hasYours {
            QuizPlayLabelButton(title: QuizCopy.hearYours, action: hearYours)
                .accessibilityIdentifier(UITestHooks.quizHearYours)
        }
    }

    private var nextButton: some View {
        Button { next(pageMoved) } label: {
            Text(isLast ? QuizCopy.seeTheRound : QuizCopy.next)
                .font(.futura(.callout, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(PocketColor.background)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PocketColor.toolkitCTA))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(UITestHooks.quizNext)
    }
}

extension QuizAnswerCard where Extra == EmptyView {
    init(headline: String, wasRight: Bool, lines: [QuizLine] = [], after: [QuizLine] = [], isLast: Bool, hasYours: Bool,
         hearIt: @escaping () -> Void, hearYours: @escaping () -> Void, next: @escaping (Bool) -> Void) {
        self.init(headline: headline, wasRight: wasRight, lines: lines, after: after, isLast: isLast,
                  hasYours: hasYours, hearIt: hearIt, hearYours: hearYours, next: next) { EmptyView() }
    }
}

/// *Hear it* and *Hear yours*: a play mark and the words, on the quiet surface.
struct QuizPlayLabelButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text(title).font(.futura(.subheadline))
            } icon: {
                Image(systemName: "play.fill").font(.system(size: 12))
            }
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .foregroundStyle(PocketColor.textPrimary)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PocketColor.surfaceStandard))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }
}

/// A chord's notes as tiles under an answer (Triads and the chord-tone quizzes): the note's name over its part
/// in the chord, the one asked about outlined green, one the shape leaves out faded. With `play`, each tile on
/// the neck plays the chord and then its note, so the other tones can be heard beside the answer (Tomisin, on
/// the phone, 2026-12-19); a faded one has no place on the neck and stays quiet.
struct QuizToneTiles: View {
    struct Tile: Identifiable, Equatable {
        let id: Int
        let note: String
        let mark: String
        /// What VoiceOver calls its part: *the root*, *the ♭3rd*.
        var spoken = ""
        var isAnswer = false
        var isFaded = false
    }

    let tiles: [Tile]
    var caption: String?
    var play: ((Int) -> Void)?
    /// What VoiceOver says a tile that plays does.
    var hint = "Plays the chord, then this note"

    @Environment(\.dynamicTypeSize) private var typeSize

    /// The tiles share one row, but a key's six wrap three to a row at the accessibility sizes, where six
    /// in a row cut a chord's name to "…".
    private var rows: [[Tile]] {
        let perRow = typeSize.isAccessibilitySize && tiles.count > 4 ? 3 : max(tiles.count, 1)
        return stride(from: 0, to: tiles.count, by: perRow).map { Array(tiles[$0..<min($0 + perRow, tiles.count)]) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let caption {
                Text(caption).font(.futura(.footnote)).foregroundStyle(PocketColor.textSecondary)
            }
            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: 6) {
                    ForEach(row) { tile in cell(tile) }
                }
            }
        }
    }

    @ViewBuilder private func cell(_ tile: Tile) -> some View {
        if let play, !tile.isFaded {
            Button { play(tile.id) } label: { face(tile, plays: true) }
                .buttonStyle(.plain)
                .accessibilityLabel("\(tile.note), \(tile.spoken)")
                .accessibilityHint(hint)
                .accessibilityIdentifier(UITestHooks.quizTile(tile.id))
        } else {
            face(tile, plays: false)
                .accessibilityElement(children: .combine)
        }
    }

    private func face(_ tile: Tile, plays: Bool) -> some View {
        VStack(spacing: 0) {
            Text(tile.note).font(.futura(.headline))
            Text(tile.mark).font(.pocketMono(.caption)).foregroundStyle(PocketColor.textSecondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PocketColor.surfaceSubtle))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(tile.isAnswer ? PocketColor.confirm : Color.clear, lineWidth: 2)
        }
        .overlay(alignment: .topTrailing) {
            if plays {
                Image(systemName: "play.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(7)
                    .accessibilityHidden(true)
            }
        }
        .opacity(tile.isFaded ? 0.4 : 1)
        .contentShape(Rectangle())
    }
}
