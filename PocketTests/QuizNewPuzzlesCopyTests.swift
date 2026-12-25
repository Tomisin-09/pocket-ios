import XCTest
@testable import Pocket

/// What the options and the new puzzles say (ADR 0379): the options row and presets, Find the note, Which
/// chord? and Numbers in a key, and their rows on the end screen. The expected words are the mockup's
/// (canvas "Red Moon puzzles", approved 2026-12-19) where it gave them.
final class QuizNewPuzzlesCopyTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func value(_ options: NoteOptions, on neck: QuizNeck = .guitar, find: Bool = false) -> String {
        QuizCopy.value(of: options, on: neck, find: find, preference: .sharps)
    }

    // MARK: - Options

    func testTheOptionsRowSaysWhatItAsks() {
        XCTAssertEqual(value(.openPosition), "Naturals, frets 0 to 5")
        XCTAssertEqual(value(.theDots), "All twelve, on the dots, low E and A")
        XCTAssertEqual(value(.rootStrings, on: .bass), "All twelve, whole neck, E and A")
        XCTAssertEqual(value(NoteOptions(notes: .key, key: 3, frets: .whole)), "In E♭ major, whole neck")
        XCTAssertEqual(value(NoteOptions(frets: .open, strings: [0, 2, 4])), "Naturals, frets 0 to 5, low E, D and B")
        XCTAssertEqual(value(NoteOptions(frets: .open, strings: [3])), "Naturals, frets 0 to 5, the G string")
        XCTAssertEqual(value(NoteOptions(frets: .open, strings: [3, 4, 5])), "Naturals, frets 0 to 5, top three")
        var own = NoteOptions(notes: .sharpsAndFlats, frets: .own)
        own.setOwn(low: 2, high: 9)
        XCTAssertEqual(value(own), "Sharps and flats, frets 2 to 9")
        var every = NoteOptions.theDots
        every.asksFor = .everyPlace
        XCTAssertEqual(value(every, find: true), "Every place, all twelve, on the dots, low E and A")
        XCTAssertEqual(value(.openPosition, find: true), "One string, naturals, frets 0 to 5")
        every.asksFor = .both
        XCTAssertEqual(value(every, find: true), "Both ways, all twelve, on the dots, low E and A")
    }

    func testTheNotesPageListsTheNotesAsThePlayerSpellsThem() {
        let options = NoteOptions.openPosition
        XCTAssertEqual(QuizCopy.notesRow(.naturals, in: options, preference: .flats).value, "C D E F G A B")
        XCTAssertEqual(QuizCopy.notesRow(.sharpsAndFlats, in: options, preference: .sharps).value, "C♯ D♯ F♯ G♯ A♯")
        XCTAssertEqual(QuizCopy.notesRow(.sharpsAndFlats, in: options, preference: .flats).value, "D♭ E♭ G♭ A♭ B♭")
        XCTAssertEqual(QuizCopy.notesRow(.key, in: options, preference: .flats).value, "", "no key chosen yet")
        XCTAssertEqual(QuizCopy.notesRow(.key, in: NoteOptions(notes: .key, key: 6), preference: .flats).value,
                       "G♭ major")
    }

    func testThePresetsAreTheMockupsFour() {
        XCTAssertEqual(NoteOptions.presets.map { QuizCopy.preset($0, on: .guitar).name },
                       ["Open position", "The dots", "Root strings", "Everything"])
        XCTAssertEqual(NoteOptions.presets.map { QuizCopy.preset($0, on: .guitar).detail },
                       ["Naturals, frets 0 to 5", "All twelve, low E and A", "Low E and A, whole neck",
                        "All twelve, whole neck"])
        XCTAssertEqual(QuizCopy.preset(.rootStrings, on: .bass).detail, "E and A, whole neck")
    }

    func testTheSmallNeckCountsThePlacesOrSaysWhatARoundDoesInstead() {
        let open = NoteOptions.openPosition.places(on: .guitar).count
        XCTAssertEqual(QuizCopy.placesCaption(open), "24 places on the neck", "the mockup's")
        XCTAssertEqual(QuizCopy.placesCaption(1), "1 place on the neck")
        XCTAssertTrue(QuizCopy.placesCaption(0).hasPrefix("None of these notes"))
        XCTAssertEqual(QuizCopy.keyLine(3, preference: .sharps), "E♭ major: E♭ F G A♭ B♭ C D")
        XCTAssertEqual(QuizCopy.keyLine(6, preference: .sharps), "F♯ major: F♯ G♯ A♯ B C♯ D♯ E♯")
        XCTAssertEqual(QuizCopy.keyLine(6, preference: .flats), "G♭ major: G♭ A♭ B♭ C♭ D♭ E♭ F")
    }

    // MARK: - Find the note

    func testFindTheNoteSaysWhatToFindAndWhereItIs() {
        let gOnD = FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .everything)
        XCTAssertEqual(QuizCopy.findTitle(gOnD, preference: .sharps), "Find G")
        XCTAssertEqual(QuizCopy.findSub(gOnD), "On the D string")
        XCTAssertEqual(QuizCopy.findHint(gOnD), "Tap a fret on the D string")
        XCTAssertEqual(QuizCopy.findHeadline(gOnD, right: true, preference: .sharps), "G")
        XCTAssertEqual(QuizCopy.findHeadline(gOnD, right: false, preference: .sharps), "Here's G")
        XCTAssertEqual(QuizCopy.others(6, gOnD, onEveryFret: true, preference: .sharps), "Every other G is circled.")
        XCTAssertEqual(QuizCopy.others(2, gOnD, onEveryFret: false, preference: .sharps),
                       "The other 2 on these frets are circled.")
        XCTAssertEqual(QuizCopy.others(1, gOnD, onEveryFret: false, preference: .sharps),
                       "The other one on these frets is circled.")
        XCTAssertNil(QuizCopy.others(0, gOnD, onEveryFret: false, preference: .sharps), "nothing is circled")
        let onFrets = { (options: NoteOptions) in
            QuizCopy.findSub(FindTheNoteQuestion(pitchClass: 7, spot: self.spot(3, 5), options: options))
        }
        XCTAssertEqual(onFrets(.openPosition), "On the D string, frets 0 to 5")
        XCTAssertEqual(onFrets(.theDots), "On the D string's dots")
        var dots = NoteOptions.theDots
        dots.asksFor = .everyPlace
        let every = FindTheNoteQuestion(pitchClass: 4, spot: nil, options: dots)
        XCTAssertEqual(every.places, [spot(5, 12), spot(4, 7)])
        XCTAssertEqual(QuizCopy.findTitle(every, preference: .flats), "Find every E")
        XCTAssertEqual(QuizCopy.findSub(every), "On the dots, low E and A")
        XCTAssertEqual(QuizCopy.found(1, of: 2), "Found 1 of 2")
        XCTAssertEqual(QuizCopy.findHeadline(every, right: true, preference: .flats), "All 2 found")
        XCTAssertEqual(QuizCopy.findHeadline(every, right: false, preference: .flats), "Here are all 2")
        let flat = FindTheNoteQuestion(pitchClass: 10, spot: nil, options: .everything)
        XCTAssertEqual(QuizCopy.findTitle(flat, preference: .flats), "Find every B♭")
        XCTAssertEqual(QuizCopy.placesLine([spot(5, 3), spot(3, 5), spot(2, 12)], on: .guitar), "Low E 3, D 5, G 12.")
        XCTAssertEqual(QuizCopy.octaveLine(on: .bass), "Skip a string for the octave: two frets on from the E or A.")
    }

    /// Only sharps and flats on the D string's dots leaves nothing to ask, so a round asks along the whole string
    /// (0379 D1). No answer is ever on a dot then, and the words don't say it is.
    func testWhereTheSettingsLeaveNothingTheWordsSayWhatTheRoundAsks() {
        var none = NoteOptions(notes: .sharpsAndFlats, frets: .dots, strings: [2])
        XCTAssertEqual(none.places(on: .guitar), [])
        XCTAssertEqual(none.asAsked(on: .guitar).frets, .whole)
        XCTAssertEqual(NoteOptions.theDots.asAsked(on: .guitar), .theDots, "as they are, where there's a note")
        let one = FindTheNoteQuestion(pitchClass: 6, spot: spot(3, 4), options: none)
        XCTAssertEqual(QuizCopy.findSub(one), "On the D string")
        XCTAssertEqual(QuizCopy.missed(.findTheNote(one), preference: .sharps).detail, "Fretboard · on the D string")
        none.asksFor = .everyPlace
        let every = FindTheNoteQuestion(pitchClass: 6, spot: nil, options: none)
        XCTAssertEqual(QuizCopy.findSub(every), "Whole neck, the D string")
        XCTAssertEqual(QuizCopy.missed(.findTheNote(every), preference: .sharps).detail,
                       "Fretboard · every place, whole neck")
    }

    // MARK: - Which chord?

    func testWhichChordNamesTheKindAndTheChordsNotes() {
        let aMinor = WhichChordQuestion(root: 9, quality: .minor,
                                        frets: ProgressionResolver.shape(root: 9, quality: .minor).frets,
                                        kinds: .allFive, plays: .both)
        XCTAssertEqual(QuizCopy.playCaption(.both), "Hear it · picked, then strummed")
        XCTAssertEqual(QuizCopy.kindChip(.minor).name, "Minor")
        XCTAssertEqual(QuizCopy.kindChip(.minor).tones, "R ♭3 5")
        XCTAssertEqual(QuizCopy.kindChip(.dom7).name, "7")
        XCTAssertEqual(QuizCopy.kindChip(.dom7).tones, "R 3 5 ♭7")
        XCTAssertEqual(QuizCopy.headline(ChordGrip.Quality.minor, right: true), "Minor")
        XCTAssertEqual(QuizCopy.headline(ChordGrip.Quality.minor, right: false), "It's minor")
        XCTAssertEqual(QuizCopy.headline(ChordGrip.Quality.dom7, right: false), "It's a dominant 7th")
        XCTAssertEqual(QuizCopy.headline(ChordGrip.Quality.maj7, right: true), "Major 7th")
        XCTAssertEqual(QuizCopy.chordLine(aMinor, preference: .sharps), "Am: A, C and E.")
        XCTAssertEqual(QuizCopy.tapAKind(aMinor, preference: .sharps), "Tap a kind to hear it on A.")
    }

    // MARK: - Numbers in a key

    func testNumbersInAKeySaysTheNumberAndItsChord() {
        let chord = NumbersQuestion(key: 4, numeral: .four, asksFor: .chord, numbers: .allSix)
        let number = NumbersQuestion(key: 4, numeral: .four, asksFor: .number, numbers: .allSix)
        XCTAssertEqual(QuizCopy.numbersTitle(chord), "Name the chord")
        XCTAssertEqual(QuizCopy.numbersTitle(number), "Name the number")
        XCTAssertEqual(QuizCopy.headline(chord, right: true, preference: .sharps), "A")
        XCTAssertEqual(QuizCopy.headline(chord, right: false, preference: .sharps), "It's A")
        XCTAssertEqual(QuizCopy.headline(number, right: true, preference: .sharps), "IV")
        XCTAssertEqual(QuizCopy.headline(number, right: false, preference: .sharps), "It's the IV")
        XCTAssertEqual(QuizCopy.numbersLine(chord, preference: .sharps), "In E major, the IV is A.")
        XCTAssertEqual(QuizCopy.keyChordsCaption(chord, preference: .sharps), "The chords of E major")
        XCTAssertEqual(QuizCopy.keyChordSpoken(.six, in: chord, preference: .sharps), "vi, C♯m: play it")
    }

    // MARK: - The list and the end screen

    func testEachNewPuzzlesRowAndMissedRowSayWhatItAsked() {
        var settings = QuizSettings()
        settings.whichChordKinds = .sevenths
        settings.whichChordPlays = .strummed
        settings.numbers = .oneFourFive
        settings.numberKeys = .all
        XCTAssertEqual(QuizCopy.value(of: .whichChord, in: settings), "Sevenths, strummed")
        XCTAssertEqual(QuizCopy.value(of: .numbersInAKey, in: settings), "I, IV and V, all twelve keys")

        let find = FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .everything)
        XCTAssertEqual(QuizCopy.missed(.findTheNote(find), preference: .sharps).name, "G")
        XCTAssertEqual(QuizCopy.missed(.findTheNote(find), preference: .sharps).detail, "Fretboard · on the D string")
        var dots = NoteOptions.theDots
        dots.asksFor = .everyPlace
        let every = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: dots)
        XCTAssertEqual(QuizCopy.missed(.findTheNote(every), preference: .sharps).detail,
                       "Fretboard · every place, on the dots")
        let chord = WhichChordQuestion(root: 9, quality: .minor, frets: [0, 1, 2, 2, 0, nil], kinds: .majorAndMinor,
                                       plays: .picked)
        XCTAssertEqual(QuizCopy.missed(.whichChord(chord), preference: .sharps).name, "Am · minor")
        XCTAssertEqual(QuizCopy.missed(.whichChord(chord), preference: .sharps).detail, "Intervals · by ear, picked")
        let numbers = NumbersQuestion(key: 4, numeral: .four, asksFor: .chord, numbers: .allSix)
        XCTAssertEqual(QuizCopy.missed(.numbersInAKey(numbers), preference: .sharps).name, "IV in E major · A")
        XCTAssertEqual(QuizCopy.missed(.numbersInAKey(numbers), preference: .sharps).detail,
                       "Progressions · number to chord")
    }
}
