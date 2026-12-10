import XCTest
@testable import Pocket

/// Which goal lists a session uses (ADR 0354 D4), and the integrity of the goal **templates** both
/// lists author from. Pure, no `@Model`s.
final class SessionGoalUseTests: XCTestCase {

    // MARK: - The two switches

    func testBothSwitchesOnUseEitherListThatHasGoals() {
        let plan = SessionGoalUse().plan(activeTodayCount: 2, activeLongTermCount: 3)
        XCTAssertTrue(plan.usesShortTerm)
        XCTAssertTrue(plan.usesLongTerm)
        XCTAssertFalse(plan.isQuickFallback)
    }

    /// A switch off leaves its list out even when that list has goals: the switch is the decision,
    /// and nothing else on the sheet (which tab is showing) overrides it.
    func testASwitchOffLeavesItsListOutEvenWithGoalsOnIt() {
        let todayOnly = SessionGoalUse(usesToday: true, usesLongTerm: false)
            .plan(activeTodayCount: 2, activeLongTermCount: 3)
        XCTAssertTrue(todayOnly.usesShortTerm)
        XCTAssertFalse(todayOnly.usesLongTerm, "Long-term off must not quietly keep using the ranking")

        let longTermOnly = SessionGoalUse(usesToday: false, usesLongTerm: true)
            .plan(activeTodayCount: 2, activeLongTermCount: 3)
        XCTAssertFalse(longTermOnly.usesShortTerm)
        XCTAssertTrue(longTermOnly.usesLongTerm)
    }

    /// **Every length always produces something to practise** (ADR 0073): a switch on over an empty
    /// list, or both off, falls back to the due-ranked Quick path rather than refusing to build.
    func testNothingInUseFallsBackToQuickRatherThanRefusing() {
        XCTAssertTrue(SessionGoalUse(usesToday: false, usesLongTerm: false)
            .plan(activeTodayCount: 4, activeLongTermCount: 4).isQuickFallback)
        XCTAssertTrue(SessionGoalUse()
            .plan(activeTodayCount: 0, activeLongTermCount: 0).isQuickFallback)
        XCTAssertTrue(SessionGoalUse(usesToday: true, usesLongTerm: false)
            .plan(activeTodayCount: 0, activeLongTermCount: 5).isQuickFallback)
    }

    /// A switch over an empty list claims nothing: the plan says which lists the session **will**
    /// read, so an on switch over no goals must not report that list as used.
    func testAnOnSwitchOverAnEmptyListClaimsNothing() {
        let plan = SessionGoalUse().plan(activeTodayCount: 0, activeLongTermCount: 3)
        XCTAssertFalse(plan.usesShortTerm)
        XCTAssertTrue(plan.usesLongTerm)
    }

    /// Both switches start on, every time the screen opens: a sitting's choice is not a preference.
    func testBothSwitchesStartOn() {
        XCTAssertEqual(SessionGoalUse(), SessionGoalUse(usesToday: true, usesLongTerm: true))
    }

    // MARK: - The line under the question

    func testTheLineNamesTodaysGoalFirstThenTheRanking() {
        XCTAssertEqual(SessionGoalSummary.line(today: ["Build speed"], longTerm: ["Improvise"], use: .init()),
                       "First today\u{2019}s goal, Build speed. Then your long-term goals, in order.")
        XCTAssertEqual(SessionGoalSummary.line(today: ["A", "B"], longTerm: ["Improvise"], use: .init()),
                       "First today\u{2019}s goals, A and B. Then your long-term goals, in order.")
    }

    func testTheLineSaysOnlyTodayWhenLongTermIsOffOrEmpty() {
        let off = SessionGoalUse(usesToday: true, usesLongTerm: false)
        XCTAssertEqual(SessionGoalSummary.line(today: ["Build speed"], longTerm: ["Improvise"], use: off),
                       "Only today\u{2019}s goal, Build speed.")
        XCTAssertEqual(SessionGoalSummary.line(today: ["Build speed"], longTerm: [], use: .init()),
                       "Only today\u{2019}s goal, Build speed.")
    }

    func testTheLineNamesTheTopRankedGoalWhenOnlyLongTermIsInUse() {
        XCTAssertEqual(SessionGoalSummary.line(today: [], longTerm: ["Improvise", "Build speed"], use: .init()),
                       "Your long-term goals, in order, starting with Improvise.")
        let off = SessionGoalUse(usesToday: false, usesLongTerm: true)
        XCTAssertEqual(SessionGoalSummary.line(today: ["A"], longTerm: ["Improvise"], use: off),
                       "Your long-term goals, in order, starting with Improvise.")
    }

    /// Two different reasons for a quick session, said differently: having no goals, and having
    /// switched the ones there are off. The second must not read as if the goals were gone.
    func testTheLineTellsNoGoalsFromGoalsSwitchedOff() {
        XCTAssertEqual(SessionGoalSummary.line(today: [], longTerm: [], use: .init()),
                       "No goals yet, so you\u{2019}ll get a quick session from what\u{2019}s due.")
        XCTAssertEqual(SessionGoalSummary.line(today: ["A"], longTerm: ["B"],
                                               use: .init(usesToday: false, usesLongTerm: false)),
                       "No goals in use, so you\u{2019}ll get a quick session from what\u{2019}s due.")
    }

    /// The line is true in **every** state the switches and lists allow: it never names a list the
    /// plan leaves out, and it says *quick session* exactly when the plan falls back.
    func testTheLineAgreesWithThePlanInEveryState() {
        for usesToday in [true, false] {
            for usesLongTerm in [true, false] {
                for today in [[], ["T"]] as [[String]] {
                    for longTerm in [[], ["L"]] as [[String]] {
                        let use = SessionGoalUse(usesToday: usesToday, usesLongTerm: usesLongTerm)
                        let plan = use.plan(activeTodayCount: today.count, activeLongTermCount: longTerm.count)
                        let line = SessionGoalSummary.line(today: today, longTerm: longTerm, use: use)
                        let state = "today \(usesToday) \(today), long-term \(usesLongTerm) \(longTerm)"
                        XCTAssertEqual(line.contains("quick session"), plan.isQuickFallback, state)
                        XCTAssertEqual(line.contains("today\u{2019}s goal"), plan.usesShortTerm, state)
                        XCTAssertEqual(line.contains("long-term goals"), plan.usesLongTerm, state)
                    }
                }
            }
        }
    }

    func testAListOfTitlesReadsAsASentenceAndStopsAtThree() {
        XCTAssertEqual(SessionGoalSummary.list([]), "")
        XCTAssertEqual(SessionGoalSummary.list(["A"]), "A")
        XCTAssertEqual(SessionGoalSummary.list(["A", "B"]), "A and B")
        XCTAssertEqual(SessionGoalSummary.list(["A", "B", "C"]), "A, B and C")
        XCTAssertEqual(SessionGoalSummary.list(["A", "B", "C", "D"]), "A, B and 2 more")
        XCTAssertEqual(SessionGoalSummary.list(["A", "B", "C", "D", "E", "F"]), "A, B and 4 more")
    }

    // MARK: - Today's goals clear overnight

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/London") ?? .gmt
        return cal
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    func testAGoalIsTodaysUntilMidnightAndNotAfter() {
        XCTAssertTrue(TodaysGoals.isToday(date(10, 0, 1), now: date(10, 23, 59), calendar: calendar))
        XCTAssertTrue(TodaysGoals.isToday(date(10, 9), now: date(10, 9), calendar: calendar))
        XCTAssertFalse(TodaysGoals.isToday(date(9, 23, 59), now: date(10, 0, 1), calendar: calendar),
                       "a goal set a minute before midnight is yesterday's a minute after")
        XCTAssertFalse(TodaysGoals.isToday(date(3, 12), now: date(10, 12), calendar: calendar))
    }

    /// Uninserted `Goal`s: the filter reads only `dateAdded`, and a model never inserted needs no
    /// container (memory `swiftdata-insert-test-host-trap`).
    func testOnlyTodaysGoalsAreKeptAndInTheirOrder() {
        let now = date(10, 18)
        let yesterday = Goal(title: "Yesterday", dateAdded: date(9, 20))
        let morning = Goal(title: "Morning", dateAdded: date(10, 8))
        let evening = Goal(title: "Evening", dateAdded: date(10, 17))
        let lastWeek = Goal(title: "Last week", dateAdded: date(3, 12))
        let kept = Goal.todays([yesterday, morning, lastWeek, evening], now: now, calendar: calendar)
        XCTAssertEqual(kept.map(\.title), ["Morning", "Evening"])
        XCTAssertTrue(morning.isTodays(now: now, calendar: calendar))
        XCTAssertFalse(yesterday.isTodays(now: now, calendar: calendar))
    }

    // MARK: - Make long-term

    func testMakeLongTermKeepsTheNameAndSkillsAndGoesToTheBottom() {
        let goal = Goal(title: "Build speed", weight: 2.0, skillIDs: ["pick.alternate", "fret.legato"])
        let made = LongTermGoalStore.promoted(goal, below: 4)
        XCTAssertEqual(made.title, "Build speed")
        XCTAssertEqual(made.skillIDs, ["pick.alternate", "fret.legato"])
        XCTAssertEqual(made.order, 4, "below the four already ranked, so order stays contiguous")
        XCTAssertFalse(made.isMet)
        XCTAssertNotEqual(made.uid, goal.uid, "a new goal, not the old one renamed")
    }

    func testMakeLongTermHonoursTheCapOfTen() {
        XCTAssertTrue(LongTermGoalStore.hasRoom(forOneMoreAfter: 0))
        XCTAssertTrue(LongTermGoalStore.hasRoom(forOneMoreAfter: LongTermRank.maxGoals - 1))
        XCTAssertFalse(LongTermGoalStore.hasRoom(forOneMoreAfter: LongTermRank.maxGoals))
        XCTAssertFalse(LongTermGoalStore.hasRoom(forOneMoreAfter: LongTermRank.maxGoals + 3))
    }

    // MARK: - The question screen's words

    /// In rows of the session, the unit a routine card counts in: Quick is a warm-up and three.
    func testEachLengthSaysWhatItIsBuiltAs() {
        XCTAssertEqual(SessionLength.quick.outline(awayFromInstrument: false), "A warm-up and three blocks")
        XCTAssertEqual(SessionLength.focused.outline(awayFromInstrument: false),
                       "A warm-up, six blocks and a play-through")
        XCTAssertEqual(SessionLength.full.outline(awayFromInstrument: false),
                       "A warm-up, twelve blocks and a play-through")
    }

    /// Away from the instrument there is no warm-up and no play-through (ADR 0139 O3), so the line
    /// must not promise either.
    func testAwayTheOutlineOffersOnlyListeningWork() {
        XCTAssertEqual(SessionLength.quick.outline(awayFromInstrument: true), "Three blocks of listening work")
        XCTAssertEqual(SessionLength.focused.outline(awayFromInstrument: true), "Six blocks of listening work")
        XCTAssertEqual(SessionLength.full.outline(awayFromInstrument: true), "Twelve blocks of listening work")
        for length in SessionLength.allCases {
            let line = length.outline(awayFromInstrument: true)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("warm-up"), line)
            XCTAssertFalse(line.contains("play-through"), line)
        }
    }

    /// The outline counts the preset's own items, the rows it deals, so the words can't drift from
    /// what gets built.
    func testTheOutlineCountsThePresetsOwnRows() {
        XCTAssertEqual(SessionLength.blockWords(1), "one block")
        XCTAssertEqual(SessionLength.blockWords(3), "three blocks")
        XCTAssertEqual(SessionLength.blockWords(12), "twelve blocks")
        XCTAssertEqual(SessionLength.blockWords(15), "15 blocks")
        for length in SessionLength.allCases {
            XCTAssertTrue(length.outline(awayFromInstrument: false).contains(SessionLength.blockWords(length.items)))
        }
    }

    /// *Your usual* marks the length the profile's minutes a day point at, and none for *It varies*:
    /// that answer says there is no usual.
    func testYourUsualFollowsTheProfileAndIsAbsentWhenItVaries() {
        XCTAssertEqual(PracticeMinutes.short.usualSessionLength, .quick)
        XCTAssertEqual(PracticeMinutes.medium.usualSessionLength, .focused)
        XCTAssertEqual(PracticeMinutes.long.usualSessionLength, .full)
        XCTAssertNil(PracticeMinutes.varies.usualSessionLength)
    }

    // MARK: - Template integrity

    /// **The failure this exists to catch is silent.** A template whose skill id is misspelled, or
    /// which names a real taxonomy skill that no `ExerciseTemplate` can serve, still renders as a
    /// perfectly ordinary row — it simply deals nothing when the player generates a session. The
    /// six templates added alongside ADR 0171 D5 were hand-written against the taxonomy, which is
    /// exactly the circumstance this guards.
    func testEveryTemplateSkillExistsInTheTaxonomy() {
        for template in GoalTemplateLibrary.all {
            XCTAssertFalse(template.skillIDs.isEmpty, "\(template.id) seeds no skills")
            for skillID in template.skillIDs {
                XCTAssertNotNil(TechniqueTaxonomy.info(skillID),
                                "\(template.id) names '\(skillID)', which is not in the taxonomy")
            }
        }
    }

    /// Every seeded skill must be *resolvable*: either an `ExerciseTemplate` can serve it (Path A)
    /// or it is repertoire and routes to the goal's target song (Path B). A skill in neither is a
    /// row that schedules nothing.
    func testEveryTemplateSkillCanActuallyResolveToSomething() {
        for template in GoalTemplateLibrary.all {
            for skillID in template.skillIDs {
                let isRepertoire = TechniqueTaxonomy.info(skillID)?.mode.isRepertoire == true
                let servedByAFamily = !SkillFamilyMap.templates(forSkill: skillID).isEmpty
                XCTAssertTrue(isRepertoire || servedByAFamily,
                              "\(template.id) names '\(skillID)', which no exercise family serves "
                              + "and which is not song-routed — it would schedule nothing")
            }
        }
    }

    func testTemplateIdsAreUniqueAndResolveBackToTheirTemplate() {
        let ids = GoalTemplateLibrary.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "duplicate template id")
        for id in ids { XCTAssertEqual(GoalTemplateLibrary.template(id)?.id, id) }
    }

    /// Only a template that actually seeds a repertoire skill may claim to need a target song —
    /// otherwise the editor would ask for one it has no Path-B use for.
    func testOnlyRepertoireTemplatesRequireATargetSong() {
        for template in GoalTemplateLibrary.all where template.requiresTargetSong {
            XCTAssertTrue(template.skillIDs.contains { TechniqueTaxonomy.info($0)?.mode.isRepertoire == true },
                          "\(template.id) asks for a target song but seeds no repertoire skill")
        }
    }
}
