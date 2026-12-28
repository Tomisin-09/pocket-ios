import XCTest
@testable import Pocket

/// **What a guide tells the player is true** (ADR 0418 D6): each fact in the tips and in *Why it works*, held against
/// every question the puzzle can ask, on a guitar and on a bass. A tip that's wrong once teaches the wrong thing.
///
/// Each test quotes the words it holds, so a guide that's reworded sends its writer here. The scales' and the
/// progressions' are in `QuizGuideScaleFactsTests`.
final class QuizGuideFactsTests: XCTestCase {

    private let instruments: [Instrument] = [.guitar, .bass]
    private let flat = NoteSpelling.flats, sharp = NoteSpelling.sharps

    private func low(_ neck: QuizNeck) -> Int { neck.strings.upperBound - 1 }

    // MARK: - The fretboard

    func testTheDotsAreWhatNameTheNoteSaysTheyAre() {
        says(["Frets 3, 5, 7 and 9 on the low E string are G, A, B and C♯.",
              "On the A string they're C, D, E and F♯."], .nameTheNote)
        says(["Frets 3, 5, 7 and 9 on the E string are G, A, B and C♯.", "On the A string they're C, D, E and F♯."],
             .nameTheNote, on: .bass)
        says(["B and C are one fret apart, and so are E and F", "Every other natural has a sharp or flat"],
             .nameTheNote)
        let naturals = [0, 2, 4, 5, 7, 9, 11]
        for (index, note) in naturals.enumerated() {
            let next = naturals[(index + 1) % 7] + (index == 6 ? 12 : 0)
            XCTAssertEqual(next - note, [4, 11].contains(note) ? 1 : 2, "from \(sharp.name(pitchClass: note))")
        }
        says(["Seven have a letter to themselves. The five between them have two names each"], .nameTheNote)
        XCTAssertEqual((0..<12).filter { sharp.name(pitchClass: $0) == flat.name(pitchClass: $0) }, naturals)
    }

    /// "Two strings over and two frets up", from the two lowest strings; from the next two on a guitar it's three.
    func testTheOctaveIsWhereTheGuidesSayItIs() {
        for instrument in instruments {
            says(["go two strings over and two frets up"], .nameTheNote, on: instrument)
            says(["the same note is two strings over and two frets up"], .findTheNote, on: instrument)
            let neck = QuizNeck.of(instrument)
            for string in [low(neck), low(neck) - 1] {
                XCTAssertEqual(neck.openMidi[string - 2] - neck.openMidi[string], 10, "\(instrument) \(string)")
            }
        }
        says(["From the D or G it's three frets up", "it's only nine, so it takes three"], .findTheNote)
        for string in [3, 2] {
            XCTAssertEqual(QuizNeck.guitar.openMidi[string - 2] - QuizNeck.guitar.openMidi[string], 9, "\(string)")
        }
        XCTAssertFalse(QuizGuide.of(.findTheNote, on: .bass).tips.contains { $0.text.contains("three frets") })
    }

    func testFindTheNotesLandmarksAreAFretFromEverywhere() {
        says(["Every other fret is one away from one of those"], .findTheNote)
        let known = [0, 3, 5, 7, 9, 12]
        for fret in 0...12 where !known.contains(fret) {
            XCTAssertTrue(known.contains { abs($0 - fret) == 1 }, "fret \(fret)")
        }
        says(["Whatever fret a note is at on the low E, it's at that fret on the high E too"], .findTheNote)
        XCTAssertEqual(QuizNeck.guitar.openMidi[5] % 12, QuizNeck.guitar.openMidi[0] % 12)
        XCTAssertFalse(QuizGuide.of(.findTheNote, on: .bass).tips.contains { $0.title == "The two E strings match" },
                       "a bass has one")
    }

    func testTwoNotesShapesAreWhereItsGuidePutsThem() throws {
        for instrument in instruments {
            says(["On the next string up, a 4th is at the same fret and a 5th is two frets up"], .twoNotes,
                 on: instrument)
            let neck = QuizNeck.of(instrument)
            for string in neck.strings where string > 0 {
                let step = neck.openMidi[string - 1] - neck.openMidi[string]
                XCTAssertEqual(step, neck.crossesTheOddStep(string, string - 1) ? 4 : 5, "\(instrument) \(string)")
            }
            // The table is worked out from the lowest string, and said of the A as well.
            let rows = try XCTUnwrap(QuizGuide.of(.twoNotes, on: instrument).tips.first { !$0.table.isEmpty }).table
            XCTAssertEqual(rows.map(\.name), ["Octave", "Major 7th", "Minor 7th", "Major 6th", "Minor 6th"])
            XCTAssertEqual(rows.map(\.value),
                           ["2\u{00A0}frets up", "1\u{00A0}fret up", "the same fret", "1\u{00A0}fret back",
                            "2\u{00A0}frets back"])
            for string in [low(neck), low(neck) - 1] {
                for (row, interval) in zip(rows, [12, 11, 10, 9, 8]) {
                    let fret = interval - (neck.openMidi[string - 2] - neck.openMidi[string])
                    XCTAssertEqual(row.value, QuizCopy.moved(fret), "\(instrument) \(string), \(row.name)")
                }
            }
        }
        says(["Cross from G to B and every shape is one fret further up"], .twoNotes)
        XCTAssertEqual(QuizNeck.guitar.strings.filter { $0 > 0 && QuizNeck.guitar.crossesTheOddStep($0, $0 - 1) }, [2])
        XCTAssertFalse(QuizGuide.of(.twoNotes, on: .bass).tips.contains { $0.text.contains("G to B") })
    }

    /// Root at the bottom, the top or the middle, in every triad the puzzle can ask, and one shape for each inversion on
    /// a set of strings, in every key.
    func testATriadsRootIsWhereItsInversionPutsIt() {
        says(["At the bottom, it's root position. On top, it's 1st inversion. In the middle, it's 2nd inversion",
              "The root at the bottom is root position, the 3rd is 1st inversion and the 5th is 2nd inversion",
              "it keeps that shape in every key"], .triads)
        var seen = 0
        for instrument in instruments {
            let neck = QuizNeck.of(instrument)
            for strings in TriadStrings.on(neck) {
                for isMinor in [false, true] {
                    var shapes: [Int: Set<[Int]>] = [:]
                    for root in 0..<12 {
                        for shape in TriadShapes.all(root: root, intervals: isMinor ? [0, 3, 7] : [0, 4, 7],
                                                     on: strings, maxFret: 12)
                        where shape.highestFret - shape.lowestFret <= TriadQuestion.span {
                            let notes = shape.notes.compactMap {
                                neck.spot(playedAt: NeckSpot(string: $0.string, fret: $0.fret))
                            }
                            let asked = TriadQuestion(root: root, isMinor: isMinor, notes: notes,
                                                      instrument: instrument)
                            let place = asked.tones.firstIndex(of: .root)
                            XCTAssertEqual(place, [.root: 0, .first: 2, .second: 1][asked.inversion])
                            let bottom = notes[0].fret
                            shapes[asked.inversion.rawValue, default: []].insert(notes.map { $0.fret - bottom })
                            seen += 1
                        }
                    }
                    XCTAssertEqual(shapes.count, 3)
                    XCTAssertTrue(shapes.values.allSatisfy { $0.count == 1 }, "\(strings) \(isMinor): \(shapes)")
                }
            }
        }
        XCTAssertGreaterThan(seen, 250)
    }

    func testAMinorTriadIsAMajorOneWithItsThirdAFretLower() {
        says(["It's one fret lower in a minor triad, and the other two stay where they are"], .triads)
        for instrument in instruments {
            for strings in TriadStrings.on(.of(instrument)) {
                let major = QuizGuideShapes.triads(on: strings, isMinor: false, instrument: instrument)
                let minor = QuizGuideShapes.triads(on: strings, isMinor: true, instrument: instrument)
                XCTAssertEqual(major.map(\.inversion), [.root, .first, .second])
                XCTAssertEqual(minor.map(\.inversion), [.root, .first, .second])
                for (bright, dark) in zip(major, minor) {
                    for (index, tone) in bright.tones.enumerated() {
                        XCTAssertEqual(bright.notes[index].fret - dark.notes[index].fret, tone == .third ? 1 : 0)
                    }
                }
            }
        }
    }

    // MARK: - Intervals and chords

    func testCountingUpTheMajorScaleNamesTheInterval() {
        says(["Where you land is the interval: on 5, it's a 5th", "Just under 2, 3, 6 or 7 is the minor one",
              "Between 4 and 5 is the tritone", "4 and 8 make 12"], .hearTheGap)
        let scale = NoteOptions.majorScale
        for (degree, semitones) in scale.enumerated() where degree > 0 {
            let number = ["", "2nd", "3rd", "4th", "5th", "6th", "7th"][degree]
            XCTAssertTrue(QuizCopy.interval(semitones).hasSuffix(number), QuizCopy.interval(semitones))
            guard [2, 3, 6, 7].contains(degree + 1) else { continue }
            XCTAssertEqual(QuizCopy.interval(semitones), "major \(number)")
            XCTAssertEqual(QuizCopy.interval(semitones - 1), "minor \(number)")
        }
        XCTAssertEqual(QuizCopy.interval(6), "tritone")
        XCTAssertEqual(QuizCopy.interval(8), "minor 6th", "a major 3rd turned over")
        // The feels take in every interval, each once.
        let feels = [[12, 7, 5], [3, 4, 8, 9], [1, 2, 10, 11, 6]]
        XCTAssertEqual(feels.flatMap { $0 }.sorted(), Array(IntervalSet.range))
        // And the scale it plays is the major one, from the note the twelve start on.
        XCTAssertEqual(QuizSound.oneToEight.picks.compactMap { GuitarPhrase.midi($0.spot) },
                       (scale + [12]).map { QuizGuideShapes.gapStart + $0 })
    }

    /// Over every chord the chord puzzles can ask: seven kinds on twelve roots.
    private var everyChord: [WhichChordQuestion] {
        ChordKinds.asked.flatMap { kind in
            (0..<12).map { root in
                WhichChordQuestion(root: root, quality: kind,
                                   frets: ProgressionResolver.shape(root: root, quality: kind).frets, kinds: .all,
                                   plays: .strummed)
            }
        }
    }

    func testAChordsLowestNoteIsItsRoot() {
        says(["In every shape this puzzle uses, it's the lowest one"], .chordTones)
        says(["Hum the chord's lowest note"], .chordTonesByEar)
        XCTAssertEqual(everyChord.count, 84)
        for chord in everyChord {
            let lowest = chord.frets.indices.last { chord.frets[$0] != nil }
            XCTAssertEqual(lowest.flatMap(chord.tone(onString:)), .root, "\(chord.root) \(chord.quality)")
        }
    }

    func testAChordsOtherNotesAreWhereTheyreCountedFromTheRoot() {
        says(["the 3rd is one fret back, the ♭3rd is two back and the 5th is two up", "On the B string, each is one "
              + "fret further up", "The 7th is one fret under it, and the ♭7th is two"], .chordTones)
        let open = ChordVoicing.openMidi
        for string in 1..<6 {
            let further = string - 1 == 1 ? 1 : 0       // the B string
            for (tone, frets) in [(ChordTone.third, -1), (.flatThird, -2), (.fifth, 2)] {
                XCTAssertEqual(tone.semitones - (open[string - 1] - open[string]), frets + further, "\(string) \(tone)")
            }
        }
        for tone in ChordTone.allCases where tone != .root {
            let place = QuizCopy.place(of: tone)
            let count = ["one", "two", "three", "four", "five", "six", "seven"].firstIndex { place.hasPrefix($0) }
            let frets = (count ?? 99) + 1
            XCTAssertEqual(place.contains("below") ? 12 - frets : frets, tone.semitones, place)
        }
    }

    /// "Most": D7 and Fmaj7 have four notes and play each once. "Usually": more of the notes a shape has twice are the root
    /// or the 5th than anything else.
    func testWhatAShapePlaysTwiceIsUsuallyTheRootOrTheFifth() {
        says(["most shapes play some of them twice, usually the root or the 5th"], .chordTones)
        var twice: [ChordTone: Int] = [:], once: [String] = []
        for chord in everyChord where ChordToneQuestion.chords.contains(where: { $0 == (chord.root, chord.quality) }) {
            let tones = chord.frets.indices.compactMap(chord.tone(onString:))
            let doubled = Set(tones).filter { tone in tones.filter { $0 == tone }.count > 1 }
            for tone in doubled { twice[tone, default: 0] += 1 }
            if doubled.isEmpty { once.append("\(chord.root) \(chord.quality)") }
        }
        XCTAssertEqual(once.sorted(), ["2 dom7", "5 maj7"], "of the \(ChordToneQuestion.chords.count) it asks about")
        let rootOrFifth = (twice[.root] ?? 0) + (twice[.fifth] ?? 0)
        XCTAssertGreaterThan(rootOrFifth, 3 * (twice.values.reduce(0, +) - rootOrFifth), "\(twice)")
    }

    func testWhatTellsTheKindsApart() {
        says(["They all share the same root and 5th", "a sus chord has the 2nd or the 4th in its place",
              "Add the ♭7th and you get 7 or m7. The 7th, one fret higher, gives you maj7"], .whichChord)
        for kind in ChordKinds.asked {
            XCTAssertTrue(Set(ChordTone.of(kind)).isSuperset(of: [.root, .fifth]), "\(kind)")
        }
        XCTAssertEqual(ChordTone.of(.sus2), [.root, .second, .fifth])
        XCTAssertEqual(ChordTone.of(.sus4), [.root, .fourth, .fifth])
        XCTAssertEqual(ChordTone.of(.dom7), ChordTone.of(.major) + [.flatSeventh])
        XCTAssertEqual(ChordTone.of(.min7), ChordTone.of(.minor) + [.flatSeventh])
        XCTAssertEqual(ChordTone.of(.maj7), ChordTone.of(.major) + [.seventh])
        XCTAssertEqual(ChordTone.of(.minor), [.root, .flatThird, .fifth])
    }
}

extension XCTestCase {
    /// A puzzle's guide says all of these, somewhere: a test that holds a fact quotes the words it holds.
    func says(_ words: [String], _ quiz: Quiz, on instrument: Instrument = .guitar, line: UInt = #line) {
        let guide = QuizGuide.of(quiz, on: instrument)
        let all = (guide.tips.flatMap { [$0.title, $0.text, $0.more ?? ""] } + guide.why).joined(separator: "\n")
        for word in words { XCTAssertTrue(all.contains(word), "\(instrument): “\(word)”", line: line) }
    }
}
