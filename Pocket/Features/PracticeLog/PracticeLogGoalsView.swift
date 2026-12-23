import SwiftData
import SwiftUI

/// **Goals** (ADR 0351 D6, D7), opened from *More about ‹Month›*: the month's *By goal* rows in the
/// order you ranked the goals, each with when it last had time, then *Time most days*.
///
/// **Read-only**, like the rest of the Practice log (ADR 0117, 0171 D6): no Edit, no reorder. The
/// footnote says where each thing is changed instead. It replaced the echo of the goal list that used
/// to sit at the bottom of the log, which counted a goal differently from *By goal*; this screen
/// counts it one way (`PracticeGoals`).
///
/// **No bar** (0171 D7, which still stands): a goal's time is a figure, and a bar beside a goal reads
/// as how far along it is. Nothing is a target: the time line puts the player's own *Time most days*
/// beside a middle day they played, with no ratio, colour or arrow between them.
struct PracticeLogGoalsView: View {
    /// The whole log: *last practised* reads all of it.
    let records: [SessionRecord]
    let names: PracticeBreakdown.Names
    let month: DateInterval
    /// The month's name as the *More about* header gives it.
    let monthTitle: String
    var calendar: Calendar = .current

    @Query private var profiles: [Profile]
    /// Which rows are open, by row id. Starts closed, as *What you played* does.
    @State private var expanded: Set<String> = []

    var body: some View {
        let monthRecords = PracticeLog.records(in: month, from: records)
        let lines = PracticeGoals.lines(month: monthRecords, all: records, names: names)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("\(monthTitle). Every minute counts once, toward the highest-ranked goal it fits, "
                     + "or as free play.")
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                goalList(lines)
                timeMostDays(monthRecords)
                Text("Nothing here is a target. When it stops describing what you do, change your goals "
                     + "in Practice ▸ Start today's session ▸ Edit goals and your time in Settings ▸ You.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth()
        }
        .navigationTitle("Goals")
        .navigationBarTitleDisplayMode(.inline)
        .background(PocketColor.background.ignoresSafeArea())
    }

    // MARK: - The goals

    private func goalList(_ lines: [PracticeGoals.Line]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
                if index > 0 {
                    Rectangle()
                        .fill(PocketColor.surfaceSubtle)
                        .frame(height: 1)
                        .padding(.leading, 44)
                }
                goalRow(line)
                if expanded.contains(line.id) {
                    items(line.row)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.surfaceStandard))
    }

    @ViewBuilder
    private func goalRow(_ line: PracticeGoals.Line) -> some View {
        let isOpen = expanded.contains(line.id)
        let fact = factLine(line)
        let spoken = [line.rank.map { "\($0)" }, line.row.title, fact.spoken].compactMap { $0 }
            .joined(separator: ", ")
        if line.row.items.isEmpty {
            // A goal with no time and nothing to list opens onto nothing, so it isn't a button.
            goalRowContent(line, fact: fact.text, chevron: nil)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
                .accessibilityIdentifier(UITestHooks.practiceGoalsRow)
        } else {
            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    if isOpen { expanded.remove(line.id) } else { expanded.insert(line.id) }
                }
            } label: {
                goalRowContent(line, fact: fact.text, chevron: isOpen)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken)
            .accessibilityValue(isOpen ? "Open" : "Closed")
            .accessibilityIdentifier(UITestHooks.practiceGoalsRow)
        }
    }

    /// The rank (or a tick for a met goal), the name, its fact line, and a chevron that turns when the
    /// row is open, the gesture *What you played* uses. `chevron` is `nil` for a row with nothing to
    /// open; it keeps its width so the names line up.
    private func goalRowContent(_ line: PracticeGoals.Line, fact: String, chevron isOpen: Bool?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            leading(line)
                .frame(width: 18, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(line.row.title)
                    .font(.futura(.body, weight: .medium))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(fact)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
                .rotationEffect(.degrees(isOpen == true ? 90 : 0))
                .opacity(isOpen == nil ? 0 : 1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private func leading(_ line: PracticeGoals.Line) -> some View {
        if let rank = line.rank {
            Text("\(rank)")
                .font(.pocketMono(.subheadline))
                .foregroundStyle(PocketColor.practice)
        } else if line.isMet {
            Image(systemName: "checkmark.circle.fill")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.practice)
        } else {
            // Free play has no rank, and still holds the column, so its name lines up with the goals'.
            Color.clear.frame(width: 18, height: 1)
        }
    }

    /// The time, then what else is true of the row: when the goal last had time (*not yet* is a fact,
    /// not a reproach, the register the echo set), that it is met, or what *Free play* holds.
    private func factLine(_ line: PracticeGoals.Line) -> (text: String, spoken: String) {
        let figure = PracticeLog.HoursFigure(seconds: line.row.seconds)
        let time = line.row.seconds > 0 ? figure.text : "No time in \(monthTitle)"
        let spokenTime = line.row.seconds > 0 ? figure.spoken : "No time in \(monthTitle)"
        let detail: String
        if line.isFreePlay {
            detail = "practice no goal names"
        } else if line.isMet {
            detail = "met"
        } else if let last = line.lastPlayed {
            detail = "last practised \(practisedWhen(last))"
        } else {
            detail = "not yet"
        }
        return ("\(time) · \(detail)", "\(spokenTime), \(detail)")
    }

    /// "today", "yesterday", "3 days ago" within the week, counted in calendar days, so last night's run
    /// reads *yesterday* and not *17 hours ago*; past the week, the day ("9 November", with the year
    /// when it isn't this one), because *last practised last month* names no day.
    private func practisedWhen(_ date: Date, now: Date = .now) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ...0: return "today"
        case 1: return "yesterday"
        case 2..<7: return "\(days) days ago"
        default: break
        }
        return calendar.isDate(date, equalTo: now, toGranularity: .year)
            ? date.formatted(.dateTime.day().month(.wide))
            : date.formatted(.dateTime.day().month(.wide).year())
    }

    /// What a row opens onto: a goal's kinds of work, a set's songs, *Free play*'s songs. By goal's own
    /// items (0298, 0299 D5), so the two can't list different things.
    private func items(_ row: PracticeBreakdown.Row) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(row.items) { item in
                let figure = PracticeLog.HoursFigure(seconds: item.seconds)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name)
                            .font(.futura(.subheadline))
                            .italic(item.isUnnamed)
                            .foregroundStyle(item.isUnnamed ? PocketColor.textSecondary : PocketColor.textPrimary)
                        if let detail = item.detail {
                            Text(detail)
                                .font(.futura(.caption))
                                .foregroundStyle(PocketColor.textSecondary)
                        }
                    }
                    Spacer(minLength: 8)
                    Text(figure.text)
                        .font(.pocketMono(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([item.name, item.detail, figure.spoken].compactMap { $0 }
                    .joined(separator: ", "))
            }
        }
        .padding(.leading, 44)
        .padding(.trailing, 14)
        .padding(.bottom, 12)
        .transition(.opacity)
    }

    // MARK: - Time most days

    /// What the player said in Settings ▸ You, beside a middle day they played (D7). The choice is
    /// left out when it was never made; the middle day is always there, because this screen is only
    /// reached from a month with practice.
    @ViewBuilder
    private func timeMostDays(_ monthRecords: [SessionRecord]) -> some View {
        let chosen = profiles.first?.minutesPerDay
        let middle = PracticeGoals.middleDaySeconds(monthRecords, in: month, calendar: calendar)
        if chosen != nil || middle != nil {
            HomeSection(title: "Time most days") {
                VStack(alignment: .leading, spacing: 8) {
                    if let chosen {
                        figureLine("You chose", value: chosen.displayName, spoken: chosen.displayName)
                    }
                    if let middle {
                        let figure = PracticeLog.HoursFigure(seconds: middle)
                        figureLine("A middle day you played", value: figure.text, spoken: figure.spoken)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.surfaceStandard))
            }
        }
    }

    private func figureLine(_ label: String, value: String, spoken: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textPrimary)
            Spacer(minLength: 8)
            Text(value)
                .font(.pocketMono(.subheadline))
                .foregroundStyle(PocketColor.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(spoken)")
    }
}
