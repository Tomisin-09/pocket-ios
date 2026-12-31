import XCTest
@testable import Pocket

/// The metronome's chords as the Chords page sets them (ADR 0358 D1, D2, D5, D8): the bars, *Start
/// from*, Key and Transpose, the rhythms, what the tile says, and how they're kept.
final class ChordLoopTests: XCTestCase {

    private func names(_ loop: ChordLoop) -> [String] { loop.bars.map { $0.name ?? "–" } }

    private func template(_ id: String) throws -> ProgressionTemplate {
        try XCTUnwrap(ProgressionTemplate.catalog.first { $0.id == id })
    }

    // MARK: - The first bars

    func testTheFirstBarsAreIVviIVInTheDronesKey() {
        let loop = ChordLoop.standard(key: 9)
        XCTAssertEqual(names(loop), ["A", "E", "F♯m", "D"])
        XCTAssertEqual(loop.key, 9)
        XCTAssertEqual(loop.rhythm, .twoFeel)
        XCTAssertEqual(loop.summary(beatsPerBar: 4), "A–E–F♯m–D · Two-feel")
    }

    // MARK: - Start from

    func testABuiltInFillsTheBarsInTheCurrentKey() throws {
        var loop = ChordLoop.standard(key: 9)
        let blues = try template("twelve-bar-blues")
        let cut = loop.fill(from: blues.steps, tonic: nil)
        XCTAssertFalse(cut)
        XCTAssertEqual(names(loop), ["A7", "A7", "A7", "A7", "D7", "D7", "A7", "A7", "E7", "D7", "A7", "E7"])
        XCTAssertEqual(loop.key, 9)
        XCTAssertEqual(loop.chordsSummary, "A7–D7–A7–E7…", "a chord held across bars is named once")
    }

    func testASavedProgressionOpensInItsOwnKey() {
        var loop = ChordLoop.standard(key: 9)
        let steps = [ProgressionStep(0), ProgressionStep(9, .minor), ProgressionStep(2, .minor), ProgressionStep(7)]
        loop.fill(from: steps, tonic: 2)
        XCTAssertEqual(names(loop), ["D", "Bm", "Em", "A"])
        XCTAssertEqual(loop.key, 2)
    }

    func testAMinorProgressionIsSpelledForItsKey() throws {
        var loop = ChordLoop.standard(key: 0)
        loop.fill(from: try template("descending-minor").steps, tonic: nil)
        XCTAssertEqual(names(loop), ["Cm", "B♭", "A♭", "G"])
    }

    func testAProgressionLongerThanSixtyFourBarsFillsTheFirstSixtyFour() {
        var loop = ChordLoop.standard(key: 9)
        let steps = (0..<9).map { ProgressionStep($0, .major, bars: 8) }   // 72 bars
        XCTAssertTrue(loop.fill(from: steps, tonic: nil))
        XCTAssertEqual(loop.bars.count, 64)
        XCTAssertFalse(loop.fill(from: Array(steps.prefix(8)), tonic: nil), "64 exactly fits")
    }

    // MARK: - Bars

    func testANewBarRepeatsTheLastAndTakingAwayTakesFromTheEnd() {
        var loop = ChordLoop.standard(key: 9)
        loop.setBarCount(6)
        XCTAssertEqual(names(loop), ["A", "E", "F♯m", "D", "D", "D"])
        loop.setBarCount(2)
        XCTAssertEqual(names(loop), ["A", "E"])
        loop.setBarCount(0)
        XCTAssertEqual(loop.bars.count, 1, "at least one bar")
        loop.setBarCount(500)
        XCTAssertEqual(loop.bars.count, 64)
    }

    func testAChordIsKeptAsWritten() {
        var loop = ChordLoop.standard(key: 9)
        loop.setChord(LoopChord(letter: 5, accidental: 1, quality: .min7), atBar: 1)
        XCTAssertEqual(loop.bars[1].chord?.name, "A♯m7")
        XCTAssertEqual(loop.bars[1].chord?.pitchClass, 10)
    }

    // MARK: - Clear and empty bars

    func testClearEmptiesEveryBarAndKeepsHowManyThereAre() {
        var loop = ChordLoop.standard(key: 9)
        loop.setBarCount(6)
        loop.clear()
        XCTAssertEqual(names(loop), ["–", "–", "–", "–", "–", "–"])
        XCTAssertFalse(loop.hasChords)
        XCTAssertEqual(loop.summary(beatsPerBar: 4), "No chords · Two-feel")
        loop.setChord(LoopChord(letter: 3), atBar: 2)
        XCTAssertTrue(loop.hasChords)
        XCTAssertEqual(loop.chordsSummary, "F")
    }

    func testAnEmptyBarIsLeftOutOfTheTileAndStaysEmptyThroughAKeyChange() {
        var loop = ChordLoop.standard(key: 9)
        loop.setChord(nil, atBar: 1)
        XCTAssertEqual(loop.chordsSummary, "A–F♯m–D")
        loop.setKey(11)
        XCTAssertEqual(names(loop), ["B", "–", "G♯m", "E"])
        loop.setBarCount(5)
        XCTAssertEqual(names(loop), ["B", "–", "G♯m", "E", "E"])
        loop.setChord(nil, atBar: 4)
        loop.setBarCount(6)
        XCTAssertEqual(names(loop), ["B", "–", "G♯m", "E", "–", "–"], "a new bar repeats the last, empty too")
    }

    func testEmptyBarsAreKeptAndReadBack() throws {
        var loop = ChordLoop.standard(key: 9)
        loop.setChord(nil, atBar: 0)
        let data = try JSONEncoder().encode(loop)
        XCTAssertEqual(try JSONDecoder().decode(ChordLoop.self, from: data), loop)
        let cleared = #"{"bars":[null,null],"key":0}"#
        XCTAssertEqual(names(try JSONDecoder().decode(ChordLoop.self, from: Data(cleared.utf8))), ["–", "–"])
    }

    // MARK: - Key

    /// The chords go where the key goes (Tomisin, 2026-12-11): a key set and then moved again never leaves
    /// them a semitone under it, as Key-alone then Transpose did.
    func testTheKeyMovesTheChordsAndNamesThemForIt() {
        var loop = ChordLoop.standard(key: 9)
        loop.setKey(10)
        XCTAssertEqual(names(loop), ["B♭", "F", "Gm", "E♭"])
        XCTAssertEqual(loop.key, 10)
        loop.setKey(8)
        XCTAssertEqual(names(loop), ["A♭", "E♭", "Fm", "D♭"])
        loop.setKey(21)
        XCTAssertEqual(loop.key, 9)
        XCTAssertEqual(names(loop), ["A", "E", "F♯m", "D"])
        loop.setKey(9)
        XCTAssertEqual(names(loop), ["A", "E", "F♯m", "D"], "the key it's in moves nothing")
    }

    func testTheKeyKeepsEachType() throws {
        var loop = ChordLoop.standard(key: 7)
        loop.fill(from: try template("two-five-one").steps, tonic: nil)
        XCTAssertEqual(names(loop), ["Am7", "D7", "Gmaj7", "Gmaj7"])
        loop.setKey(8)
        XCTAssertEqual(names(loop), ["B♭m7", "E♭7", "A♭maj7", "A♭maj7"],
                       "ii–V–I in A♭, not a semitone under it")
        loop.setKey(0)
        XCTAssertEqual(names(loop), ["Dm7", "G7", "Cmaj7", "Cmaj7"])
    }

    // MARK: - Kept as an app setting

    func testTheLoopIsKeptAndReadBack() throws {
        var loop = ChordLoop.standard(key: 3)
        loop.rhythm = .mix
        loop.setChord(LoopChord(letter: 6, accidental: -1, quality: .dom7alt), atBar: 2)
        let data = try JSONEncoder().encode(loop)
        XCTAssertEqual(try JSONDecoder().decode(ChordLoop.self, from: data), loop)
    }

    func testAnUnknownTypeReadsAsMajorWithoutLosingTheLoop() throws {
        let json = #"{"bars":[{"letter":0,"accidental":0,"quality":"hyperlydian"},"#
            + #"{"letter":4,"quality":"dom7"}],"key":0}"#
        let loop = try JSONDecoder().decode(ChordLoop.self, from: Data(json.utf8))
        XCTAssertEqual(names(loop), ["C", "G7"])
        XCTAssertEqual(loop.rhythm, .twoFeel)
    }

    func testSettingsStartInTheDronesKeyAndComeBackAsLeft() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "ChordLoopTests"))
        defaults.removePersistentDomain(forName: "ChordLoopTests")
        defer { defaults.removePersistentDomain(forName: "ChordLoopTests") }

        let fresh = ChordsSettings.load(from: defaults, droneKey: 2)
        XCTAssertFalse(fresh.isOn)
        XCTAssertEqual(fresh.level, ChordsSettings.defaultLevel)
        XCTAssertEqual(names(fresh.loop), ["D", "A", "Bm", "G"])

        var changed = fresh
        changed.isOn = true
        changed.level = 0.4
        changed.loop.setKey(4)
        changed.save(to: defaults)
        XCTAssertEqual(ChordsSettings.load(from: defaults, droneKey: 2), changed)

        defaults.set(Data("not json".utf8), forKey: AppSettings.Key.chordsLoop)
        let unreadable = ChordsSettings.load(from: defaults, droneKey: 2)
        XCTAssertEqual(unreadable.loop, fresh.loop, "an unreadable loop falls back")
        XCTAssertTrue(unreadable.isOn, "without taking the other settings with it")
    }

    // MARK: - Rhythms

    func testEachFigureStrikesWhereTheTableSays() {
        XCTAssertEqual(ChordFigure.onOne.strikes(), [0])
        XCTAssertEqual(ChordFigure.twoFeel.strikes(), [0, 4])
        XCTAssertEqual(ChordFigure.charleston.strikes(), [0, 3])
        XCTAssertEqual(ChordFigure.push.strikes(), [4])
        XCTAssertTrue(ChordFigure.push.anticipates)
        XCTAssertEqual(ChordFigure.anticipation, 7)
    }

    func testAFigureWithNoBarInTheMeterPlaysOnOne() {
        var random = SeededRandom(seed: 1)
        for rhythm in ChordRhythm.allCases {
            XCTAssertEqual(rhythm.figure(beatsPerBar: 3, random: &random), .onOne, "\(rhythm)")
        }
        XCTAssertEqual(ChordRhythm.charleston.figure(beatsPerBar: 4, random: &random), .charleston)
        XCTAssertEqual(ChordRhythm.charleston.figure(beatsPerBar: 6, random: &random), .onOne)
    }

    /// 6/8 and 12/8 divide in two as 4/4 does (ADR 0431 D2): halfway is the fourth eighth, or the seventh.
    func testTwoFeelComesHalfwayThroughSixEightAndTwelveEight() {
        var random = SeededRandom(seed: 1)
        XCTAssertEqual(ChordRhythm.twoFeel.figure(beatsPerBar: 6, random: &random), .twoFeel)
        XCTAssertEqual(ChordFigure.twoFeel.strikes(beatsPerBar: 6), [0, 6], "in halves of its beats, the eighths")
        XCTAssertEqual(ChordFigure.twoFeel.strikes(beatsPerBar: 12), [0, 12])
    }

    func testMixFavoursTheSteadierTwo() {
        var random = SeededRandom(seed: 7)
        var counts: [ChordFigure: Int] = [:]
        let draws = 20_000
        for _ in 0..<draws { counts[ChordRhythm.mix.figure(beatsPerBar: 4, random: &random), default: 0] += 1 }
        for (figure, weight) in ChordFigure.mixWeights {
            XCTAssertEqual(Double(counts[figure] ?? 0) / Double(draws), weight, accuracy: 0.015, "\(figure)")
        }
        XCTAssertEqual(ChordFigure.mixed(0), .onOne)
        XCTAssertEqual(ChordFigure.mixed(0.35), .twoFeel)
        XCTAssertEqual(ChordFigure.mixed(0.75), .charleston)
        XCTAssertEqual(ChordFigure.mixed(0.999), .push)
    }

    func testTheSameSeedDrawsTheSameBars() {
        var first = SeededRandom(seed: 42)
        var second = SeededRandom(seed: 42)
        let one = (0..<16).map { _ in ChordRhythm.mix.figure(beatsPerBar: 4, random: &first) }
        let two = (0..<16).map { _ in ChordRhythm.mix.figure(beatsPerBar: 4, random: &second) }
        XCTAssertEqual(one, two)
        XCTAssertGreaterThan(Set(one.map { "\($0)" }).count, 1, "Mix changes figure")
    }

    // MARK: - Bars kept elsewhere (ADR 0364 D5)

    /// The player's own bars: ii–V–I in G, its last bar emptied.
    private func ownBars() throws -> ChordLoop {
        var loop = ChordLoop.standard(key: 7)
        loop.fill(from: try template("two-five-one").steps, tonic: nil)
        loop.setChord(nil, atBar: 3)
        return loop
    }

    func testTheSameBarsAreTheSameChordsInAnyKeyAndAnySpelling() throws {
        let mine = try ownBars()
        XCTAssertTrue(mine.holdsTheSameBars(as: mine))

        var moved = mine
        moved.setKey(8)
        XCTAssertTrue(mine.holdsTheSameBars(as: moved), "Key moves them back in one tap")
        XCTAssertTrue(moved.holdsTheSameBars(as: mine))

        var rekeyed = mine
        rekeyed.key = 2
        XCTAssertTrue(mine.holdsTheSameBars(as: rekeyed), "the same chords under another key field")

        var sharp = ChordLoop.standard(key: 0)
        sharp.setChord(LoopChord(letter: 3, accidental: 1, quality: .minor), atBar: 2)
        var flat = sharp
        flat.setChord(LoopChord(letter: 4, accidental: -1, quality: .minor), atBar: 2)
        XCTAssertTrue(sharp.holdsTheSameBars(as: flat), "F♯m and G♭m are one chord")
    }

    func testOtherBarsAreOtherWork() throws {
        let mine = try ownBars()
        var retyped = mine
        retyped.setChord(LoopChord(letter: 1, quality: .dom9), atBar: 1)
        XCTAssertFalse(mine.holdsTheSameBars(as: retyped), "D9 isn't D7")

        var filled = mine
        filled.setChord(LoopChord(letter: 4, quality: .maj7), atBar: 3)
        XCTAssertFalse(mine.holdsTheSameBars(as: filled), "an empty bar isn't a chord")

        var longer = mine
        longer.setBarCount(5)
        XCTAssertFalse(mine.holdsTheSameBars(as: longer))

        var slid = mine
        slid.setKey(9)
        slid.key = 7
        XCTAssertFalse(mine.holdsTheSameBars(as: slid), "the chords moved away from their key")
    }

    func testOwnBarsAreLostOnlyWhenNothingElseHoldsThem() throws {
        let mine = try ownBars()
        let other = ChordLoop.standard(key: 2)
        XCTAssertTrue(mine.wouldBeLost(loading: other, keptIn: []))
        XCTAssertTrue(mine.wouldBeLost(loading: other, keptIn: [other]), "another preset's bars don't keep these")

        XCTAssertFalse(mine.wouldBeLost(loading: nil, keptIn: []), "a preset with no band leaves the bars alone")
        XCTAssertFalse(mine.wouldBeLost(loading: mine, keptIn: []), "the preset holds them already")
        var moved = mine
        moved.setKey(3)
        XCTAssertFalse(moved.wouldBeLost(loading: other, keptIn: [other, mine]),
                       "another preset holds them, in another key")
    }

    func testNoBarsAndTheStartingOnesAreNeverAskedAbout() {
        let other = ChordLoop.standard(key: 2)
        var empty = ChordLoop.standard(key: 7)
        empty.clear()
        XCTAssertFalse(empty.wouldBeLost(loading: other, keptIn: []))

        var starting = ChordLoop.standard(key: 9)
        starting.setKey(4)
        XCTAssertFalse(starting.wouldBeLost(loading: other, keptIn: []), "the starting I–V–vi–IV, in any key")
    }
}
