import SwiftUI
import WidgetKit
import XCTest
@testable import Pocket

/// The widgets as they're drawn (ADR 0396 D3). A widget can't grow, so what it says has to fit an iPhone SE's, 148 points
/// high with 16 of margin all round, and no word may be cut on the two that are smaller still.
@MainActor
final class WidgetFacesTests: XCTestCase {

    private static let small = CGSize(width: 116, height: 116)
    private static let medium = CGSize(width: 289, height: 116)

    /// How tall `face` has to be at `width`, with its spacers at their least.
    private func height(_ face: some View, width: CGFloat, text: DynamicTypeSize) -> CGFloat {
        let view = face.environment(\.dynamicTypeSize, text)
            .frame(width: width).fixedSize(horizontal: false, vertical: true)
        return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1_000)).height
    }

    private func assertFits(_ face: some View, in size: CGSize, _ name: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        TextFace.Choice.inEach { words in
            for text in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility5] {
                let needed = height(face, width: size.width, text: text)
                XCTAssertGreaterThan(needed, 50, "\(name) at \(text) drew nothing", file: file, line: line)
                XCTAssertLessThanOrEqual(needed, size.height, "\(name) at \(text), \(words)", file: file, line: line)
            }
        }
    }

    func testEveryWidgetFitsTheSmallestPhonesWidgetAtEveryTextSize() throws {
        let look = WidgetLook(theme: .standard), song = try XCTUnwrap(WidgetSnapshot.example.song)
        assertFits(SongWidgetFace(song: song, look: look, day: .now, isWide: false), in: Self.small, "small song")
        assertFits(SongWidgetFace(song: song, look: look, day: .now, isWide: true), in: Self.medium, "medium song")
        assertFits(SongWidgetFace(song: nil, look: look, day: .now, isWide: false), in: Self.small, "day one")
        assertFits(MetronomeWidgetFace(click: .init(bpm: 288, marking: "Prestissimo", meter: "12/8"), look: look),
                   in: Self.small, "metronome")
        assertFits(MetronomeWidgetFace(click: .init(bpm: 288, marking: "Prestissimo", meter: "12/8", isOn: true),
                                       look: look), in: Self.small, "metronome, clicking")
        assertFits(TunerWidgetFace(tuner: .init(), look: look), in: Self.small, "tuner")
    }

    /// The same for the reminder's (ADR 0406).
    func testTheRemindersWidgetFitsWhateverItSays() throws {
        let look = WidgetLook(theme: .standard)
        for (name, reminders) in try everyReminder() {
            assertFits(ReminderWidgetFace(reminders: reminders, look: look, now: .now, isWide: false), in: Self.small,
                       "small reminder, \(name)")
            assertFits(ReminderWidgetFace(reminders: reminders, look: look, now: .now, isWide: true), in: Self.medium,
                       "medium reminder, \(name)")
        }
    }

    /// A name that runs to two lines, more blocks than there's room for, and each thing it can say instead.
    private func everyReminder() throws -> [(name: String, reminders: WidgetSnapshot.Reminders?)] {
        var long = try XCTUnwrap(WidgetSnapshot.example.reminders)
        long.routines[0].name = "Fingerpicking and string skipping"
        long.routines[0].symbols = Array(repeating: "stairs", count: 14)
        (long.routines[0].size, long.routines[0].shortSize) = ("14 blocks, about 125 minutes", "14 blocks, ~125 min")
        var locked = long, silent = long
        locked.isLocked = true
        silent.isSilent = true
        return [("set", long), ("locked", locked), ("silent", silent), ("nothing", nil),
                ("nothing, locked", .init(isLocked: true))]
    }

    /// The time is the point of it, and an American phone's *TOMORROW 10:30 AM* is as long as one gets. Drawn, since a line
    /// that's cut is no shorter and no taller than one that isn't.
    func testNothingTheReminderSaysIsCut() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("only from iOS 18 does a text say it was cut") }
        let look = WidgetLook(theme: .standard), american = Locale(identifier: "en_US")
        let noon = try XCTUnwrap(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now))
        var reminders = try XCTUnwrap(WidgetSnapshot.example.reminders)
        (reminders.routines[0].schedule.hour, reminders.routines[0].schedule.minute) = (10, 30)
        let next = try XCTUnwrap(reminders.showing(at: noon))
        XCTAssertEqual(WidgetDay.words(forReminder: next.date, on: noon, locale: american)
            .replacingOccurrences(of: "\u{202F}", with: " "), "Tomorrow 10:30 AM")
        func face(isWide: Bool) -> some View {
            ReminderWidgetFace(reminders: reminders, look: look, now: noon, isWide: isWide, locale: american)
        }
        try TextFace.Choice.inEach { words in
            for text in [DynamicTypeSize.xSmall, .medium, .large, .xxxLarge, .accessibility5] {
                for (size, isWide) in [(Self.small, false), (Self.medium, true)] {
                    let page = try drawn(face(isWide: isWide), in: size, text: text)
                    XCTAssertGreaterThan(page.texts, 2, "it drew too little to tell")
                    XCTAssertEqual(page.cut, 0, "\(isWide ? "medium" : "small") at \(text), \(words)")
                }
            }
        }
        let narrow = try drawn(face(isWide: false), in: CGSize(width: 60, height: 116), text: .large)
        XCTAssertGreaterThan(narrow.cut, 0, "this can't tell when a line is cut")
    }

    @available(iOS 18.0, *)
    private func drawn(_ face: some View, in size: CGSize, text: DynamicTypeSize) throws -> ReadsEachText.Page {
        let page = ReadsEachText.Page()
        let view = face.frame(width: size.width, height: size.height).environment(\.dynamicTypeSize, text)
            .textRenderer(ReadsEachText(page: page))
        XCTAssertNotNil(ImageRenderer(content: view).cgImage)
        return page
    }

    /// And the puzzle's (ADR 0407), whatever it asks.
    func testThePuzzlesWidgetFitsWhateverItAsks() throws {
        let look = WidgetLook(theme: .standard)
        for (name, showing) in try longestPuzzles() {
            assertFits(PuzzleWidgetFace(showing: showing, look: look, isWide: false), in: Self.small, "small \(name)")
            assertFits(PuzzleWidgetFace(showing: showing, look: look, isWide: true), in: Self.medium, "medium \(name)")
        }
        assertFits(PuzzleWidgetFace(showing: nil, look: look, isWide: false), in: Self.small, "small puzzle, none")
        assertFits(PuzzleWidgetFace(showing: nil, look: look, isWide: true), in: Self.medium, "medium puzzle, none")
    }

    func testNothingThePuzzleSaysIsCut() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("only from iOS 18 does a text say it was cut") }
        let look = WidgetLook(theme: .standard)
        let puzzles = try longestPuzzles()
        try TextFace.Choice.inEach { words in
            for (name, showing) in puzzles {
                for text in [DynamicTypeSize.xSmall, .large, .accessibility5] {
                    for (size, isWide) in [(Self.small, false), (Self.medium, true)] {
                        let face = PuzzleWidgetFace(showing: showing, look: look, isWide: isWide)
                        let page = try drawn(face, in: size, text: text)
                        XCTAssertGreaterThan(page.texts, 1, "it drew too little to tell")
                        XCTAssertEqual(page.cut, 0, "\(isWide ? "medium" : "small") \(name) at \(text), \(words)")
                    }
                }
            }
        }
    }

    /// The longest words each puzzle has on either neck, asked, answered right and answered wrong.
    private func longestPuzzles() throws -> [(name: String, showing: WidgetPuzzles.Showing)] {
        var settings = QuizSettings(), generator = SeededGenerator(seed: 5)
        settings.nameTheNote = .everything
        (settings.numbers, settings.numberKeys) = (.allSix, .all)
        func longest(_ all: [WidgetPuzzles.Question], _ words: (WidgetPuzzles.Question) -> String) throws
            -> WidgetPuzzles.Question {
            try XCTUnwrap(all.max { words($0).count < words($1).count })
        }
        var found: [(name: String, showing: WidgetPuzzles.Showing)] = []
        for instrument in Instrument.allCases {
            let source = WidgetPuzzles.Source(settings: settings, instrument: instrument, spelling: .flats)
            for puzzle in WidgetPuzzle.allCases {
                let made = source.questions(for: puzzle, using: &generator)
                for question in [try longest(made) { $0.wrong + ($0.line ?? "") },
                                 try longest(made) { $0.choices.map(\.text).joined() }] {
                    for pick in [nil, question.answer, (question.answer + 1) % question.choices.count] {
                        found.append(("\(puzzle) on \(instrument), \(pick.map(String.init) ?? "asked")",
                                      .init(question: question, pick: pick)))
                    }
                }
            }
        }
        return found
    }

    /// What VoiceOver hears: the question, then whether that was right and what it is.
    func testThePuzzleIsReadInWords() {
        let question = WidgetPuzzles.Showing.example.question
        func spoken(_ pick: Int?) -> String { PuzzleWidgetFace.spoken(.init(question: question, pick: pick)) }
        XCTAssertEqual(spoken(nil), "Name this note. Fret 3 on the low E string.")
        XCTAssertEqual(spoken(1), "Right. G. Fret 3 on the low E string.")
        XCTAssertEqual(spoken(0), "Wrong. It's G. Fret 3 on the low E string.")
    }

    /// The small widget says everything in one go, so an answer that doesn't say what was asked comes after the question.
    func testAnAnswerIsNeverReadWithoutWhatWasAsked() throws {
        var generator = SeededGenerator(seed: 8)
        for puzzle in WidgetPuzzle.allCases {
            let question = try XCTUnwrap(WidgetPuzzles.Source().questions(for: puzzle, using: &generator).first)
            for pick in question.choices.indices {
                let spoken = PuzzleWidgetFace.spoken(.init(question: question, pick: pick))
                XCTAssertTrue(spoken.contains(question.spoken), "\(puzzle): \(spoken)")
                XCTAssertTrue(spoken.contains(pick == question.answer ? "Right. \(question.right)." : question.wrong),
                              spoken)
            }
        }
    }

    /// A note takes the place of any marker it would cover part of: the middle one from the two middle strings, and at the
    /// 12th fret each of the two from the strings on either side of it.
    func testAMarkerStepsAsideForANoteBesideIt() {
        func shown(_ string: Int, at fret: Int, of strings: Int = 6) -> [Int] {
            WidgetNeck.Grid(neck: .init(strings: Array(repeating: "E", count: strings), muted: [], first: 7,
                                        dots: [.init(string: string, fret: fret, role: .asked, answer: "E")]),
                            size: CGSize(width: 137, height: 116)).shownMarkers(at: fret)
        }
        XCTAssertEqual((0..<6).map { shown($0, at: 9) }, [[3], [3], [], [], [3], [3]])
        XCTAssertEqual((0..<6).map { shown($0, at: 12) }, [[2, 4], [4], [4], [2], [2], [2, 4]])
        XCTAssertEqual((0..<4).map { shown($0, at: 12, of: 4) }, [[3], [3], [1], [1]])
        XCTAssertEqual(shown(2, at: 8), [], "there's no marker at the 8th")
    }

    /// Every note stands on its own string between its own two wires, inside the picture, on every six frets there are.
    func testANoteStandsAtItsFret() {
        // An iPhone SE's medium and small, then the smallest there are.
        for size in [CGSize(width: 137, height: 116), CGSize(width: 116, height: 84),
                     CGSize(width: 123, height: 109), CGSize(width: 109, height: 77)] {
            for first in 0...(QuizNeck.frets.upperBound - WidgetPuzzles.Neck.fretsShown + 1) {
                let neck = WidgetPuzzles.Neck(strings: ["e", "B", "G", "D", "A", "E"], muted: [], first: first,
                                              dots: [])
                let grid = WidgetNeck.Grid(neck: neck, size: size)
                var edge = WidgetNeck.Grid.letters
                for fret in grid.frets {
                    let column = grid.column(of: fret)
                    XCTAssertEqual(column.lowerBound, edge, accuracy: 0.01, "fret \(fret) from \(first)")
                    XCTAssertGreaterThan(column.upperBound - column.lowerBound, 13)
                    edge = column.upperBound
                    for string in grid.markers(at: fret) {
                        let marker = grid.marker(at: fret, above: string)
                        XCTAssertTrue(column.contains(marker.x))
                        let between = (grid.middle(of: string - 1) + grid.middle(of: string)) / 2
                        XCTAssertEqual(marker.y, between, accuracy: 0.01)
                    }
                    let isNumbered = first > 0 && [3, 5, 7, 9, 12].contains(fret)
                    XCTAssertEqual(grid.number(at: fret)?.text, isNumbered ? "\(fret)" : nil)
                }
                XCTAssertEqual(edge, size.width, accuracy: 0.01)
                XCTAssertGreaterThan(grid.middle(of: 0), 0)
                XCTAssertLessThan(grid.middle(of: 5), size.height - (first > 0 ? WidgetNeck.Grid.numbers : 0))
            }
        }
    }

    func testMoreBlocksThanFitAreCounted() {
        XCTAssertEqual([0, 1, 6, 7, 14].map(ReminderWidgetFace.hidden(of:)), [0, 0, 0, 2, 9])
    }

    /// VoiceOver hears the bell and the lock in words, and never both.
    func testTheReminderIsReadAsOneThing() throws {
        var reminders = try XCTUnwrap(WidgetSnapshot.example.reminders)
        let now = Date.now, next = try XCTUnwrap(reminders.showing(at: now))
        let day = WidgetDay.words(forReminder: next.date, on: now)
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. 6 blocks, about 8 minutes")
        reminders.isSilent = true
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. 6 blocks, about 8 minutes. Notifications are off")
        reminders.isLocked = true
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. Practising is part of the plan")
        XCTAssertEqual("\(ReminderWidgetFace.needsPlan).", PlanWallCopy.headline(returning: false),
                       "the wall's own words")
    }

    func testTheSmallSongKeepsTheLouderOfEachPairOfBars() {
        XCTAssertEqual(SongWidgetFace.halved([1, 9, 4, 2, 7]), [9, 4, 7])
        XCTAssertEqual(SongWidgetFace.halved([]), [])
    }

    /// A tinted Home Screen keeps how solid each thing is and drops its colour, so the ▶ needs a fainter disc behind it.
    func testABadgeKeepsItsSymbolWhenTheHomeScreenIsTinted() throws {
        for (mode, disc) in [(WidgetRenderingMode.fullColor, 1.0), (.accented, 0.2)] {
            let badge = WidgetBadge(symbol: "play.fill", ink: .black, fill: .black)
                .environment(\.widgetRenderingMode, mode)
            let image = try XCTUnwrap(ImageRenderer(content: badge).cgImage)
            XCTAssertEqual(try alpha(of: image, across: 0.5, down: 0.08), disc, accuracy: 0.03, "\(mode) disc")
            XCTAssertEqual(try alpha(of: image, across: 0.5, down: 0.5), 1, accuracy: 0.03, "\(mode) symbol")
        }
    }

    /// ▶ or ■, and nothing in between.
    func testTheMetronomesButtonSaysWhetherItsClicking() throws {
        func picture(_ isOn: Bool?) throws -> Data {
            let face = MetronomeWidgetFace(click: .init(isOn: isOn), look: WidgetLook(theme: .standard))
                .frame(width: Self.small.width, height: Self.small.height)
            let image = try XCTUnwrap(ImageRenderer(content: face).uiImage)
            return try XCTUnwrap(image.pngData())
        }
        XCTAssertNotEqual(try picture(nil), try picture(true))
        XCTAssertEqual(try picture(nil), try picture(false))
    }

    /// How solid one point of `image` is, 0 to 1. The point is a share of its width and its height.
    private func alpha(of image: CGImage, across: CGFloat, down: CGFloat) throws -> Double {
        var pixel: [UInt8] = [0, 0, 0, 0]
        let made = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                             space: CGColorSpaceCreateDeviceRGB(),
                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = try XCTUnwrap(made), size = CGSize(width: image.width, height: image.height)
        let origin = CGPoint(x: -size.width * across, y: -size.height * (1 - down))
        context.draw(image, in: CGRect(origin: origin, size: size))
        return Double(pixel[3]) / 255
    }
}

// MARK: - What's said, and the colours

extension WidgetFacesTests {
    /// VoiceOver hears one sentence for the card, with nothing said for what isn't there.
    func testTheSongIsReadAsOneThing() throws {
        var song = try XCTUnwrap(WidgetSnapshot.example.song)
        XCTAssertEqual(SongWidgetFace.spoken(song, practised: "Yesterday"),
                       "Jump back in. Binta. Jack Trader. Last practised yesterday. Slowest loop at 75 percent")
        song.artist = ""
        song.spokenSpeed = nil
        XCTAssertEqual(SongWidgetFace.spoken(song, practised: "Today"), "Jump back in. Binta. Last practised today")
    }

    /// Every colour a widget names is in the catalog, in every theme: one that isn't draws clear, and says nothing.
    func testEveryThemesColoursAreInTheCatalog() {
        let roles: [ThemeRole] = [.practice, .practiceButton, .practiceCardWash, .practiceCircleWash, .metronome,
                                  .metronomeButton, .metronomeCardWash, .metronomeCircleWash,
                                  .toolkit, .toolkitButton, .toolkitCardWash, .toolkitCircleWash]
        for theme in MoonTheme.allCases {
            for role in roles {
                XCTAssertNotNil(UIColor(named: theme.colorSet(role)), "\(theme) \(role)")
            }
        }
    }
}

// MARK: - The smallest there are

/// Two are smaller than an iPhone SE's, each 141 points high (ADR 0413 D5): an iPad mini's, and a small iPhone's with
/// Display Zoom on. The iPhone's medium is the narrower, so it stands for both. There a face may shrink and close up, and
/// lean into the margin by no more than half of it, but it says every word. What fits there fits anywhere.
extension WidgetFacesTests {

    func testNoWordIsCutOnTheSmallestWidgets() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("only from iOS 18 does a text say it was cut") }
        try TextFace.Choice.inEach { words in
            for size in [CGSize(width: 109, height: 109), CGSize(width: 260, height: 109)] {
                for (name, face) in try everyFace(isWide: size.width > size.height) {
                    for text in [DynamicTypeSize.large, .accessibility5] {
                        try assertWhole(face, in: size, text: text, "\(name), \(size.width) wide at \(text), \(words)")
                    }
                }
            }
        }
    }

    @available(iOS 18.0, *)
    private func assertWhole(_ face: some View, in size: CGSize, text: DynamicTypeSize, _ which: String) throws {
        let page = try drawn(face, in: size, text: text)
        XCTAssertGreaterThan(page.texts, 0, "\(which) drew nothing")
        XCTAssertEqual(page.cut, 0, which)
        let taken = UIHostingController(rootView: face.environment(\.dynamicTypeSize, text)).sizeThatFits(in: size)
        XCTAssertLessThanOrEqual(taken.height, size.height + 16, which)
        XCTAssertLessThanOrEqual(taken.width, size.width + 16, which)
    }

    private func everyFace(isWide: Bool) throws -> [(name: String, face: AnyView)] {
        let look = WidgetLook(theme: .standard), example = WidgetSnapshot.example
        var faces: [(name: String, face: AnyView)] = []
        for (name, song) in [("song", example.song), ("day one", nil)] {
            faces.append((name, AnyView(SongWidgetFace(song: song, look: look, day: .now, isWide: isWide))))
        }
        for (name, reminders) in try everyReminder() + [("example", example.reminders)] {
            faces.append(("reminder, \(name)", AnyView(
                ReminderWidgetFace(reminders: reminders, look: look, now: .now, isWide: isWide))))
        }
        for (name, showing) in try longestPuzzles() + [("no puzzle", nil)] {
            faces.append((name, AnyView(PuzzleWidgetFace(showing: showing, look: look, isWide: isWide))))
        }
        if isWide { return faces }      // the tools are small ones only
        for click in [WidgetSnapshot.LastClick(), .init(bpm: 288, marking: "Prestissimo", meter: "12/8", isOn: true)] {
            faces.append(("metronome at \(click.bpm)", AnyView(MetronomeWidgetFace(click: click, look: look))))
        }
        for tuning in Instrument.allCases.flatMap(\.tunings) {
            let tuner = WidgetSnapshot.TunerSetting(line: "\(tuning.name) · A440", strings: tuning.stringLabels)
            faces.append(("tuner, \(tuner.line)", AnyView(TunerWidgetFace(tuner: tuner, look: look))))
        }
        let chromatic = WidgetSnapshot.TunerSetting(line: "Chromatic · A440", strings: [])
        return faces + [("tuner, chromatic", AnyView(TunerWidgetFace(tuner: chromatic, look: look)))]
    }
}
