import XCTest
@testable import Pocket

/// What the puzzles say (ADR 0378 D3, D4, D5, ADR 0379): each row's value line, a round's titles and how an
/// answer reads, and the end screen's rows. The expected words are the mockup's where it gave them. The
/// route's are in `QuizRouteTests`, the new puzzles' in `QuizNewPuzzlesCopyTests`.
final class QuizCopyTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func nameTheNote(_ string: Int, _ fret: Int, _ options: NoteOptions = .everything,
                             on instrument: Instrument = .guitar) -> NameTheNoteQuestion {
        NameTheNoteQuestion(spot: spot(string, fret), options: options, instrument: instrument)
    }

    // MARK: - The list

    func testEachRowSaysItsSettingStartingWhereTheListStarts() {
        let settings = QuizSettings()
        XCTAssertEqual(Quiz.allCases.map { QuizCopy.value(of: $0, in: settings) }, [
            "Naturals, frets 0 to 5", "One string, naturals, frets 0 to 5", "Every interval to the octave",
            "Both ways, major and minor", "Common progressions, \(QuizCopy.letters(.gbe)), anywhere",
            "3rds, 5ths, octave, both ways",
            "Major, minor and sevenths", "Major, minor and sevenths", "Major and minor",
            "Major, minor, Dorian and Mixolydian", "Four modes, most common shape",
            "Four scales, most common shape", "All six chords, most common shape", "Add the vi, common keys",
            "Common progressions, hide 3", "Common progressions"
        ])
    }

    /// ADR 0404 D5: the kinds read as a quick pick's words, up to three by name, or how many.
    func testTheKindsOfChordReadAsAPickTheirNamesOrHowMany() throws {
        XCTAssertEqual(QuizCopy.label(ChordKinds.sevenths), "Sevenths")
        XCTAssertEqual(QuizCopy.label(ChordKinds.suspended), "Suspended")
        XCTAssertEqual(QuizCopy.label(ChordKinds.all), "All seven kinds")
        XCTAssertEqual(QuizCopy.label(try XCTUnwrap(ChordKinds([.sus4]))), "Sus4")
        XCTAssertEqual(QuizCopy.label(try XCTUnwrap(ChordKinds([.dom7]))), "Dominant 7th", "never a 7 on its own")
        XCTAssertEqual(QuizCopy.label(try XCTUnwrap(ChordKinds([.sus4, .major, .sus2]))), "Major, sus2 and sus4")
        XCTAssertEqual(QuizCopy.label(try XCTUnwrap(ChordKinds([.min7, .minor]))), "Minor and minor 7th")
        XCTAssertEqual(QuizCopy.label(try XCTUnwrap(ChordKinds([.major, .minor, .sus2, .sus4]))), "4 kinds")
        XCTAssertEqual(QuizCopy.kindPicks.map(\.text), ["Major, minor", "Sevenths", "Suspended", "All"])
    }

    func testAnIntervalSetReadsAsItsQuickPickItsNamesOrHowMany() throws {
        let picks = QuizCopy.twoNotesPicks
        XCTAssertEqual(QuizCopy.intervals(.thirdsFourthsAndFifths, picks: picks), "3rds, 4ths and 5ths")
        XCTAssertEqual(QuizCopy.intervals(try XCTUnwrap(IntervalSet([6])), picks: picks), "Tritone")
        XCTAssertEqual(QuizCopy.intervals(try XCTUnwrap(IntervalSet([12, 3])), picks: picks), "Minor 3rd and octave")
        XCTAssertEqual(QuizCopy.intervals(try XCTUnwrap(IntervalSet([1, 2, 6])), picks: picks),
                       "Minor 2nd, major 2nd and tritone")
        XCTAssertEqual(QuizCopy.intervals(try XCTUnwrap(IntervalSet([1, 2, 3, 4])), picks: picks), "4 intervals")
        XCTAssertEqual(QuizCopy.intervals(.thirdsFifthsAndOctave, picks: QuizCopy.gapPicks), "3rds, 5ths, octave")
        XCTAssertEqual(QuizCopy.intervals(.all, picks: QuizCopy.gapPicks), "Every interval")
        // The same note has a chip of its own (ADR 0404 D4).
        XCTAssertEqual(QuizCopy.intervals(.all, sameNote: true, picks: picks), "Every interval to the octave")
        XCTAssertEqual(QuizCopy.intervals(.all, sameNote: false, picks: picks), "12 intervals")
        XCTAssertEqual(QuizCopy.intervals(.thirdsFourthsAndFifths, sameNote: true, picks: picks),
                       "4 intervals and the same note")
        XCTAssertEqual(QuizCopy.intervals(try XCTUnwrap(IntervalSet([7, 12])), sameNote: true, picks: picks),
                       "Same note, 5th and octave")
        var settings = QuizSettings()
        settings.gapPlays = .together
        settings.hide = .listenOnly
        XCTAssertEqual(QuizCopy.value(of: .hearTheGap, in: settings), "3rds, 5ths, octave, together")
        XCTAssertEqual(QuizCopy.value(of: .fillTheGaps, in: settings), "Common progressions, nothing hidden")
    }

    func testStartSaysHowManyQuestionsAndWhetherTheyAreMixed() {
        XCTAssertEqual(QuizCopy.start(quizzes: 0, length: 15), "Tick a puzzle to start")
        XCTAssertEqual(QuizCopy.start(quizzes: 1, length: 15), "Start · 15 questions")
        XCTAssertEqual(QuizCopy.start(quizzes: 3, length: 20), "Start · 20 questions, mixed")
        XCTAssertEqual(QuizCopy.start(quizzes: 1, length: 15, isTimed: true), "Start · 15 questions, timed")
        XCTAssertEqual(QuizCopy.start(quizzes: 2, length: 10, isTimed: true), "Start · 10 questions, mixed and timed")
        XCTAssertEqual(QuizCopy.counter(2, of: 15), "3 / 15")
    }

    func testTheMissedCanBeTriedAgainByHowManyThereAre() {
        XCTAssertEqual(QuizCopy.tryMissed(1), "Try this one")
        XCTAssertEqual(QuizCopy.tryMissed(2), "Try these 2")
        XCTAssertEqual(QuizCopy.tryMissed(15), "Try these 15")
    }

    /// A saved exercise's round, said where a drill's tempo would be (ADR 0380 D5), and over its puzzles.
    func testASavedRoundSaysItsLengthAndWhetherItMixes() throws {
        func saved(_ quizzes: Set<Quiz>, _ length: Int, isTimed: Bool = false) throws -> QuizExerciseContent {
            try XCTUnwrap(QuizExerciseContent(quizzes: quizzes, settings: QuizSettings(), length: length,
                                              isTimed: isTimed))
        }
        XCTAssertEqual(QuizCopy.round(try saved([.nameTheNote], 10)), "10 questions")
        XCTAssertEqual(QuizCopy.round(try saved([.nameTheNote, .triads], 15)), "15 questions, mixed")
        XCTAssertEqual(QuizCopy.round(try saved([.nameTheNote], 10, isTimed: true)), "10 questions, timed")
        XCTAssertEqual(QuizCopy.eachRound(try saved([.nameTheNote, .triads], 15)), "Each round · 15 questions, mixed")
        XCTAssertEqual(QuizCopy.eachRound(try saved([.nameTheNote], 20)), "Each round · 20 questions")
        XCTAssertEqual(QuizCopy.eachRound(try saved([.nameTheNote, .triads], 20, isTimed: true)),
                       "Each round · 20 questions, mixed and timed")
    }

    // MARK: - Names

    func testIntervalsAndStringsAreNamedAsASentenceSaysThem() {
        XCTAssertEqual((0...12).map(QuizCopy.interval), [
            "same note", "minor 2nd", "major 2nd", "minor 3rd", "major 3rd", "4th", "tritone", "5th",
            "minor 6th", "major 6th", "minor 7th", "major 7th", "octave"
        ])
        XCTAssertEqual((0...12).map(QuizCopy.degree), ["R", "♭2", "2", "♭3", "3", "4", "♭5", "5", "♭6", "6",
                                                        "♭7", "7", "8"])
        XCTAssertEqual(QuizCopy.degree(-2), "♭7", "a note below the root by its place in the octave")
        XCTAssertEqual(QuizNeck.guitar.strings.map { QuizCopy.string($0, on: .guitar) },
                       ["high E", "B", "G", "D", "A", "low E"])
        XCTAssertEqual(QuizNeck.bass.strings.map { QuizCopy.string($0, on: .bass) }, ["G", "D", "A", "E"])
        XCTAssertEqual(QuizNeck.guitar.strings.map { QuizCopy.letter($0, on: .guitar) },
                       ["e", "B", "G", "D", "A", "E"])
        XCTAssertEqual(QuizCopy.openStrings(on: .bass), "E A D G")
    }

    func testANoteIsNamedBothWaysUnlessAKeySpellsIt() {
        XCTAssertEqual(QuizCopy.note(1, in: .everything, preference: .sharps), "C♯ / D♭")
        XCTAssertEqual(QuizCopy.note(0, in: .everything, preference: .sharps), "C")
        XCTAssertEqual(QuizCopy.note(6, in: NoteRange.gMajor.options, preference: .flats), "F♯", "G major's own")
        XCTAssertEqual(QuizCopy.noteChip(10, in: .everything, preference: .sharps).flat, "B♭")
        XCTAssertEqual(QuizCopy.noteChip(10, in: NoteOptions(notes: .sharpsAndFlats), preference: .sharps).flat, "B♭")
        XCTAssertNil(QuizCopy.noteChip(9, in: .openPosition, preference: .sharps).flat)
        let fSharp = NoteOptions(notes: .key, key: 6)
        XCTAssertEqual(QuizCopy.noteChip(5, in: fSharp, preference: .sharps).name, "E♯", "F♯ major's 7th is E♯")
        XCTAssertNil(QuizCopy.noteChip(5, in: fSharp, preference: .sharps).flat, "a key names each note once")
        XCTAssertEqual(QuizCopy.shortNote(10, in: .everything, preference: .flats), "B♭", "the player's own")
        XCTAssertEqual(QuizCopy.shortNote(10, in: .everything, preference: .sharps), "A♯")
    }

    // MARK: - Name the note

    func testNameTheNoteSaysWhereTheNoteIsAndNamesItAsAsked() {
        let third = nameTheNote(4, 3)
        XCTAssertEqual(QuizCopy.whereLine(third), "Fret 3 on the A string.")
        XCTAssertEqual(QuizCopy.whereLine(nameTheNote(5, 0)), "The open low E string.")
        XCTAssertEqual(QuizCopy.headline(third, right: true, preference: .sharps), "C")
        XCTAssertEqual(QuizCopy.headline(nameTheNote(4, 1), right: false, preference: .sharps), "It's A♯ / B♭")
        let inEFlat = nameTheNote(4, 1, NoteOptions(notes: .key, key: 3))
        XCTAssertEqual(QuizCopy.headline(inEFlat, right: true, preference: .sharps), "B♭", "E♭ major's 5th")
        XCTAssertEqual(QuizCopy.slowAnswer, "It took a while, so it comes back in a later round.")
    }

    // MARK: - Two notes

    func testTwoNotesTitlesNameTheIntervalAndTheString() {
        func question(_ ask: TwoNotesQuestion.Ask, _ interval: Int, from: Int? = nil, on string: Int = 4)
            -> TwoNotesQuestion {
            TwoNotesQuestion(ask: ask, root: spot(5, 3), interval: interval, from: from,
                             target: spot(string, 3), choices: [])
        }
        XCTAssertEqual(QuizCopy.title(question(.whichInterval, 7)), "Which interval?")
        XCTAssertEqual(QuizCopy.title(question(.put, 7)), "Put its 5th on the A string")
        XCTAssertEqual(QuizCopy.title(question(.put, 0, on: 0)), "Put the same note on the high E string")
        XCTAssertEqual(QuizCopy.title(question(.move, 7, from: 5)), "Move its 4th to the 5th")
        XCTAssertEqual(QuizCopy.hint(question(.put, 7)), "Tap a fret on the A string")
        XCTAssertEqual(QuizCopy.headline(question(.whichInterval, 4), right: true), "Major 3rd")
        XCTAssertEqual(QuizCopy.headline(question(.whichInterval, 12), right: false), "It's an octave")
        XCTAssertEqual(QuizCopy.headline(question(.whichInterval, 7), right: false), "It's a 5th")
        XCTAssertEqual(QuizCopy.headline(question(.put, 3), right: false), "Here's its minor 3rd")
        XCTAssertEqual(QuizCopy.headline(question(.put, 0), right: false), "Here's the same note")
        XCTAssertEqual(QuizCopy.headline(question(.put, 0), right: true), "Same note")
    }

    // MARK: - Triads and chord tones

    func testChordsAreSpelledForTheirKeys() {
        XCTAssertEqual(QuizCopy.chordName(root: 1, minor: false, preference: .sharps), "D♭")
        XCTAssertEqual(QuizCopy.chordName(root: 6, minor: true, preference: .sharps), "F♯m")
        XCTAssertEqual(QuizCopy.chordName(root: 9, quality: .dom7, preference: .sharps), "A7")
        XCTAssertEqual(QuizCopy.chordName(root: 0, quality: .maj7, preference: .sharps), "Cmaj7")
        XCTAssertEqual(QuizCopy.chordName(root: 11, quality: .min7, preference: .sharps), "Bm7")
        XCTAssertEqual(QuizCopy.note(of: .third, root: 2, minor: false, preference: .flats), "F♯")
        XCTAssertEqual(QuizCopy.note(of: .flatThird, root: 4, minor: true, preference: .sharps), "G")
        XCTAssertEqual(QuizCopy.note(of: .flatSeventh, root: 9, minor: false, preference: .sharps), "G")
    }

    func testAnswersNameTheInversionAndTheTone() {
        XCTAssertEqual(QuizCopy.headline(TriadQuestion.Inversion.root, right: true), "Root position")
        XCTAssertEqual(QuizCopy.headline(TriadQuestion.Inversion.root, right: false), "It's in root position")
        XCTAssertEqual(QuizCopy.headline(TriadQuestion.Inversion.first, right: false), "It's the 1st inversion")
        XCTAssertEqual(QuizCopy.chip(TriadQuestion.Inversion.second).top, "2nd")
        XCTAssertEqual(ChordTone.allCases.map(QuizCopy.chip),
                       ["Root", "2nd", "♭3rd", "3rd", "4th", "5th", "♭7th", "7th"])
        XCTAssertEqual(ChordTone.allCases.map(QuizCopy.mark), ["R", "2", "♭3", "3", "4", "5", "♭7", "7"])
        XCTAssertEqual(QuizCopy.headline(ChordTone.root, right: true), "The root")
        XCTAssertEqual(QuizCopy.headline(ChordTone.flatSeventh, right: false), "It's the ♭7th")
    }

    // MARK: - Hear the gap

    func testTheGapsShapeIsSaidAlongTheStringThenAcross() {
        let third = GapQuestion(interval: 4, direction: .descending, first: 60, choices: [])
        XCTAssertEqual(QuizCopy.shapeLine(third, on: .guitar),
                       "Same string: 4\u{00A0}frets up. On the D string: 1\u{00A0}fret back. Going down, read it "
                       + "from the top note.")
        let octave = GapQuestion(interval: 12, direction: .ascending, first: 45, choices: [])
        XCTAssertEqual(QuizCopy.shapeLine(octave, on: .guitar), "On the G string: 2\u{00A0}frets up.")
        let fourth = GapQuestion(interval: 5, direction: .together, first: 45, choices: [])
        XCTAssertEqual(QuizCopy.shapeLine(fourth, on: .guitar),
                       "Same string: 5\u{00A0}frets up. On the D string: the same fret. Together, it's a double-stop.")
        XCTAssertEqual(QuizCopy.fretsApart(1), "1 fret apart.")
        XCTAssertEqual(QuizCopy.gapHeadline(12, right: false), "It's an octave")
        XCTAssertEqual(QuizCopy.playCaption(.together), "Hear it · played together")
    }

    // MARK: - Progressions

    func testAProgressionReadsAsNumeralsAndAsChordsInItsKey() throws {
        let sixFourOneFive = try XCTUnwrap(QuizProgressions.common.first { $0.id == "six-four-one-five" }).steps
        XCTAssertEqual(QuizCopy.headline(sixFourOneFive, right: true), "vi – IV – I – V")
        XCTAssertEqual(QuizCopy.headline(sixFourOneFive, right: false), "It's vi – IV – I – V")
        XCTAssertEqual(QuizCopy.chordsLine(sixFourOneFive, in: ProgressionKey(tonic: 7), preference: .sharps),
                       "In G: Em – C – G – D.")
        let descending = try XCTUnwrap(QuizProgressions.common.first { $0.id == "descending-minor" }).steps
        let aMinor = ProgressionKey(tonic: 9, isMinor: true)
        XCTAssertEqual(QuizCopy.chordsLine(descending, in: aMinor, preference: .sharps),
                       "In A minor: Am – G – F – E.")
        XCTAssertEqual(QuizCopy.inKey(ProgressionKey(tonic: 7), preference: .sharps), "In G major")
        XCTAssertEqual(QuizCopy.description(ofTemplate: "six-four-one-five"), "The same four, starting minor")
        XCTAssertNil(QuizCopy.description(ofTemplate: nil))
    }

    // MARK: - The end screen

    func testTheEndScreenSaysTheCountOnceAndNamesEachMissedQuestion() {
        XCTAssertEqual(QuizCopy.endTitle([.twoNotes], settings: QuizSettings(), on: .guitar, preference: .sharps),
                       "Two notes · Every interval to the octave")
        XCTAssertEqual(QuizCopy.endTitle([.twoNotes, .triads, .hearTheGap], settings: QuizSettings(), on: .guitar,
                                         preference: .sharps), "Mixed, from 3 puzzles")
        // The strings and the key are the player's own, as the list has them.
        func end(_ options: NoteOptions, _ instrument: Instrument, _ preference: NoteSpelling) -> String {
            var settings = QuizSettings()
            settings.nameTheNote = options
            return QuizCopy.endTitle([.nameTheNote], settings: settings, on: instrument, preference: preference)
        }
        XCTAssertEqual(end(.rootStrings, .guitar, .sharps), "Name the note · All twelve, whole neck, low E and A")
        XCTAssertEqual(end(.rootStrings, .bass, .sharps), "Name the note · All twelve, whole neck, E and A")
        let inAKey = NoteOptions(notes: .key, key: 6, frets: .whole)
        XCTAssertEqual(end(inAKey, .guitar, .sharps), "Name the note · In F♯ major, whole neck")
        XCTAssertEqual(end(inAKey, .guitar, .flats), "Name the note · In G♭ major, whole neck")
        XCTAssertEqual(QuizCopy.score(right: 12, answered: 20, asked: 20).number, "12")
        XCTAssertEqual(QuizCopy.score(right: 12, answered: 20, asked: 20).words, "of 20")
        XCTAssertEqual(QuizCopy.score(right: 0, answered: 0, asked: 10).words, "heard, nothing hidden")

        let note = QuizCopy.missed(.nameTheNote(nameTheNote(4, 3, .openPosition)), preference: .sharps)
        XCTAssertEqual(note.name, "C")
        XCTAssertEqual(note.detail, "Fretboard · Fret 3 on the A string")
        let two = TwoNotesQuestion(ask: .whichInterval, root: spot(4, 3), interval: 7, from: nil,
                                   target: spot(3, 5), choices: [])
        XCTAssertEqual(QuizCopy.missed(.twoNotes(two), preference: .sharps).detail, "Fretboard · A 3 to D 5")
        let triad = TriadQuestion(root: 0, isMinor: false, notes: [spot(3, 2), spot(2, 0), spot(1, 1)])
        XCTAssertEqual(QuizCopy.missed(.triads(triad), preference: .sharps).name, "C · 1st inversion")
        XCTAssertEqual(QuizCopy.missed(.triads(triad), preference: .sharps).detail, "Fretboard · D, G and B strings")
        let gap = GapQuestion(interval: 7, direction: .ascending, first: 45, choices: [])
        XCTAssertEqual(QuizCopy.missed(.hearTheGap(gap), preference: .sharps).detail, "Intervals · Going up")

        let aSeven: [Int?] = [0, 2, 0, 2, 0, nil]
        let third = ChordToneQuestion(root: 9, quality: .dom7, frets: aSeven, ringed: 1)
        XCTAssertEqual(QuizCopy.missed(.chordTones(third), preference: .sharps).name, "A7 · the 3rd")
        XCTAssertEqual(QuizCopy.missed(.chordTones(third), preference: .sharps).detail,
                       "Intervals · B string, fret 2 (C♯)")
        let seventh = ChordToneQuestion(root: 9, quality: .dom7, frets: aSeven, ringed: 2)
        XCTAssertEqual(QuizCopy.missed(.chordTonesByEar(seventh), preference: .sharps).detail,
                       "Intervals · by ear, G string, open (G)")
    }
}
