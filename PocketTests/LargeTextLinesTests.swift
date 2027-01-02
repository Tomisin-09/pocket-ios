import SwiftUI
import XCTest
@testable import Pocket

/// **What's kept to a line until the text is large** (ADR 0440 D7), and then has all it needs. At 235% on an iPhone SE, Undo said
/// *Deleted I D…*, and where an exercise began and where it is now was *80 → 9…*.
@available(iOS 18.0, *)
@MainActor
final class LargeTextLinesTests: XCTestCase {
    private static let noon = Date(timeIntervalSince1970: 1_798_891_200)

    override func setUp() async throws { try skipBeforeTextsSayHowTheyCameOut() }

    func testUndoSaysWhatItBringsBack() throws {
        let long = "Deleted I Don't Trust Myself With Loving You"
        func message(_ words: String, _ detail: String?) -> UndoToastView {
            UndoToastView(message: words, detail: detail, hint: "", clock: UndoMessageClock(), onClose: {}, onUndo: {})
        }
        for (words, detail) in [("Deleted Slow Bend", nil), (long, "Its 2 references stay in References")] {
            let says = [words, detail, "Undo"].compactMap { $0 }
            try assertWholeInLargeText(message(words, detail), says: says, words, margin: 16)
        }
        // And a pill of one line until then, however long the name.
        XCTAssertEqual(height(of: message(long, nil), width: 343, text: .xxxLarge),
                       height(of: message("Deleted Spider", nil), width: 343, text: .xxxLarge), accuracy: 0.5)
    }

    func testWhereItBeganAndWhereItIsNowAreWhole() throws {
        let exercise = JournalTimeline.ReadingSpan(first: .bpm(80, notesPerBeat: 2), latest: .bpm(120, notesPerBeat: 2),
                                                   since: Self.noon)
        try assertWholeInLargeText(JournalReadingSpanLine(span: exercise), says: [try XCTUnwrap(exercise.bpmText)],
                                   "an exercise", margin: 20)
        let loop = JournalTimeline.ReadingSpan(first: .loop(percent: 75), latest: .loop(percent: 100), since: Self.noon)
        try assertWholeInLargeText(JournalReadingSpanLine(span: loop), says: ["75%", "100%"], "a loop", margin: 20)
    }

    func testWhatWasPractisedIsWhole() throws {
        let names = ["Alternate picking in groups of five", "Slow Bend · Verse riff"]
        let units = names.map { SessionUnitRef(uid: UUID(), title: $0, kind: .exercise) }
        let chips = SessionUnitChips(units: units) { _ in {} }
        try assertWholeInLargeText(chips, says: names, "chips")
        // Each as wide as it likes, where they stood side by side with a word to a line.
        let screen = try DrawnScreen(chips.padding(.horizontal, 36), size: CGSize(width: 375, height: 900),
                                     text: .accessibility3)
        defer { screen.close() }
        let drawn = screen.read().drawn
        for name in names {
            XCTAssertEqual(drawn.filter { $0.letters == name.utf16.count }.map(\.lines).max(), 2, name)
        }
    }

    func testADayYouChoseIsWhole() throws {
        let day = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 23)))
        let chip = PracticeLogDayChip(day: day, unit: "month", clear: {})
        let says = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        try assertWholeInLargeText(chip, says: [says], "a day", margin: 20)
    }

    /// *Starts on C I root position* ran off both sides of the screen.
    func testTheChordUnderTheHandIsWhole() throws {
        let drill = TriadRun.starter.expanded(beatsPerBar: 4)
        for chord in [nil, 1, 6] {
            let line = DrillChordLine(drill: drill, chord: chord)
            try assertWholeInLargeText(line, says: [], "chord \(String(describing: chord))", margin: 20)
            XCTAssertLessThanOrEqual(width(of: line, in: 335, text: .accessibility3), 335)
        }
    }

    /// The tempos offered when a block ends, in a card in the page's margins.
    func testTheTemposABlockOffersAreWhole() throws {
        for phase in [RampPhase.warmup, .command, .reach] {
            for unit in [TempoUnit.bpm, .percent] {
                let row = Grid {
                    BlockDoneTempoRow(phase: phase, before: 104, after: 110, unit: unit, lower: {}, raise: {})
                }
                try assertWholeInLargeText(row, says: [phase.title, unit.inline(104), unit.inline(110)], phase.title)
                XCTAssertLessThanOrEqual(width(of: row, in: 303, text: .accessibility5), 303.5, phase.title)
            }
        }
    }

    /// The most the metronome's pill can say: a grouping, a row of beats edited by hand, a subdivision and a swing.
    func testTheTimeAndTheFeelAreWhole() throws {
        var feel = ClickFeel(signature: try XCTUnwrap(TimeSignature.presets.first { $0.name == "7/8" }))
        feel.setSubdivision(.eighths)
        feel.setSwing(.hard)
        feel.cycleBeat(at: 1)
        XCTAssertEqual(feel.summaryParts.count, 4)
        let says = "7/8 · " + feel.summaryParts.joined(separator: " · ") + "\u{A0} "
        try assertWholeInLargeText(MeterChip(feel: feel) {}, says: [says], "the pill", margin: 36)
        // And a pill as it was until then.
        XCTAssertEqual(height(of: MeterChip(feel: feel) {}, width: 327, text: .xxxLarge), 44, accuracy: 0.5)
    }

    /// A block in the list beside a run, on an iPad: its name has the card's width, with its number and its length over it.
    func testABlockBesideTheRunIsWhole() throws {
        let stage = RoutineStage(id: UUID(), title: "Pentatonic Warm-Up", reps: 1, plannedMinutes: 4,
                                 payload: .rest)
        let row = RoutineSetListRow(stage: stage, number: 2, isOnStage: true, isFinished: false,
                                    repLabel: "Rep 2 of 3", onTap: {})
        try assertWholeInLargeText(row, says: ["Pentatonic Warm-Up", "Rep 2 of 3"], "a block", margin: 15.5)
    }

    /// Each kind of chord and its notes, in *Which chord?*'s guide.
    func testAKindOfChordAndItsNotesAreWhole() throws {
        let guide = VStack { WhichChordGuide(player: QuizGuidePlayer(), spelling: .sharps) }
        let says = ChordKinds.asked.map(QuizCopy.kindChip).flatMap { [$0.name, $0.tones] }
        try assertWholeInLargeText(guide, says: says, "the guide", margin: 20,
                                   sizes: [.accessibility1, .accessibility3])
    }
}
