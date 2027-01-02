import SwiftUI

/// **More about ‹Month›** (ADR 0351 D4): rows at the foot of the month section, each showing its
/// answer before it is opened, in the shape of ADR 0258. They follow the month the pager shows, so a
/// past month answers for itself, and the section is absent for a month with no practice, which has
/// nothing more to say.
///
/// **Part of the month, not a period of its own** (D10). Its heading is small and grey with a rule
/// above, the same as *What you played* just over it, so the month section reads as one part with two
/// sub-headings. Under a heading like the month's own it read as a fourth period.
///
/// - **‹Month›, in full** (D1, D2), once the month is over: *3 new tempos · 6 takes · 11 notes*. The
///   card opens the same recap in the first week of the next month; this row is the way in after it
///   (Tomisin, 2026-12-09).
/// - **When you play** (D5): *Evenings, mostly · 24 min a sitting*.
/// - **Goals** (D6, D7): *8 h 45 min on goals · 22 h 55 min free play*, once a long-term goal exists,
///   the rule *By goal* is offered by (0298 D6).
struct PracticeLogMoreSection: View {
    let records: [SessionRecord]
    /// The month the month section's pager shows.
    let month: DateInterval
    /// Its name as the month section's heading gives it: "November", with the year when it isn't this one.
    let monthName: String
    let names: PracticeBreakdown.Names
    /// When takes and notes were made, for the recap's line.
    var moments = MonthRecap.Moments()
    var now: Date = .now
    var calendar: Calendar = .current

    var body: some View {
        let rhythm = PracticeRhythm.month(records, in: month, calendar: calendar)
        if let summary = rhythm.summary {
            VStack(alignment: .leading, spacing: 6) {
                Text("More about \(monthName)")
                    .font(.futura(.footnote, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .frame(minHeight: 30)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    if let recap = recapSummary {
                        NavigationLink {
                            MonthRecapView(records: records, names: names, month: month, monthName: monthName,
                                           moments: moments, calendar: calendar)
                        } label: {
                            MoreRow(icon: "photo", title: "\(monthName), in full", value: recap.holds)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(UITestHooks.practiceLogRecap)
                        divider
                    }
                    NavigationLink {
                        WhenYouPlayView(records: records, month: month, monthTitle: monthName, calendar: calendar)
                    } label: {
                        MoreRow(icon: "clock", title: "When you play", value: summary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(UITestHooks.practiceLogWhenYouPlay)
                    if let goals = goalsSummary(in: month) {
                        divider
                        NavigationLink {
                            PracticeLogGoalsView(records: records, names: names, month: month,
                                                 monthTitle: monthName, calendar: calendar)
                        } label: {
                            MoreRow(icon: "flag", title: "Goals", value: goals)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(UITestHooks.practiceLogGoals)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.surfaceStandard))
            }
            .padding(.top, 12)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(PocketColor.surfaceSubtle)
                    .frame(height: 1)
            }
        }
    }

    /// A finished month's recap, for its row; `nil` while the month is still going.
    private var recapSummary: MonthRecap.Summary? {
        guard MonthRecap.hasEnded(month, now: now) else { return nil }
        return MonthRecap.summary(records, month: month, names: names, moments: moments)
    }

    private var divider: some View {
        Rectangle()
            .fill(PocketColor.surfaceSubtle)
            .frame(height: 1)
            .padding(.leading, 58)
    }

    /// The Goals row's answer, or `nil` when there are no long-term goals to count toward.
    private func goalsSummary(in month: DateInterval) -> String? {
        guard !names.goals.isEmpty else { return nil }
        let monthRecords = PracticeLog.records(in: month, from: records)
        return PracticeGoals.summary(PracticeGoals.lines(month: monthRecords, all: [], names: names))
    }
}

/// One row: an icon, the title, its answer under it, and a chevron, because it opens a screen.
private struct MoreRow: View {
    let icon: String
    let title: String
    let value: String
    @Environment(\.dynamicTypeSize) private var textSize

    /// At the accessibility text sizes the words have the whole row: beside the icon *Afternoons* was broken in two
    /// (ADR 0440 D7). It says nothing the title doesn't.
    var body: some View {
        HStack(spacing: 12) {
            if !textSize.isAccessibilitySize {
                Image(systemName: icon)
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.practice)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(PocketColor.practiceCircleWash))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                RowTitle(title)
                    .font(.futura(.body, weight: .medium))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(value)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            RowArrow()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
