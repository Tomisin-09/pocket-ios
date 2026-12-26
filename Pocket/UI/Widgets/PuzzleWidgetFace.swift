import AppIntents
import SwiftUI

/// **A puzzle, on the Home Screen** (ADR 0407): a question, up to four answers to tap, and then the right one. The small
/// widget has room for the question alone, so a tap on it goes on in Red Moon.
struct PuzzleWidgetFace: View {
    let showing: WidgetPuzzles.Showing?
    let look: WidgetLook
    let isWide: Bool

    var body: some View {
        Group {
            if let showing {
                if isWide { wide(showing) } else { small(showing) }
            } else {
                WidgetNothingYet(words: "Open Red Moon to get a puzzle here", look: look, ink: .toolkit)
            }
        }
        .foregroundStyle(PocketColor.textPrimary)
        .minimumScaleFactor(0.6)
        .dynamicTypeSize(...WidgetLook.largestTextWhenFull)
    }

    private func wide(_ showing: WidgetPuzzles.Showing) -> some View {
        HStack(spacing: 14) {
            picture(showing)
            Group {
                if showing.pick == nil { choices(showing.question) } else { answer(showing) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func small(_ showing: WidgetPuzzles.Showing) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            picture(showing)
            Group {
                if showing.pick == nil { title(showing.question) } else { headline(showing) }
            }
            .accessibilityHidden(true)
        }
    }

    // MARK: - The question

    @ViewBuilder private func picture(_ showing: WidgetPuzzles.Showing) -> some View {
        let question = showing.question
        Group {
            if let neck = question.neck {
                WidgetNeck(neck: neck, isAnswered: showing.pick != nil, look: look, dotSize: isWide ? 19 : 15)
            } else if let tile = question.tile {
                VStack(spacing: 0) {
                    Text(tile.text).font(.futura(size: isWide ? 46 : 34, weight: .bold))
                    Text(tile.line).font(.futura(.footnote))
                }
                .lineLimit(1)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 84, maxHeight: .infinity)
                .background(WidgetWash(outline: RoundedRectangle(cornerRadius: 16),
                                       color: look.color(.toolkitCircleWash)))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isWide ? Self.spoken(question) : Self.spoken(showing))
    }

    private func title(_ question: WidgetPuzzles.Question) -> some View {
        Text(question.title).font(.futura(.subheadline, weight: .bold)).lineLimit(1)
    }

    private func choices(_ question: WidgetPuzzles.Question) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            title(question).accessibilityHidden(true)       // the picture has said it
            ForEach(Array(stride(from: 0, to: question.choices.count, by: 2)), id: \.self) { first in
                HStack(spacing: 5) {
                    ForEach(first..<min(first + 2, question.choices.count), id: \.self) { chip($0, of: question) }
                }
            }
        }
    }

    private func chip(_ index: Int, of question: WidgetPuzzles.Question) -> some View {
        let choice = question.choices[index]
        return Button(intent: AnswerPuzzleIntent(question.id, pick: index)) {
            VStack(spacing: 0) {
                // Two words are always two lines: *Minor 3rd* fits on one here and *Major 2nd* doesn't.
                Text(choice.text.replacingOccurrences(of: " ", with: "\n"))
                    .font(.futura(choice.text.count > 3 ? .footnote : .headline, weight: .bold))
                    .lineLimit(choice.under == nil ? 2 : 1)
                if let under = choice.under {
                    Text(under).font(.futura(.caption2)).lineLimit(1).dynamicTypeSize(...WidgetLook.standardText)
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 38, maxHeight: .infinity)
            .background(PocketColor.ink.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.spoken)
    }

    // MARK: - The answer

    private func answer(_ showing: WidgetPuzzles.Showing) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                headline(showing)
                if let line = showing.question.line {
                    Text(line).font(.futura(.footnote)).lineLimit(2).dynamicTypeSize(...WidgetLook.standardText)
                }
            }
            .layoutPriority(1)      // the words before the space under them, or they shrink beside an empty gap
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.spokenAnswer(showing))
            Spacer(minLength: 4)
            Button(intent: NextPuzzleIntent(after: showing.question.id)) {
                Text("Next")
                    .font(.futura(.subheadline, weight: .bold))
                    .foregroundStyle(PocketColor.background)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(WidgetWash(outline: RoundedRectangle(cornerRadius: 12),
                                           color: look.color(.toolkitButton)))
            }
            .buttonStyle(.plain)
            .widgetAccentable()
        }
    }

    /// A ✓ or a ✗ and the right answer, in the colours a round shows them in (0378 D4).
    private func headline(_ showing: WidgetPuzzles.Showing) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: showing.isRight ? "checkmark" : "xmark")
                .foregroundStyle(showing.isRight ? PocketColor.confirmText : PocketColor.wrongMark)
            Text(showing.isRight ? showing.question.right : showing.question.wrong)
                .foregroundStyle(showing.isRight ? PocketColor.confirmText : PocketColor.textPrimary)
                .lineLimit(isWide && showing.question.line == nil ? 2 : 1)
                .minimumScaleFactor(0.55)       // or a long one loses its end a size up, on the smallest widget
        }
        .font(.futura(isWide ? .title3 : .subheadline, weight: .bold))
        .widgetAccentable()
    }

    // MARK: - What VoiceOver reads

    static func spoken(_ question: WidgetPuzzles.Question) -> String { "\(question.title). \(question.spoken)" }

    static func spokenAnswer(_ showing: WidgetPuzzles.Showing) -> String {
        let question = showing.question
        return [showing.isRight ? "Right. \(question.right)." : "Wrong. \(question.wrong).", question.line ?? ""]
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// The small widget is one thing to tap, so it says all of it. An answer with a line under it says what was asked, and
    /// one without has the question read first.
    static func spoken(_ showing: WidgetPuzzles.Showing) -> String {
        guard showing.pick != nil else { return spoken(showing.question) }
        let answer = spokenAnswer(showing)
        return showing.question.line == nil ? "\(spoken(showing.question)) \(answer)" : answer
    }
}
