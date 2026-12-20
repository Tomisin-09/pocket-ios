import SwiftData
import SwiftUI

/// **Today's session** — one question, then the session (ADR 0354, superseding the planner form of
/// ADRs 0046, 0139 O3 and 0171 D10).
///
/// *How long have you got?* — three lengths, each a button that builds the session the moment it
/// is tapped and opens it on the review screen, where it can be reordered, added to, given rests or
/// trimmed before Start, exactly as before (ADR 0243). Under them, the one thing about this
/// afternoon that changes what can be built: *Away from your instrument* (ADR 0139). At the bottom,
/// in words, which goals the session will follow, and the way to change them: **Edit goals** opens
/// the Goals sheet (`SessionGoalsSheet`), with today's goals and the long-term list on two tabs and a
/// switch on each.
///
/// What this replaced: a form of up to six sections (length, situation, *Build from*, this session's
/// goals with Clear and a Met list, a read-only long-term list) and a **Generate** button at the
/// bottom, then the review screen. Three taps and three screens before anything played; now two
/// taps and two screens, and nothing on the first one is a setting you have to read past.
///
/// With **no goals in use** the planner still builds a goal-less, due-based Quick session (ADR 0046
/// Slice 1), so every length always produces something to practise.
struct PlannerView: View {
    @Environment(\.modelContext) private var context
    @Query private var goals: [Goal]
    @Query private var longTermGoals: [LongTermGoal]
    @Query private var exercises: [Exercise]
    @Query private var loops: [Loop]
    @Query private var songs: [Song]
    @Query private var routines: [Routine]
    /// The local profile (ADR 0113): its minutes a day marks one length **Your usual**, and its
    /// genres and dream drive the goal-session emphasis mix (S3).
    @Query private var profiles: [Profile]
    /// The practice log (ADR 0117), read for one thing: how recently each unit was practised (ADR
    /// 0137), which is what gives a loop candidate a time axis at all.
    @Query private var practiceRuns: [PracticeRun]

    /// Away from the instrument for this sitting (ADR 0139). Not persisted: a fact about this
    /// afternoon, not a preference.
    @State private var constraint: SessionConstraint = .none
    /// Which goal lists this sitting uses (ADR 0354 D4). Not persisted, for the same reason.
    @State private var use = SessionGoalUse()
    @State private var showingGoals = false
    /// A freshly built session awaiting review — pushed as a provisional `RoutineDetailView`.
    @State private var draft: QuickSessionDraft?
    /// Shown when building yields nothing runnable (no exercises, no resolvable target song).
    @State private var showingEmptyNotice = false

    /// Today's goals that still shape a session (ADR 0354 D5), newest first — the order the deal
    /// visits them in.
    private var activeTodayGoals: [Goal] {
        Goal.todays(goals).filter { !$0.isMet }.sorted { $0.dateAdded > $1.dateAdded }
    }

    /// The ranked long-term goals that can still contribute.
    private var activeLongTermGoals: [LongTermGoal] {
        LongTermGoalStore.inRankOrder(longTermGoals).filter { !$0.isMet }
    }

    private var goalPlan: SessionGoalPlan {
        use.plan(activeTodayCount: activeTodayGoals.count, activeLongTermCount: activeLongTermGoals.count)
    }

    private var goalSummary: String {
        SessionGoalSummary.line(today: activeTodayGoals.map(\.displayTitle),
                                longTerm: activeLongTermGoals.map(\.displayTitle), use: use)
    }

    /// The length the profile's minutes a day points at, marked **Your usual**; none for *It varies*
    /// or an untouched profile.
    private var usualLength: SessionLength? { profiles.first?.minutesPerDay?.usualSessionLength }

    private var away: Bool { constraint == .offGuitar }

    /// Behind the plan (ADR 0256 D3): every route here meets the same wall.
    var body: some View {
        PlanGated(.todaysSession) { gatedScreen }
    }

    @ViewBuilder private var gatedScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("How long have you got?")
                    .font(.futura(.title, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 20)
                Text("Pick one and it\u{2019}s ready to play.")
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(.top, 6)
                VStack(spacing: 12) {
                    ForEach(SessionLength.allCases) { length in lengthButton(length) }
                }
                .padding(.top, 22)
                awaySwitch
                    .padding(.top, 16)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .readableWidth()
        }
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Today's session")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { goalsFooter }
        .sheet(isPresented: $showingGoals) { SessionGoalsSheet(use: $use) }
        // Today's plan is a function of today, so Start runs it as a temporary session that reaches
        // Routines only if it is saved (ADR 0243 D1).
        .navigationDestination(item: $draft) { draft in
            RoutineDetailView(container: context.container,
                              generatedSession: draft.blocks, defaultName: draft.name,
                              targetMinutes: draft.targetMinutes, startsAs: .temporary)
        }
        .alert("Nothing to schedule yet", isPresented: $showingEmptyNotice) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(emptyNoticeMessage)
        }
    }

    // MARK: - The lengths

    /// One length: its minutes, its name, what it is built as, and **Your usual** on the one the
    /// profile points at. Tapping it builds the session and opens it (ADR 0354 D2).
    private func lengthButton(_ length: SessionLength) -> some View {
        let isUsual = length == usualLength
        let outline = length.outline(awayFromInstrument: away)
        return Button { generate(length) } label: {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(length.minutes)")
                        .font(.futura(.largeTitle, weight: .bold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text("min")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .frame(minWidth: 58, alignment: .leading)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(length.displayName)
                            .font(.futura(.headline))
                            .foregroundStyle(PocketColor.textPrimary)
                        if isUsual { usualTag }
                    }
                    Text(outline)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.futura(.footnote, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .padding(EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 16))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(PocketColor.practiceCardWash))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Name first, so a test (and VoiceOver) finds the length by the word on it.
        .accessibilityLabel("\(length.displayName), \(length.minutes) minutes")
        .accessibilityValue(isUsual ? "\(outline). Your usual" : outline)
    }

    private var usualTag: some View {
        Text("Your usual")
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.background)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(PocketColor.practice))
    }

    // MARK: - Away from your instrument

    /// **Where you are, not what you own** (ADR 0139 O3): the one fact about this afternoon that
    /// changes what can be built, so it sits with the question rather than behind the goals.
    private var awaySwitch: some View {
        Toggle(isOn: Binding(get: { away }, set: { constraint = $0 ? .offGuitar : .none })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(SessionConstraint.offGuitar.displayName)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(SessionConstraint.offGuitar.subtitle)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .tint(PocketColor.practice)
        .padding(.vertical, 6)
    }

    // MARK: - The goals, in words

    /// **Shaped by** (ADR 0354 D4): which goals this session follows, said as a sentence, and the
    /// way to change them. Pinned under the lengths so it is read before a length is picked.
    private var goalsFooter: some View {
        Button { showingGoals = true; haptic(.light) } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Shaped by")
                        .font(.futura(.footnote, weight: .bold))
                        .foregroundStyle(PocketColor.textSecondary)
                    Spacer(minLength: 8)
                    Text("Edit goals")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.practice)
                    Image(systemName: "chevron.right")
                        .font(.futura(.caption2, weight: .semibold))
                        .foregroundStyle(PocketColor.practice)
                }
                Text(goalSummary)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit goals")
        .accessibilityValue(goalSummary)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .readableWidth()
        .background(PocketColor.background)
    }

    // MARK: - Building

    /// What to do about an empty result — different advice for a different reason. An away session
    /// is built from the player's loops and saved puzzles (ADR 0139, ADR 0380 D6), so telling them to add
    /// a drill would send them off to make something this session can't use.
    private var emptyNoticeMessage: String {
        switch constraint {
        case .offGuitar:
            return "An away-from-your-instrument session is built from your loops and saved puzzles. "
                 + "Set a loop over a section of one of your songs, or save a round of puzzles as an "
                 + "exercise, then try again."
        case .none:
            return "Add an exercise, or give a \"learn a song\" goal a target song, then try again."
        }
    }

    /// Build a session of `length` from the goals in use (or a due-based Quick session with none)
    /// and open it for review. Nothing is written until it is saved or started (ADR 0243).
    private func generate(_ length: SessionLength) {
        // The log's recency map is what gives a **loop** a time axis (ADR 0137). Both paths need it:
        // an away Quick session draws on loops.
        let recency = PracticeLog.lastPracticedByUnit(practiceRuns.map(\.record))
        // Both lists feed one derivation (ADR 0171 D3): today's goals lead the round-robin, and the
        // long-term list follows in the player's rank order.
        let plan = goalPlan
        let blocks: [SessionBlock] = plan.isQuickFallback
            ? PracticePlanner.planQuickSession(length: length, exercises: exercises, loops: loops,
                                               constraint: constraint, lastPracticed: recency)
            : PracticePlanner.planGoalSession(length: length,
                                              goals: plan.usesShortTerm ? activeTodayGoals : [],
                                              longTermGoals: plan.usesLongTerm ? activeLongTermGoals : [],
                                              exercises: exercises, loops: loops, songs: songs,
                                              profile: profiles.first,
                                              lastPracticed: recency,
                                              constraint: constraint)
        guard blocks.contains(where: { $0.unit != nil }) else {
            showingEmptyNotice = true
            haptic(.medium)
            return
        }
        // Numbered against saved routines only: a temporary session is about to be replaced (ADR 0243 D4).
        let name = QuickSessionNaming.defaultName(existing: Routine.saved(routines).map(\.name), date: .now,
                                                  constraint: constraint)
        draft = QuickSessionDraft(blocks: blocks, name: name, targetMinutes: length.minutes)
        haptic(.light)
    }
}

#Preview("Today's session — one question") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(
        for: Goal.self, LongTermGoal.self, Exercise.self, Song.self, Loop.self, Routine.self, PracticeRun.self,
        configurations: .init(isStoredInMemoryOnly: true))
    let context = container.mainContext
    context.insert(Exercise(name: "Alternate picking", currentTempo: 70, commandTempo: 96))
    context.insert(Goal(title: "Build speed", weight: 2.0,
                        skillIDs: ["pick.alternate", "pick.economy", "fret.legato"]))
    context.insert(LongTermGoal(title: "Improvise", skillIDs: ["scale.pentatonic", "scale.blues"], order: 0))
    return NavigationStack { PlannerView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
