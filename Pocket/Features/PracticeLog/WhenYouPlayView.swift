import SwiftUI

/// **When you play** (ADR 0351 D5): one answer at a time, behind a switch. The month's minutes by part
/// of the day, its minutes by weekday, or its sittings by length.
///
/// Read-only, like the rest of the Practice log (ADR 0117). Every figure is minutes or a count, never
/// a share, and a headline only states which part held the most; on a tie it says nothing
/// (`PracticeRhythm`). The arithmetic lives there; this view only lays it out.
struct WhenYouPlayView: View {
    let records: [SessionRecord]
    let month: DateInterval
    /// The month's name as the Practice log's *More about* header gives it.
    let monthTitle: String
    var calendar: Calendar = .current

    enum Answer: CaseIterable, Identifiable {
        case time
        case day
        case length

        var id: Self { self }

        var label: String {
            switch self {
            case .time: "Time of day"
            case .day: "Day"
            case .length: "Length"
            }
        }
    }

    @State private var answer: Answer = .time

    var body: some View {
        let rhythm = PracticeRhythm.month(records, in: month, calendar: calendar)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(monthTitle)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                Picker("Answer", selection: $answer) {
                    ForEach(Answer.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier(UITestHooks.whenYouPlayAnswer)
                if let headline = headline(rhythm) {
                    Text(headline)
                        .font(.futura(.title2, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: 14) {
                    switch answer {
                    case .time: partsOfDay(rhythm)
                    case .day: weekdays(rhythm)
                    case .length: lengths(rhythm)
                    }
                }
                if answer == .length {
                    Text(sittingsFootnote(rhythm))
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth()
        }
        .navigationTitle("When you play")
        .navigationBarTitleDisplayMode(.inline)
        .background(PocketColor.background.ignoresSafeArea())
    }

    private func headline(_ rhythm: PracticeRhythm.Month) -> String? {
        switch answer {
        case .time: rhythm.partHeadline
        case .day: rhythm.weekdayHeadline(calendar: calendar)
        case .length: rhythm.lengthHeadline
        }
    }

    // MARK: - The three answers

    @ViewBuilder
    private func partsOfDay(_ rhythm: PracticeRhythm.Month) -> some View {
        let peak = rhythm.parts.map(\.seconds).max() ?? 0
        ForEach(rhythm.parts) { share in
            minutesRow(title: share.part.name, detail: share.part.hours, seconds: share.seconds, peak: peak)
        }
    }

    @ViewBuilder
    private func weekdays(_ rhythm: PracticeRhythm.Month) -> some View {
        let peak = rhythm.weekdays.map(\.seconds).max() ?? 0
        ForEach(rhythm.weekdays) { share in
            minutesRow(title: weekdayName(share.weekday), detail: nil, seconds: share.seconds, peak: peak)
        }
    }

    @ViewBuilder
    private func lengths(_ rhythm: PracticeRhythm.Month) -> some View {
        let peak = rhythm.lengths.map(\.count).max() ?? 0
        ForEach(rhythm.lengths) { bucket in
            row(title: bucket.length.name, detail: nil, figure: "\(bucket.count)",
                spoken: "\(bucket.count) \(bucket.count == 1 ? "sitting" : "sittings")",
                fraction: peak > 0 ? Double(bucket.count) / Double(peak) : 0)
        }
    }

    // MARK: - Rows

    private func minutesRow(title: String, detail: String?, seconds: Double, peak: Double) -> some View {
        let figure = PracticeLog.MinutesFigure(seconds: seconds)
        return row(title: title, detail: detail, figure: figure.short, spoken: "\(figure.value) \(figure.unit)",
                   fraction: peak > 0 ? seconds / peak : 0)
    }

    /// A name, its figure on the right, and a bar against the biggest row on this screen. The bar is
    /// the same one *What you played* draws, so the two read alike.
    private func row(title: String, detail: String?, figure: String, spoken: String,
                     fraction: Double) -> some View {
        WhenYouPlayRow(title: title, detail: detail, figure: figure, fraction: fraction)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([title, detail, spoken].compactMap { $0 }.joined(separator: ", "))
    }

    // MARK: - Words

    private func weekdayName(_ weekday: Int) -> String {
        let symbols = calendar.standaloneWeekdaySymbols
        return symbols.indices.contains(weekday - 1) ? symbols[weekday - 1] : ""
    }

    /// "52 sittings. A sitting is practice with no gap longer than 30 minutes." The gap is read from
    /// the log, so this sentence can't drift from the rule that counts them.
    private func sittingsFootnote(_ rhythm: PracticeRhythm.Month) -> String {
        let count = rhythm.sittingCount
        let gap = Int(PracticeLog.sittingGap / 60)
        return "\(count) \(count == 1 ? "sitting" : "sittings"). A sitting is practice with no gap "
            + "longer than \(gap) minutes."
    }
}

/// A part of the day, a weekday or a length: its name, its figure at the far end, or under it in large text, and its bar.
struct WhenYouPlayRow: View {
    let title: String
    let detail: String?
    let figure: String
    let fraction: Double
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RowOrColumn(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) {
                    RowTitle(title, symbol: nil)
                        .font(.futura(.subheadline, weight: .medium))
                        .foregroundStyle(PocketColor.textPrimary)
                    if let detail {
                        Text(detail)
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                Text(figure)
                    .font(.pocketMono(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            ProportionBar(fraction: fraction, height: 5, emphasis: 1)
        }
    }
}
