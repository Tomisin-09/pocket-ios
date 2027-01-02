import SwiftData
import SwiftUI

/// The **Practice log** screen (ADR 0117, Slice 2; renamed and un-buried by ADR 0176) — the payoff
/// over the practice log: This week, This month, All-time. Pushed from the Journal space, which is
/// already the read-only practice-history destination (ADR 0100); Home's grouped layout is untouched,
/// so ADR 0102's grouping gets churned once, when the deferred year tier and card evolution land
/// together.
///
/// **Why it is not called Progress any more (ADR 0176).** "Progress" names a direction — getting
/// better — and that is the one thing this screen is built never to say. Every measure here is
/// effort, by ADR 0070, so a quiet week renders as a quiet week and a screen titled *Progress* then
/// reports the absence of it. *Practice log* names what the thing actually is, and agrees with
/// `PracticeLog` / `PracticeRun` underneath, so the user-facing word and the type no longer drift.
///
/// **This year is deliberately not here**, nor is a placeholder for it: a year view over five weeks of
/// history shows one month, and the "wrapped" card it belongs with is worth building against real data
/// (ADR 0117). Neither are **streaks, a weekly goal, a days-active denominator, or a week-over-week
/// delta** — all four are habit-pressure, held together with the mitigations designed to contain them.
///
/// **Any week, any month (ADR 0241).** Both near horizons open on now and page back through every
/// period since you started, and tapping a day narrows *What you played* under it — what the minutes
/// went on, by kind and then by exercise, loop or song. Calendar periods only, never a rolling window,
/// and still nothing that compares one period with another: the player can page and compare, the
/// screen never does it for them.
///
/// **Never a grade (ADR 0070).** Every measure is effort: minutes, days, sessions, things made. Tempo
/// appears only as a factual log of what was played. Nothing is compared to another player, and a
/// quiet week is described, not judged.
///
/// The view does no arithmetic — it queries, maps to values, and hands them to `PracticeProgress`,
/// which keeps its name because `PracticeLog` is already taken by the windowing layer beneath it
/// (ADR 0176): the screen was renamed, the two pure types under it were not.
///
/// **On an iPad it also stands beside the Journal's timeline** (ADR 0382 D4), as a column with its name and its
/// menu at the top in place of a navigation bar.
struct PracticeLogView: View {
    /// Beside the Journal's timeline, rather than a screen of its own.
    var isColumn = false

    // Unfiltered queries, mapped and windowed in memory — an optional `#Predicate` starves the main
    // thread (`docs/swiftdata-gotchas.md`), and the aggregation is pure by design anyway.
    @Query(sort: \PracticeRun.startedAt) private var runs: [PracticeRun]
    @Query private var loops: [Loop]
    @Query private var exercises: [Exercise]
    @Query private var songs: [Song]
    @Query private var journalEntries: [JournalEntry]
    @Query private var longTermGoals: [LongTermGoal]
    /// Takes, counted by month for the recap (ADR 0351 D1, D2).
    @Query private var recordings: [Recording]

    /// Where each section's pager has settled, by the period's start (ADR 0241). `nil` until it has
    /// settled anywhere, which reads as the current period — the screen always opens on now.
    @State private var weekPosition: Date?
    @State private var monthPosition: Date?
    /// The day each section's *What you played* is narrowed to, if one has been tapped.
    @State private var weekDay: Date?
    @State private var monthDay: Date?

    /// The library as it is now, keyed the way log rows refer to it, so *What you played* can name a
    /// unit by its current name and tell a deleted one apart (ADR 0241).
    private var names: PracticeBreakdown.Names {
        PracticeBreakdown.Names(
            exercises: Dictionary(exercises.map { ($0.uid, $0.name) }, uniquingKeysWith: { first, _ in first }),
            loops: Dictionary(loops.map { ($0.uid, .init(name: $0.name, songSourceID: $0.song?.sourceID)) },
                              uniquingKeysWith: { first, _ in first }),
            songs: Dictionary(songs.map { ($0.sourceID, $0.title) }, uniquingKeysWith: { first, _ in first }),
            // Only an exercise that is for one song: see `Names.exerciseSongs` (ADR 0295 D3).
            exerciseSongs: Dictionary(exercises.compactMap { exercise in
                exercise.linkedSongs.count == 1 ? (exercise.uid, exercise.linkedSongs[0].sourceID) : nil
            }, uniquingKeysWith: { first, _ in first }),
            // In rank order, so the highest-ranked goal names a song two goals share (ADR 0295 D4).
            // A set names each of its songs too (ADR 0299 D5).
            songGoals: Dictionary(LongTermGoalStore.inRankOrder(longTermGoals).flatMap { goal in
                ([goal.targetSong?.sourceID].compactMap { $0 } + goal.setSongIDs).map { ($0, goal.displayTitle) }
            }, uniquingKeysWith: { first, _ in first }),
            goals: goalClaims)
    }

    /// What counts toward each long-term goal, from the planner's own resolution (ADR 0298 D2).
    /// Empty with no goals, which skips building the library at all.
    private var goalClaims: [PracticeBreakdown.GoalClaim] {
        guard !longTermGoals.isEmpty else { return [] }
        let library = PracticePlanner.library(exercises: exercises, loops: loops, songs: songs)
        let sources = LongTermGoalStore.inRankOrder(longTermGoals).map { goal in
            GoalAttribution.Source(goal: goal.plannerProjection, title: goal.displayTitle,
                                   songSourceID: goal.targetSong?.sourceID, setSongIDs: goal.setSongIDs,
                                   since: goal.dateAdded)
        }
        return GoalAttribution.claims(sources, library: library)
    }

    /// The derived inventory counts the achievement wall shows — the existing `PracticeStats` roll-up,
    /// reused rather than recounted so the two can't drift.
    private var inventory: PracticeStats.Summary {
        PracticeStats.summarize(loops: loops.map { .init(command: $0.commandTempo) },
                                exerciseCount: exercises.count,
                                totalNotes: journalEntries.count)
    }

    /// Free for good (ADR 0263 D1), so the screen carries no `PlanGated`.
    var body: some View {
        // Mapped once per pass and handed down: both sections, every page and the export read these.
        let records = runs.map(\.record)
        let library = records.isEmpty ? PracticeBreakdown.Names() : self.names
        let now = Date.now
        let menu = records.isEmpty ? nil : PracticeLogActionsMenu(file: PracticeLogSpreadsheetFile(
            records: records, names: library, fileName: PracticeLogSpreadsheet.fileName(now: now)))
        ScrollView {
            let since = records.first?.startedAt
            let allTime = PracticeProgress.allTime(records: records, inventory: inventory)
            VStack(alignment: .leading, spacing: 30) {
                if allTime.isEmpty {
                    noHistoryYet
                } else {
                    let moments = MonthRecap.Moments(takes: recordings.map(\.createdAt),
                                                     notes: journalEntries.map(\.createdAt))
                    recapCard(records: records, names: library, moments: moments, now: now)
                    PracticeLogWeekSection(records: records,
                                           starts: PracticeLogPages.weekStarts(since: since, now: now),
                                           names: library,
                                           position: $weekPosition,
                                           selectedDay: $weekDay,
                                           now: now)
                    // Ends with *More about* the month, whose Goals row replaced the read-only echo of
                    // the goal list that sat at the bottom of this screen (ADR 0351 D4, D6).
                    PracticeLogMonthSection(records: records,
                                            starts: PracticeLogPages.monthStarts(since: since, now: now),
                                            names: library,
                                            position: $monthPosition,
                                            selectedDay: $monthDay,
                                            moments: moments,
                                            now: now)
                    allTimeSection(allTime)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, isColumn ? 12 : 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth()
        }
        .modifier(PracticeLogFrame(isColumn: isColumn, menu: menu))
    }

    // MARK: - ‹Month›, in full

    /// The card that leads the log in the first week of a month, for the month just ended, when it had
    /// any practice (ADR 0351 D1). Above This week, because it is about a month that page no longer shows.
    @ViewBuilder
    private func recapCard(records: [SessionRecord], names: PracticeBreakdown.Names,
                           moments: MonthRecap.Moments, now: Date) -> some View {
        if let month = MonthRecap.cardMonth(records, now: now),
           let summary = MonthRecap.summary(records, month: month, names: names, moments: moments) {
            let name = PracticeLogMonthSection.title(month, now: now, calendar: .current)
            NavigationLink {
                MonthRecapView(records: records, names: names, month: month, monthName: name, moments: moments)
            } label: {
                MonthRecapCard(monthName: name, holds: summary.holds)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(UITestHooks.practiceLogRecapCard)
        }
    }

    // MARK: - Nothing logged yet

    /// The fresh-install answer. One calm statement rather than three empty sections — a screen the
    /// player navigated to can't hide the way the old derived card did, so the first impression has to
    /// be *made* rather than avoided. It says what will fill it and stops; no call to action, no
    /// encouragement, nothing to feel behind on.
    private var noHistoryYet: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nothing here yet")
                .font(.futura(.title3, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text("Finish a drill and it starts keeping count — how long you played, which days, and "
                 + "the tempos you played at. It's a record of the work, not a mark for it.")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - All-time

    /// Headed like the week and the month, as the screen's third part (ADR 0351 D10).
    private func allTimeSection(_ allTime: PracticeProgress.AllTime) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            PracticeLogHeading("All-time")
            VStack(alignment: .leading, spacing: 16) {
                lifetimeLine(allTime.lifetime)
                inventoryWall(allTime.inventory)
            }
        }
    }

    /// The headline: time played and sessions, and when it started.
    ///
    /// Under an hour it reads in minutes; past that, hours **and** the minutes past the hour. Both the
    /// hours and the remainder come off the same rounded minute total the week and month sections use
    /// (`PracticeLog.Lifetime`), so this line can never print a smaller number than the month above it.
    private func lifetimeLine(_ lifetime: PracticeLog.Lifetime) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            PracticeLogFigures {
                if lifetime.hours > 0 {
                    PracticeLogFigure("\(lifetime.hours)", lifetime.hours == 1 ? "hour" : "hours")
                    // Dropped at a round hour — "2 hours 0 minutes" is noise, not precision.
                    if lifetime.remainingMinutes > 0 {
                        PracticeLogFigure("\(lifetime.remainingMinutes)",
                               lifetime.remainingMinutes == 1 ? "minute" : "minutes")
                    }
                } else {
                    PracticeLogFigure("\(lifetime.minutes)", lifetime.minutes == 1 ? "minute" : "minutes")
                }
                PracticeLogFigure("\(lifetime.sittingCount)",
                       lifetime.sittingCount == 1 ? "session" : "sessions")
            }
            if let since = lifetime.since {
                Text("Since you started, \(since.formatted(.dateTime.day().month(.wide).year()))")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
    }

    /// The inventory counts — **supporting texture, never the headline**. They measure library size
    /// rather than effort and can go *down* when a drill is deleted, which is exactly why ADR 0117
    /// demoted them from the home card to the bottom of the all-time wall.
    private func inventoryWall(_ inventory: PracticeStats.Summary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What you've built")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
            // Four to a row, two, or one: no word of theirs is cut or made smaller to fit (ADR 0440 D7).
            EvenGrid(columns: [4, 2, 1], spacing: 10) {
                tile(inventory.exercises, "Exercises")
                tile(inventory.loops, "Loops")
                tile(inventory.fullSpeedCount, "Mastered")
                tile(inventory.notes, "Notes")
            }
        }
    }

    // MARK: - Shared pieces

    /// One inventory tile — deliberately the same shape as the old home card's, since these are the
    /// same numbers, now in the place they belong.
    private func tile(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.pocketMono(.title3).weight(.semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize()
            WholeWords(label)
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 10).fill(PocketColor.surfaceStandard))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(value) \(label)")
    }
}

/// The log beside the Journal's timeline. It takes nothing from the timeline, so SwiftUI leaves it alone when that
/// changes: without it, every letter typed in the Journal's search worked the whole log out again.
struct PracticeLogColumn: View {
    var body: some View { PracticeLogView(isColumn: true) }
}

/// What the log stands in: a screen's bar and readable width, or a column's heading beside the Journal's timeline.
private struct PracticeLogFrame: ViewModifier {
    let isColumn: Bool
    /// `nil` with nothing logged yet, and so nothing to export.
    let menu: PracticeLogActionsMenu?

    /// The column's width: a phone's, which is what the log's bars and month are drawn for.
    private static var columnWidth: CGFloat { 380 }

    func body(content: Content) -> some View {
        if isColumn {
            HStack(spacing: 0) {
                Rectangle().fill(PocketColor.surfaceSubtle).frame(width: 1)
                VStack(spacing: 0) {
                    HStack {
                        Text("Practice log")
                            .font(.futura(.headline))
                            .foregroundStyle(PocketColor.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        menu.tint(PocketColor.textPrimary).frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .padding(.leading, 20)
                    .padding(.trailing, 12)
                    .frame(minHeight: 48)
                    content.accessibilityIdentifier(UITestHooks.practiceLogColumn)
                }
            }
            .frame(width: Self.columnWidth)
        } else {
            content
                .navigationTitle("Practice log")
                .navigationBarTitleDisplayMode(.inline)
                .background(PocketColor.background.ignoresSafeArea())
                .toolbar {
                    if let menu { ToolbarItem(placement: .topBarTrailing) { menu } }
                }
        }
    }
}
