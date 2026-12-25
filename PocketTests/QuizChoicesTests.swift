import XCTest
@testable import Pocket

/// What the Puzzles list remembers (ADR 0378 D3), read back forgivingly: a value from a later build costs
/// that one setting, never the rest, and a setting from an earlier one reads as what it was (ADR 0379).
final class QuizChoicesTests: XCTestCase {

    func testTicksAreKeptInTheListsOrderAndReadBack() {
        let ticked: Set<Quiz> = [.whichProgression, .nameTheNote, .chordTones, .numbersInAKey, .findTheNote]
        XCTAssertEqual(QuizChoices.stored(ticked), "nameTheNote,findTheNote,chordTones,numbersInAKey,whichProgression")
        XCTAssertEqual(QuizChoices.ticks(from: QuizChoices.stored(ticked)), ticked)
        XCTAssertEqual(QuizChoices.ticks(from: ""), [], "an empty value is nothing ticked")
        XCTAssertEqual(QuizChoices.ticks(from: "nameTheNote,someLaterQuiz"), [.nameTheNote])
        XCTAssertEqual(QuizChoices.ticks(from: QuizChoices.startingTicksStored), [.nameTheNote])
    }

    func testEverySettingIsKeptAndReadBack() throws {
        var settings = QuizSettings()
        var own = NoteOptions(notes: .key, key: 6, frets: .own, strings: [0, 3])
        own.setOwn(low: 2, high: 9)
        own.slowComesBack = true
        settings.nameTheNote = own
        var every = NoteOptions.theDots
        every.asksFor = .both
        settings.findTheNote = every
        settings.whichChordKinds = .allFive
        settings.whichChordPlays = .picked
        settings.numbers = .allSix
        settings.numberKeys = .all
        settings.numbersAsk = .number
        settings.twoNotesIntervals = try XCTUnwrap(IntervalSet([1, 6, 12]))
        settings.triadKinds = .majorOnly
        settings.gapIntervals = .all
        settings.gapPlays = .together
        settings.chordToneKinds = .sevenths
        settings.chordTonesByEarKinds = .majorAndMinor
        settings.fillChords = .addTheSix
        settings.hide = .all
        settings.twoNotesSameNote = false
        settings.whichScales = .toHear
        settings.modesToMake = try XCTUnwrap(ScaleSet([.lydian]))
        settings.modeShapes = .allFive
        settings.scalesToFinish = try XCTUnwrap(ScaleSet([.major, .minorPentatonic]))
        settings.finishShapes = .allFive
        XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)
    }

    func testASettingThisBuildCantReadStartsWhereTheListStartsAndKeepsTheRest() {
        let stored = #"{"nameTheNote":{"notes":"aLaterKind","frets":"dots","strings":[9]},"triadKinds":"majorOnly","#
            + #""hide":9,"gapIntervals":[0,13],"numbersAsk":"sideways"}"#
        let read = QuizChoices.settings(from: stored)
        XCTAssertEqual(read.nameTheNote.notes, .naturals, "an option it can't read starts where it starts")
        XCTAssertEqual(read.nameTheNote.frets, .dots, "and the ones beside it are kept")
        XCTAssertEqual(read.nameTheNote.strings(on: .guitar), Array(0...5), "no string a neck has")
        XCTAssertEqual(read.numbersAsk, QuizSettings().numbersAsk)
        XCTAssertEqual(read.triadKinds, .majorOnly, "the setting it can read is kept")
        XCTAssertEqual(read.hide, QuizSettings().hide)
        XCTAssertEqual(read.gapIntervals, QuizSettings().gapIntervals, "no interval a quiz asks about")
        XCTAssertEqual(read.fillChords, QuizSettings().fillChords, "a missing key starts where it starts")
        XCTAssertEqual(QuizChoices.settings(from: "not json"), QuizSettings())
        XCTAssertEqual(QuizChoices.settings(from: ""), QuizSettings())
    }

    /// The list on the phone was kept by slice 3 of ADR 0378: Name the note's range reads as its options.
    func testNameTheNotesRangeFromBeforeTheOptionsReadsAsTheSame() {
        for range in NoteRange.allCases {
            let read = QuizChoices.settings(from: #"{"noteRange":"\#(range.rawValue)","triadKinds":"majorOnly"}"#)
            XCTAssertEqual(read.nameTheNote, range.options, "\(range)")
            XCTAssertEqual(read.triadKinds, .majorOnly)
            XCTAssertEqual(read.findTheNote, .openPosition, "Find the note is new: it starts where it starts")
        }
        let both = #"{"noteRange":"allTwelve","nameTheNote":{"notes":"sharpsAndFlats","frets":"open"}}"#
        XCTAssertEqual(QuizChoices.settings(from: both).nameTheNote.notes, .sharpsAndFlats, "the options win")
        XCTAssertFalse(QuizChoices.stored(QuizSettings()).contains("noteRange"), "and the range isn't written")
    }

    /// What a build before ADR 0404 kept reads as the player had it, and what this one keeps an earlier one can read.
    func testWhatAnEarlierBuildKeptReadsAsItWas() throws {
        let kept = #"{"findTheNote":{"notes":"all","frets":"dots","strings":[0,1],"everyPlace":true},"#
            + #""twoNotesIntervals":[3,4,5,7],"chordToneKinds":"sevenths","whichChordKinds":"allFive"}"#
        let read = QuizChoices.settings(from: kept)
        XCTAssertEqual(read.findTheNote.asksFor, .everyPlace)
        XCTAssertEqual(read.chordToneKinds, .sevenths)
        XCTAssertEqual(read.whichChordKinds, .allFive)
        XCTAssertFalse(read.twoNotesSameNote, "it came up unasked where only some intervals were picked (D4)")
        XCTAssertEqual(read.whichScales, QuizSettings().whichScales, "the scale puzzles start where they start")
        let every = #"{"twoNotesIntervals":[1,2,3,4,5,6,7,8,9,10,11,12]}"#
        XCTAssertTrue(QuizChoices.settings(from: every).twoNotesSameNote, "and stays where every one was")

        var settings = QuizSettings()
        for (asksFor, everyPlace) in [(NoteOptions.AskFor.oneString, false), (.everyPlace, true), (.both, false)] {
            settings.findTheNote.asksFor = asksFor
            let stored = try JSONSerialization.jsonObject(with: Data(QuizChoices.stored(settings).utf8))
            let options = try XCTUnwrap((stored as? [String: Any])?["findTheNote"] as? [String: Any])
            XCTAssertEqual(options["everyPlace"] as? Bool, everyPlace, "what an earlier build looks for")
        }
    }

    /// Two things at least to tell apart, by ear: one alone reads as where the puzzle starts.
    func testWhatsToldApartByEarIsNeverOneAlone() {
        let one = QuizChoices.settings(from: #"{"whichChordKinds":["sus2"],"whichScales":["lydian"],"#
            + #""modesToMake":["lydian"],"scalesToFinish":["dorian"]}"#)
        XCTAssertEqual(one.whichChordKinds, QuizSettings().whichChordKinds)
        XCTAssertEqual(one.whichScales, QuizSettings().whichScales)
        XCTAssertEqual(one.modesToMake.scales, [.lydian], "one mode alone is something to ask")
        XCTAssertEqual(one.scalesToFinish, QuizSettings().scalesToFinish, "Dorian isn't one it finishes")
        let two = QuizChoices.settings(from: #"{"whichChordKinds":["sus2","sus4"],"whichScales":["lydian","major"]}"#)
        XCTAssertEqual(two.whichChordKinds, .suspended)
        XCTAssertEqual(two.whichScales.scales, [.major, .lydian])
    }

    func testTheLengthIsOneOfTheThree() {
        XCTAssertEqual(QuizChoices.length(from: 20), 20)
        XCTAssertEqual(QuizChoices.length(from: 12), 15)
        XCTAssertEqual(QuizChoices.length(from: 0), 15)
    }
}
