import SwiftUI

/// Over each part of a guide: *How to work it out*, *See every interval*, *Why it works*.
struct QuizGuideHeading: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.futura(.headline, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 16)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Over some of a part's choices: *Root on this string*, *With a major 3rd*.
struct QuizGuideLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.top, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The card a tip is on, and *Why it works*.
struct QuizGuideCard<Content: View>: View {
    var spacing: CGFloat = 4
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content() }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceSubtle))
    }
}

/// A paragraph on a card.
struct QuizGuideParagraph: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A way to work an answer out: its name, how, and where there's something to hear, a button.
struct QuizGuideTip: View {
    let tip: QuizGuide.Tip
    let hear: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        QuizGuideCard {
            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title)
                    .font(.futura(.subheadline, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                QuizGuideParagraph(text: tip.text)
            }
            .accessibilityElement(children: .combine)
            if !tip.table.isEmpty { table }
            if let more = tip.more { QuizGuideParagraph(text: more).padding(.top, 5) }
            if let title = tip.hear { QuizPlayLabelButton(title: title, wraps: true, action: hear).padding(.top, 5) }
        }
    }

    /// Two columns, or one under the other at the accessibility sizes, where side by side a scale's name broke mid-word.
    @ViewBuilder private var table: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(tip.table, id: \.name) { row in
                    VStack(alignment: .leading, spacing: 0) {
                        name(row)
                        QuizGuideParagraph(text: row.value)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        } else {
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 14, verticalSpacing: 2) {
                ForEach(tip.table, id: \.name) { row in
                    GridRow {
                        name(row).accessibilityLabel("\(row.name): \(row.value)")
                        QuizGuideParagraph(text: row.value).accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private func name(_ row: QuizGuide.Row) -> some View {
        Text(row.name).font(.futura(.subheadline)).foregroundStyle(PocketColor.textPrimary)
    }
}

/// Something to tap in a guide: an interval, a kind of chord, a move. The one last tapped wears the puzzles' wash and
/// outline. Every tap plays, on that one too.
struct QuizGuideChoice<Label: View>: View {
    /// What a UI test finds it by.
    let name: String
    let isChosen: Bool
    var alignment: Alignment = .center
    var height: CGFloat = 46
    let spoken: String
    let choose: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Button(action: choose) {
            label()
                .padding(.horizontal, alignment == .center ? 4 : 11)
                .padding(.vertical, 6)
                // As tall as the tallest in its row: C♯ has two names and C one.
                .frame(maxWidth: .infinity, minHeight: height, maxHeight: .infinity, alignment: alignment)
                .background(shape.fill(isChosen ? PocketColor.toolkitCircleWash : PocketColor.surfaceStandard))
                .overlay { shape.strokeBorder(isChosen ? PocketColor.toolkit : Color.clear, lineWidth: 2) }
                .contentShape(shape)
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint("Plays it")
        .accessibilityIdentifier(UITestHooks.quizGuideChoice(name))
    }
}

/// A choice's words: its name, and a smaller line under it.
struct QuizGuideWords: View {
    let name: String
    var line: String?
    let isChosen: Bool
    var alignment: HorizontalAlignment = .center

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(name)
                .font(.futura(.subheadline, weight: .bold))
                .foregroundStyle(isChosen ? PocketColor.toolkit : PocketColor.textPrimary)
                .lineLimit(name.contains("\n") ? 2 : 1)
                .minimumScaleFactor(0.6)
            if let line {
                Text(line)
                    .font(.futura(.footnote))
                    .foregroundStyle(Self.lineColour(isChosen))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(alignment == .leading ? .leading : .center)
    }

    /// The smaller line, on the plain surface or on the wash, where the usual grey is too close to it.
    static func lineColour(_ isChosen: Bool) -> Color {
        isChosen ? PocketColor.textPrimary.opacity(0.78) : PocketColor.textSecondary
    }
}

/// Choices, so many to a row, and about half as many at the accessibility sizes.
struct QuizGuideGrid<Content: View>: View {
    let columns: Int
    @ViewBuilder let content: () -> Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        QuizChipGrid(columns: typeSize.isAccessibilitySize ? (columns + 1) / 2 : columns, content: content)
    }
}

/// Two that are easy to take for one another, to hear one after the other.
struct QuizGuidePair<Value: Hashable>: View {
    let pair: [Value]
    let name: (Value) -> String
    let hear: (Value) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(pair.enumerated()), id: \.element) { index, value in
                if index > 0 {
                    Text(QuizCopy.orElse)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .accessibilityHidden(true)
                }
                Button { hear(value) } label: {
                    Text(name(value))
                        .font(.futura(.subheadline, weight: .bold))
                        .foregroundStyle(PocketColor.textPrimary)
                        // On one line at AX5, *Minor 3rd or Major 3rd* read *Minor… or Major…*.
                        .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                        .minimumScaleFactor(0.6)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(PocketColor.surfaceStandard))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plainInSheet)
                .accessibilityHint("Plays it")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A chord as its number, in its own colour, outlined while it's heard. Its size is fixed, as a neck's dots are.
struct QuizGuideNumeral: View {
    let step: ProgressionStep
    var isLit = false

    var body: some View {
        Text(step.numeral)
            .font(.custom("Futura-Bold", fixedSize: 15))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(PocketColor.chordInk)
            .padding(.horizontal, 7)
            .frame(minWidth: 34, minHeight: 30)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(QuizProgressionLines.colour(step)))
            .background {
                RoundedRectangle(cornerRadius: 11.5, style: .continuous)
                    .strokeBorder(isLit ? PocketColor.ink : Color.clear, lineWidth: 2)
                    .padding(-3.5)
            }
    }
}

/// Under a neck: what it shows. `others` are what else could be here, so the choices under it stay where they are as one
/// is tapped after another.
struct QuizGuideCaption: View {
    let caption: QuizCopy.Caption
    var others: [QuizCopy.Caption] = []

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(others, id: \.self) { other in words(other).hidden() }
            words(caption)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(UITestHooks.quizGuideCaption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func words(_ caption: QuizCopy.Caption) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(caption.title)
                .font(.futura(.subheadline, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            QuizGuideParagraph(text: caption.line)
        }
    }
}

/// A guide's neck: a picture, which VoiceOver reads as one thing.
struct QuizGuideNeck: View {
    let neck: QuizNeck
    var frets = QuizNeck.frets
    let dots: [NeckSpot: QuizNeckView.Dot]
    var octaves: [GuideNote.Octave] = []
    var muted: Set<Int> = []

    var body: some View {
        QuizNeckView(neck: neck, frets: frets, metrics: .guide(frets), dots: dots, octaves: octaves, muted: muted)
            .accessibilityElement(children: .combine)
            .padding(.vertical, 6)
    }
}

private extension QuizNeckView.Metrics {
    /// The whole neck smaller, so a guide has room for its choices under it, and a few frets a little larger.
    static func guide(_ frets: ClosedRange<Int>) -> Self {
        frets.count > 8 ? Self(rowHeight: 25, dotSize: 20, openWidth: 28)
            : Self(rowHeight: 34, dotSize: 27, openWidth: 44)
    }
}
