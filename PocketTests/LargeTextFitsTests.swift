import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// What can't grow as far as the text does (design brief §3.2): a neck, a chord board, the tuner's note, a round's count on its
/// side. Each lost its words at the largest text size, or well before it, with every other test green.
@available(iOS 18.0, *)
@MainActor
final class LargeTextFitsTests: XCTestCase {

    private static let sizes: [DynamicTypeSize] = [.xSmall, .large, .xxLarge, .xxxLarge,
                                                   .accessibility1, .accessibility2, .accessibility3, .accessibility4,
                                                   .accessibility5]
    /// An iPhone SE's width, and a phone's with Display Zoom on, the narrowest there is.
    private static let phones: [CGFloat] = [375, 320]
    /// What an SE leaves the tuner under its bar, with *Start practising* under it too.
    private static let overStartPractising: CGFloat = 540
    /// Kept to the end of the run: a page on its way out still reads its routine (`RoutineMadeOnOpeningTests`).
    private static var stores: [ModelContainer] = []

    override func setUp() async throws {
        let ios18 = OperatingSystemVersion(majorVersion: 18, minorVersion: 0, patchVersion: 0)
        try XCTSkipUnless(ProcessInfo.processInfo.isOperatingSystemAtLeast(ios18),
                          "only from iOS 18 does a text say how it came out")
    }

    /// What `view` says on a screen of `size`, and whether it has to be scrolled to be read.
    private func read(_ view: some View, _ size: CGSize, _ text: DynamicTypeSize) throws -> (ReadsEachText.Page, Bool) {
        let screen = try DrawnScreen(view, size: size, text: text)
        defer { screen.close() }
        return (screen.read(), screen.scrolls)
    }

    // MARK: - Necks

    /// A neck's cells stay the size they are. Past `xxxLarge` every sharp and flat on it was an ellipsis.
    func testEveryNameOnTheNeckIsWhole() throws {
        // Half a step down, so every string is named with a sharp or a flat too.
        let open = [63, 58, 54, 49, 44, 39]
        let tiers: [NeckNeighbours.Tier?] = [.current, .before(1), .after(1), .other, nil, nil]
        for spelling in NoteSpelling.allCases {
            let board = FretNeckBoard(stringNames: open.map { spelling.name(pitchClass: $0) }, maxFret: 11,
                                      scrollTarget: nil) { string, fret in
                NeckSpotDot(name: spelling.name(pitchClass: open[string] + fret), tier: tiers[string], number: 12,
                            surface: .wood)
            }
            let usual = height(of: board, width: 480, text: .large)
            for text in Self.sizes {
                let (page, _) = try read(board, CGSize(width: 480, height: 260), text)
                XCTAssertGreaterThanOrEqual(page.texts, 6 * 12 + 2 * 12 + 6 + 12, "it drew too little to tell")
                XCTAssertEqual(page.cut, 0, "\(spelling) at \(text)")
                XCTAssertEqual(page.drawn.map(\.lines).max(), 1, "\(spelling) at \(text)")
                XCTAssertEqual(height(of: board, width: 480, text: text), usual, accuracy: 0.1,
                               "at \(text) the names aren't beside their own strings")
            }
        }
        let dot = NeckSpotDot(name: "G♭", tier: .current)
        let (alone, _) = try read(dot, CGSize(width: 60, height: 60), .accessibility5)
        XCTAssertGreaterThan(alone.cut, 0, "this can't tell when a name is cut")
    }

    /// The board a run plays on, whose strings and frets don't grow either: their names ran into each other.
    func testTheRunningBoardsNamesStopGrowing() throws {
        let board = FretboardGrid(drill: ScaleRun.aMinorPentatonic.expanded(beatsPerBar: 4))
        for width in Self.phones {
            var widest: [DynamicTypeSize: CGFloat] = [:]
            for text in Self.sizes {
                let (page, _) = try read(board, CGSize(width: width, height: 180), text)
                XCTAssertGreaterThanOrEqual(page.texts, 6 + 4, "it drew too little to tell")
                widest[text] = page.drawn.map(\.width).max()
            }
            let usual = try XCTUnwrap(widest[.large]), most = try XCTUnwrap(widest[.xxxLarge])
            XCTAssertGreaterThan(most, usual, "they grow while there's room")
            for text in [DynamicTypeSize.accessibility1, .accessibility5] {
                XCTAssertEqual(try XCTUnwrap(widest[text]), most, accuracy: 0.1, "at \(text)")
            }
        }
    }

    /// A fret from the 10th up lost its second digit at the largest sizes: it was on a line of its own, out of sight.
    func testEveryFretOnTheChordBoardSaysItsNumber() throws {
        let board = ChordBoardEditor(frets: .constant([24, 23, nil, 1, 0, nil]),
                                     labels: ["G♭", "D♭", nil, "♭7", "♯11", nil])
        for room in Self.phones.map({ $0 - 2 * 16 }) {           // its sheet's margins
            for text in Self.sizes {
                let (page, scrolls) = try read(board, CGSize(width: room, height: 420), text)
                XCTAssertTrue(scrolls, "it isn't the whole neck")
                XCTAssertGreaterThanOrEqual(page.texts, 24 + 6 + 6 + 4, "it drew too little to tell")
                XCTAssertEqual(page.cut, 0, "at \(text) in \(room)")
                XCTAssertEqual(page.drawn.map(\.lines).max(), 1, "at \(text) in \(room) a number is broken in two")
                XCTAssertLessThanOrEqual(width(of: board, in: room, text: text), room, "at \(text) it's off the phone")
            }
        }
    }

    // MARK: - The tuner

    private func tuner(_ mode: TunerMode, _ status: TunerStatus, isSounding: Bool = false) throws -> TunerFace {
        let strings = try XCTUnwrap(Instrument.guitar.tunings.first { $0.name == "Half step down" })
        let cents: [TunerStatus: Double] = [.locked: 1, .inTune: 4, .flat: -30, .sharp: 30]
        // G♭, the widest there is.
        let reading = cents[status].map { TunerReading(midiNote: 66, octave: 4, cents: $0, spelling: .flats) }
        return TunerFace(reading: reading, isConfirmed: status == .locked, mode: mode, tuning: strings,
                         referenceA: 440, spelling: .flats, isSounding: isSounding,
                         soundingString: isSounding && mode == .guided ? 0 : nil, hear: { _, _ in })
    }

    /// It ran under its own bar on an iPhone SE, and left *Start practising* off the foot of it.
    func testTheTunerFitsTheSmallestPhoneAndStaysPutAsYouTune() throws {
        for width in Self.phones {
            for mode in TunerMode.allCases {
                var faces = try TunerStatus.allCases.map { try tuner(mode, $0) }
                faces.append(try tuner(mode, .flat, isSounding: true))
                for text in DynamicTypeSize.allCases {
                    let heights = faces.map { height(of: $0, width: width, text: text) }
                    let least = try XCTUnwrap(heights.min()), most = try XCTUnwrap(heights.max())
                    XCTAssertGreaterThan(least, 300, "it drew nothing")
                    XCTAssertEqual(least, most, accuracy: 0.1, "\(mode) at \(text) in \(width): it moves as you tune")
                    if width == 375, text <= .xxxLarge {
                        XCTAssertLessThanOrEqual(most, Self.overStartPractising, "\(mode) at \(text) has to scroll")
                    }
                }
            }
        }
    }

    func testNothingTheTunerSaysIsCut() throws {
        // *Playing G♭4…* is the longest thing on it, and only there while the note sounds.
        let states = TunerStatus.allCases.map { ($0, false) } + [(.flat, true)]
        for width in Self.phones {
            for mode in TunerMode.allCases {
                for (status, isSounding) in states {
                    let face = try tuner(mode, status, isSounding: isSounding)
                    for text in Self.sizes {
                        let room = CGSize(width: width, height: Self.overStartPractising)
                        let (page, scrolls) = try read(face, room, text)
                        let state = "\(mode), \(status)\(isSounding ? ", sounding," : "") at \(text) in \(width)"
                        XCTAssertGreaterThanOrEqual(page.texts, 6, "it drew too little to tell")
                        XCTAssertEqual(page.cut, 0, state)
                        func lines(of words: String) -> Int? {
                            page.drawn.filter { $0.letters == words.count }.map(\.lines).max()
                        }
                        XCTAssertEqual(lines(of: "Listening…"), status == .listening ? 1 : nil, state)
                        if mode == .chromatic {
                            XCTAssertLessThanOrEqual(try XCTUnwrap(lines(of: "A440 · Chromatic")), 2, state)
                        }
                        if width == 375, text <= .xxxLarge { XCTAssertFalse(scrolls, state) }
                        if text == .accessibility5 { XCTAssertTrue(scrolls, "\(state): out of reach") }
                    }
                }
            }
        }
    }

    /// The question a routine opens with, squeezed between its picture and its answers, lost its last few words.
    func testTuneUpFirstSaysItAll() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        Self.stores.append(container)
        let routine = Routine(name: "Morning"), drill = Exercise(name: "Triads", template: .basic)
        let block = RoutineItem.item(drill, order: 0)
        container.mainContext.insert(routine)
        container.mainContext.insert(drill)
        container.mainContext.insert(block)
        block.routine = routine
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "LargeTextFitsTests"))
        defer { defaults.removePersistentDomain(forName: "LargeTextFitsTests") }
        // An SE's screen under the clock, and the same phone's with Display Zoom on.
        for size in [CGSize(width: 375, height: 647), CGSize(width: 320, height: 548)] {
            for text in Self.sizes {
                let player = RoutinePlayerView(routine: routine).modelContainer(container).defaultAppStorage(defaults)
                let (page, scrolls) = try read(player, size, text)
                XCTAssertGreaterThanOrEqual(page.texts, 5, "the question, what it means, and three answers")
                XCTAssertEqual(page.cut, 0, "at \(text) in \(size.width)")
                if text == .large { XCTAssertFalse(scrolls) }
                if text == .accessibility5 { XCTAssertTrue(scrolls, "the end of it is out of reach") }
            }
        }
    }

    // MARK: - Puzzles

    /// *From an earlier round* shared its line with the group, and broke it into *Fretboar* and *d*.
    func testAQuestionsGroupIsOnOneLineHoweverLargeTheText() throws {
        let groups = Dictionary(grouping: Quiz.allCases, by: \.group).compactMap(\.value.first)
        XCTAssertEqual(groups.count, 4)
        for quiz in groups {
            // As a question's page holds it.
            let header = QuizQuestionHeader(quiz: quiz, isBack: true, title: "Name this note")
                .fixedSize(horizontal: false, vertical: true)
            for width in Self.phones {
                for text in Self.sizes {
                    let (page, _) = try read(header, CGSize(width: width, height: 700), text)
                    XCTAssertEqual(page.cut, 0, "\(quiz.group) at \(text) in \(width)")
                    let group = page.drawn.filter { $0.letters == QuizCopy.name(quiz.group).count }
                    XCTAssertFalse(group.isEmpty, "\(quiz.group) at \(text): it isn't there")
                    XCTAssertEqual(group.map(\.lines).max(), 1, "\(quiz.group) at \(text) in \(width)")
                }
            }
        }
    }

    /// On its side a question's row ends where the count starts, and with large text *Show the rest* touched *10 / 15*. The
    /// text on a turned round stops at `xxxLarge` (`QuizRoundView`).
    func testACountOnItsSideKeepsClearOfTheQuestion() throws {
        let question = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: 1), options: .everything)
        let items = Array(repeating: QuizRound.Item(question: .nameTheNote(question), isBack: false), count: 15)
        var progress = QuizRoundProgress(items: items, startedAt: .now)
        for _ in 1..<10 {
            progress.answer(.right)
            progress.next(at: .now)
        }
        for clock in [nil, QuizClock(startedAt: .now.addingTimeInterval(-754))] {
            let bar = QuizRoundBar(progress: progress, isAnswered: false, clock: clock, isFullScreen: true,
                                   turn: {}, close: {}).environment(\.quizIsShort, true)
            for text in Self.sizes where text <= .xxxLarge {
                let (page, _) = try read(bar, CGSize(width: 667, height: 64), text)
                XCTAssertGreaterThanOrEqual(page.texts, clock == nil ? 1 : 2)
                XCTAssertEqual(page.cut, 0, "at \(text)")
                XCTAssertLessThanOrEqual(try XCTUnwrap(page.drawn.map(\.width).max()), 65.1, "at \(text)")
            }
        }
    }

    // MARK: - Quick look

    /// Each of its four puzzles, before a look and after one: the button's words whole, and the page no wider than the phone.
    func testQuickLookIsWholeHoweverLargeTheText() throws {
        var settings = QuizSettings()
        settings.triadsAsk = .name
        for quiz in QuizLooks.quizzes { settings.looks[quiz] = .oneSecond }
        var generator = SeededGenerator(seed: 21)
        for quiz in QuizLooks.quizzes {
            let made = QuizRound.make(quizzes: [quiz], settings: settings, length: 20, missed: [], using: &generator)
            let item = try XCTUnwrap(made.first { settings.look(for: $0.question) != nil })
            for width in Self.phones {
                for text in Self.sizes {
                    for hasLooked in [false, true] {
                        let model = QuizRoundModel(items: [item], quizzes: [quiz], settings: settings, spelling: .flats,
                                                   instrument: .guitar, tapPause: .none, isVoiceOverOn: false)
                        if hasLooked {
                            model.looking?.start()
                            model.looking?.cover()
                            model.looking?.hide()
                        }
                        let words = hasLooked ? QuizCopy.lookAgain : QuizCopy.showIt
                        let (page, _) = try read(QuizRoundView(model: model, anotherRound: nil),
                                                 CGSize(width: width, height: 647), text)
                        let state = "\(quiz), \(words) at \(text) in \(width)"
                        XCTAssertEqual(page.cut, 0, state)
                        // *Look* over *again* on the narrowest phone at the very largest: a line a word, and neither broken.
                        let most = hasLooked ? 2 : 1
                        XCTAssertTrue(page.drawn.contains { $0.letters == words.count && $0.lines <= most }, state)
                    }
                }
            }
        }
    }

    // MARK: - A song with no audio

    /// From 235% its words alone are taller than a small iPhone, and both ways out are under them.
    func testAMissingSongsNoticeScrollsOnceItsTallerThanTheScreen() throws {
        for size in [CGSize(width: 375, height: 603), CGSize(width: 667, height: 320)] {
            for text in Self.sizes {
                let (page, scrolls) = try read(missingAudio, size, text), state = "\(size) at \(text)"
                XCTAssertEqual(scrolls, height(of: missingAudio, width: size.width, text: text) > size.height, state)
                XCTAssertEqual(page.cut, 0, state)
                let words = ["This song's audio is missing", "Find the file", "Not now"]
                XCTAssertEqual(page.broken(saying: words, hyphens: text > .accessibility3), [], state)
                if text == .large { XCTAssertFalse(scrolls, state) }
                if text == .accessibility3 { XCTAssertTrue(scrolls, state) }
            }
        }
    }

    private var missingAudio: some View { AudioUnavailableNotice(cause: .linkBroken, onRelink: {}, onLeave: {}) }
}
