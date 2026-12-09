import SwiftUI

/// **More about ‹Month›** (ADR 0351 D4): rows under the month section, each showing its answer before
/// it is opened, in the shape of ADR 0258. They follow the month the pager shows, so a past month
/// answers for itself, and the section is absent for a month with no practice, which has nothing
/// more to say.
///
/// - **When you play** (D5): *Evenings, mostly · 24 min a sitting*.
/// - **Goals** (D6, D7): *8 h 45 min on goals · 22 h 55 min free play*, once a long-term goal exists,
///   the rule *By goal* is offered by (0298 D6).
struct PracticeLogMoreSection: View {
    let records: [SessionRecord]
    let starts: [Date]
    /// The month section's pager position (`nil` is the current month), read, never moved, from here.
    let position: Date?
    let names: PracticeBreakdown.Names
    var now: Date = .now
    var calendar: Calendar = .current

    var body: some View {
        let paging = PracticeLogPages.Position(starts: starts, position: position)
        let month = PracticeLog.monthInterval(containing: paging.shown ?? now, calendar: calendar)
        let rhythm = PracticeRhythm.month(records, in: month, calendar: calendar)
        if let summary = rhythm.summary {
            let name = Self.monthName(month, now: now, calendar: calendar)
            HomeSection(title: "More about \(name)") {
                VStack(spacing: 0) {
                    NavigationLink {
                        WhenYouPlayView(records: records, month: month, monthTitle: name, calendar: calendar)
                    } label: {
                        MoreRow(icon: "clock", title: "When you play", value: summary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(UITestHooks.practiceLogWhenYouPlay)
                    if let goals = goalsSummary(in: month) {
                        Rectangle()
                            .fill(PocketColor.surfaceSubtle)
                            .frame(height: 1)
                            .padding(.leading, 58)
                        NavigationLink {
                            PracticeLogGoalsView(records: records, names: names, month: month,
                                                 monthTitle: name, calendar: calendar)
                        } label: {
                            MoreRow(icon: "flag", title: "Goals", value: goals)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(UITestHooks.practiceLogGoals)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.surfaceStandard))
            }
        }
    }

    /// The Goals row's answer, or `nil` when there are no long-term goals to count toward.
    private func goalsSummary(in month: DateInterval) -> String? {
        guard !names.goals.isEmpty else { return nil }
        let monthRecords = PracticeLog.records(in: month, from: records)
        return PracticeGoals.summary(PracticeGoals.lines(month: monthRecords, all: [], names: names))
    }

    /// "November", with the year when the month isn't in this one: the month section's own rule.
    static func monthName(_ month: DateInterval, now: Date, calendar: Calendar) -> String {
        calendar.isDate(month.start, equalTo: now, toGranularity: .year)
            ? month.start.formatted(.dateTime.month(.wide))
            : month.start.formatted(.dateTime.month(.wide).year())
    }
}

/// One row: an icon, the title, its answer under it, and a chevron, because it opens a screen.
private struct MoreRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .frame(width: 32, height: 32)
                .background(Circle().fill(PocketColor.practiceCircleWash))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.futura(.body, weight: .medium))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(value)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
