import SwiftUI

/// A row of calendar periods you swipe between (ADR 0241) — the oldest on the left, the current one on
/// the right, opening on the current one, so a swipe to the right reaches further back.
///
/// **Only the chart pages.** The figures above it and *What you played* below it follow the page that
/// settles, rather than travelling inside each page, because their height varies from one period to
/// the next and a paging scroll view takes the height of what it holds — a pager of mixed heights
/// would make the whole screen jump as you swipe. The chart is the same height in every period (the
/// month grid always keeps six rows for this reason), so the strip never changes size.
///
/// A horizontal `ScrollView` rather than a page-style `TabView`: it is lazy, so years of history cost
/// only the pages on screen, and it sizes to its content rather than needing a fixed height.
struct PeriodPager<Page: View>: View {
    /// Every period's start, oldest first. The last is the current period.
    let starts: [Date]
    /// The period showing, by its start — `nil` until the pager has settled anywhere, which reads as
    /// the current period.
    @Binding var position: Date?
    @ViewBuilder let page: (Date) -> Page

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(starts, id: \.self) { start in
                    page(start)
                        .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $position)
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.trailing)
    }
}

/// The header of a section you can page through: its period, a way back to now when you have left
/// it, and the two step buttons.
///
/// **Buttons as well as the swipe.** A swipe can't be seen, so nobody would find it without being
/// told, and VoiceOver needs a control it can land on. The title is a `PracticeLogHeading`, the one
/// *All-time* has too, so the three periods read as the screen's three parts (ADR 0351 D10).
struct PeriodHeader: View {
    let title: String
    /// What the buttons step through — "week" or "month" — for their spoken labels.
    let unit: String
    let position: PracticeLogPages.Position
    /// "This week" / "This month": the one-tap return, shown only once you've left the current period.
    let returnLabel: String
    let goTo: (Date) -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    /// At the accessibility text sizes the heading has a line of its own once it doesn't fit beside the buttons (ADR 0440 D7).
    var body: some View {
        if textSize.isAccessibilitySize {
            LineEnds { PracticeLogHeading(title) } trailing: { HStack(spacing: 6) { buttons } }
        } else {
            HStack(spacing: 6) {
                PracticeLogHeading(title)
                Spacer(minLength: 8)
                buttons
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        if !position.isCurrent, let now = position.starts.last {
            Button(returnLabel) { goTo(now) }
                .font(.futura(.footnote, weight: .medium))
                .foregroundStyle(PocketColor.practice)
                .buttonStyle(.plain)
        }
        step("chevron.left", label: "Earlier \(unit)", to: position.earlier)
        step("chevron.right", label: "Later \(unit)", to: position.later)
    }

    private func step(_ symbol: String, label: String, to target: Date?) -> some View {
        Button {
            if let target { goTo(target) }
        } label: {
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                .frame(width: 30, height: 30)
                .background(Circle().fill(PocketColor.surfaceStandard))
                // A 30-point circle drawn, a 44-point target touched.
                .contentShape(Circle().inset(by: -7))
        }
        .buttonStyle(.plain)
        .foregroundStyle(PocketColor.textPrimary)
        .disabled(target == nil)
        .opacity(target == nil ? 0.3 : 1)
        .symbolButton(label, symbol)
    }
}

/// **A period's heading** on the Practice log (ADR 0351 D10): *This week*, *December*, *All-time*.
///
/// Large and in the text colour, because the three periods are the screen's parts and each runs long:
/// a chart, *What you played*, and under the month, *More about*. In the small grey capitals they had,
/// they were the quietest text on the screen, quieter than *What you played* inside them, so the eye
/// found the sub-heading and lost the period. The sub-headings inside a period stay small and grey.
struct PracticeLogHeading: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.futura(.title2, weight: .semibold))
            .foregroundStyle(PocketColor.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A period's figures: side by side where they fit, so tapping a bar never moves the chart under your finger, and one under
/// another only once the text is too large for one line.
struct PracticeLogFigures<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) { content }
            VStack(alignment: .leading, spacing: 10) { content }
        }
    }
}

/// A value with its unit — the Practice log's one figure style, so week, month and all-time read as
/// the same kind of statement at three scales.
struct PracticeLogFigure: View {
    let value: String
    let unit: String

    init(_ value: String, _ unit: String) {
        self.value = value
        self.unit = unit
    }

    init(_ figure: PracticeLog.MinutesFigure) {
        self.init(figure.value, figure.unit)
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(value)
                .font(.pocketMono(.title2).weight(.semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .contentTransition(.numericText())
            Text(unit)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(unit)")
    }
}

/// **The day you chose** (ADR 0269) — a chip naming it, beside the figures it has taken over, that
/// gives the whole week or month back. It sits directly above the chart you tapped, which is where
/// your eye is: under *What you played*, where it used to be, it was often below the fold.
struct PracticeLogDayChip: View {
    let day: Date
    /// "week" or "month" — what tapping the chip shows again, for its spoken hint.
    let unit: String
    let clear: () -> Void

    var body: some View {
        Button(action: clear) {
            HStack(spacing: 6) {
                Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .lineLimitUntilLarge(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
            }
            .font(.futura(.footnote, weight: .medium))
            .foregroundStyle(PocketColor.textPrimary)
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(PocketColor.practiceCircleWash))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityHint("Shows the whole \(unit) again")
    }
}
