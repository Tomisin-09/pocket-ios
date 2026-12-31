import XCTest
@testable import Pocket

/// The settings Triads and Stay in position gained (ADR 0434 D1, D3): what a new list starts with, what one kept before
/// them reads as, and a value this build can't read.
final class QuizTriadSettingsTests: XCTestCase {

    func testANewListAsksBothWaysOnEveryStringAndStaysAnywhere() {
        let new = QuizSettings()
        XCTAssertEqual(new.triadsAsk, .both)
        XCTAssertEqual(new.triadStrings, .all)
        XCTAssertEqual(new.stayChords, .common)
        XCTAssertEqual(new.stayKeys, .common)
        XCTAssertEqual(new.stayStrings, .gbe)
        XCTAssertNil(new.stayFrom, "anywhere")
        XCTAssertEqual(QuizChoices.settings(from: ""), new, "nothing kept yet")
    }

    /// A list or a round saved before Triads could ask for the shape goes on asking for the name, on every set of strings.
    func testOneKeptBeforeGoesOnNamingTheInversion() throws {
        let read = QuizChoices.settings(from: #"{"triadKinds":"majorOnly","hide":2}"#)
        XCTAssertEqual(read.triadsAsk, .name)
        XCTAssertEqual(read.triadStrings, .all)
        XCTAssertEqual(read.triadKinds, .majorOnly)
        XCTAssertEqual(read.hide, .two)
        XCTAssertNil(read.stayFrom)
        XCTAssertEqual(QuizCopy.value(of: .triads, in: read), "Name it, major only")

        let saved = #"{"version":1,"quizzes":["triads"],"settings":{"triadKinds":"majorAndMinor"},"length":10}"#
        let round = try JSONDecoder().decode(QuizExerciseContent.self, from: Data(saved.utf8))
        XCTAssertEqual(round.settings.triadsAsk, .name)
        var generator = SeededGenerator(seed: 51)
        let items = QuizRound.make(quizzes: [.triads], settings: round.settings, length: 20, missed: [],
                                   using: &generator)
        for case .triads(let asked) in items.map(\.question) { XCTAssertEqual(asked.asksFor, .name) }
    }

    func testEveryNewSettingIsKeptAndReadBack() throws {
        for ask in TriadsAsk.allCases {
            for from in [nil, 0, 3, 8] as [Int?] {
                var settings = QuizSettings()
                settings.triadKinds = .minorOnly
                settings.triadsAsk = ask
                settings.triadStrings = try XCTUnwrap(TriadStringSets([.dgb, .adg]))
                settings.stayChords = .allSix
                settings.stayKeys = .all
                settings.stayStrings = .dgb
                settings.stayFrom = from
                XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)
            }
        }
    }

    /// Each kind by the word it's kept as, in a player's list and in the rounds they've saved. One this build doesn't know
    /// asks both.
    func testTheKindsAreReadByTheWordsTheyreKeptAs() {
        let words: [String: TriadKinds] = ["majorAndMinor": .majorAndMinor, "majorOnly": .majorOnly,
                                           "minorOnly": .minorOnly, "augmentedOnly": .majorAndMinor]
        for (word, kinds) in words {
            XCTAssertEqual(QuizChoices.settings(from: #"{"triadKinds":"\#(word)"}"#).triadKinds, kinds, word)
        }
        XCTAssertEqual(Set(words.values), Set(TriadKinds.allCases))
    }

    func testAValueThisBuildCantReadCostsThatSettingAlone() {
        let read = QuizChoices.settings(from: #"{"triadsAsk":"sing","triadStrings":["low"],"stayChords":"jazz","#
            + #""stayKeys":7,"stayStrings":"low","stayFrom":"high","triadKinds":"majorOnly"}"#)
        XCTAssertEqual(read.triadsAsk, .name, "as one kept before it could ask both ways")
        XCTAssertEqual(read.triadStrings, .all)
        XCTAssertEqual(read.stayChords, QuizSettings().stayChords)
        XCTAssertEqual(read.stayKeys, QuizSettings().stayKeys)
        XCTAssertEqual(read.stayStrings, QuizSettings().stayStrings)
        XCTAssertNil(read.stayFrom)
        XCTAssertEqual(read.triadKinds, .majorOnly)
    }

    /// A spot a later build or a hand could have kept, past where the neck stops: moved down to the last there is.
    func testASpotPastTheNeckIsTheLastOneThereIs() {
        for kept in [-4, 9, 40] {
            let read = QuizChoices.settings(from: #"{"stayFrom":\#(kept)}"#)
            var generator = SeededGenerator(seed: 52)
            let made = StayInPositionQuestion.make(chords: read.stayChords, keys: read.stayKeys,
                                                   strings: read.stayStrings, from: read.stayFrom, asked: [],
                                                   using: &generator)
            XCTAssertEqual(made.frets, kept < 0 ? 0...4 : 8...12)
            XCTAssertTrue(made.isIn(read.stayChords, keys: read.stayKeys, strings: read.stayStrings,
                                    from: read.stayFrom))
        }
    }
}
