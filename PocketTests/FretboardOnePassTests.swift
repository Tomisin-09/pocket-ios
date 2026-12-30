import SwiftUI
import XCTest
@testable import Pocket

/// **One pass of a run, on its own** (ADR 0414 D2): what an exercise's Hear plays and its board walks. An up-and-back
/// run ends on the note it started from, which the run itself leaves off when it goes straight on, since the next time
/// through starts there. A run going one way, a drawn drill and a run that rests play what they always did.
final class FretboardOnePassTests: XCTestCase {

    /// Where on the neck one pass plays, a slot at a time, companions and all.
    private func played(_ drill: FretboardDrill) -> [[NeckSpot]] { drill.onePass.map { spots(drill, at: $0) } }

    /// The same run resting, which has always come home first (ADR 0367 D2): its slots up to the rest.
    private func resting(_ drill: FretboardDrill) -> [[NeckSpot]] {
        let last = drill.notes.lastIndex { $0 != nil } ?? -1
        return (0...last).map { spots(drill, at: $0) }
    }

    private func spots(_ drill: FretboardDrill, at slot: Int) -> [NeckSpot] {
        drill.sounding(at: slot).map { NeckSpot(string: $0.string, fret: $0.fret) }
    }

    private func assertComesHome(_ straight: FretboardDrill, like rested: FretboardDrill, _ what: String,
                                 line: UInt = #line) {
        XCTAssertEqual(played(straight), resting(rested), "\(what): not the notes it plays when it rests", line: line)
        XCTAssertGreaterThan(straight.onePass.count, straight.noteCount, "\(what): nothing was added", line: line)
        XCTAssertEqual(Array(straight.onePass.prefix(straight.noteCount)), Array(straight.notes.indices),
                       "\(what): the cycle itself changed", line: line)
    }

    /// A run in a sequence plays its way home whether it rests or not (ADR 0427 D1), so one pass is the run itself.
    private func assertIsHomeAlready(_ straightOn: FretboardDrill, like rested: FretboardDrill, _ what: String,
                                     line: UInt = #line) {
        XCTAssertEqual(played(straightOn), resting(rested), "\(what): not the notes it plays when it rests", line: line)
        XCTAssertEqual(straightOn.onePass, Array(straightOn.notes.indices), "\(what): something was added", line: line)
        XCTAssertNil(straightOn.homeSlots, what, line: line)
    }

    // MARK: - Every up-and-back run comes home

    func testAScaleEndsOnTheNoteItStartedFrom() {
        for layout in ScaleLayout.allCases {
            for pattern in SequencePattern.allCases {
                for octaves in 1...2 {
                    var run = ScaleRun(scale: .major, rootPitchClass: 7, octaves: octaves, notesPerBeat: 2,
                                       layout: layout, sequence: pattern)
                    let what = "\(layout), \(pattern), \(octaves)"
                    let straightOn = run.expanded(instrument: .guitar, beatsPerBar: 4)
                    let isStraight = run.playedSequence(on: .guitar) == .straight
                    run.repeats = .onBeatOne
                    let rested = run.expanded(instrument: .guitar, beatsPerBar: 4)
                    if isStraight {
                        assertComesHome(straightOn, like: rested, what)
                    } else {
                        assertIsHomeAlready(straightOn, like: rested, what)
                    }
                    let ends = played(straightOn)
                    XCTAssertEqual(ends.last, ends.first, "\(what): not the note it began on")
                }
            }
        }
    }

    func testAnArpeggioEndsOnTheNoteItStartedFrom() {
        for octaves in 1...2 {
            for pattern in [SequencePattern.straight, .groupsOfThree] {
                var run = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9, octaves: octaves, sequence: pattern)
                let straightOn = run.expanded(instrument: .guitar, beatsPerBar: 4)
                run.repeats = .onBeatOne
                let rested = run.expanded(instrument: .guitar, beatsPerBar: 4)
                if pattern == .straight {
                    assertComesHome(straightOn, like: rested, "\(octaves)")
                } else {
                    assertIsHomeAlready(straightOn, like: rested, "\(pattern), \(octaves)")
                }
                XCTAssertEqual(played(straightOn).last, played(straightOn).first)
            }
        }
    }

    /// Hear isn't offered on the bass neck, and Watch is: the board comes home there too.
    func testABassRunEndsOnTheNoteItStartedFrom() {
        var scale = ScaleRun.eMinorPentatonicBass
        var arpeggio = ArpeggioRun.eMinorSeventhBass
        let straightScale = scale.expanded(instrument: .bass, beatsPerBar: 4)
        let straightArpeggio = arpeggio.expanded(instrument: .bass, beatsPerBar: 4)
        scale.repeats = .onBeatOne
        arpeggio.repeats = .onBeatOne
        assertComesHome(straightScale, like: scale.expanded(instrument: .bass, beatsPerBar: 4), "scale")
        assertComesHome(straightArpeggio, like: arpeggio.expanded(instrument: .bass, beatsPerBar: 4), "arpeggio")
    }

    /// A picking run that climbs a few frets each pass comes home to the note its last pass began on, as it does
    /// before a rest.
    func testAPickingRunEndsOnTheNoteItsLastPassStartedFrom() {
        for (what, start) in [("retraced", FretboardRun.chromaticWarmup), ("restated", .hammerOnPullOff)] {
            for passes in [1, 3] {
                var run = start
                run.fretShiftPerPass = passes > 1 ? 1 : 0
                run.passCount = passes
                let straight = run.expanded(beatsPerBar: 4)
                run.repeats = .onBeatOne
                assertComesHome(straight, like: run.expanded(beatsPerBar: 4), "\(what), \(passes) passes")
                let home = NeckSpot(string: run.fromString, fret: run.baseFret + passes - 1)
                XCTAssertEqual(played(straight).last, [home], "\(what), \(passes) passes")
            }
        }
    }

    /// Triads come home to the chord they started on, whole.
    func testTriadsEndOnTheChordTheyStartedOn() {
        for playAs in TriadRun.PlayAs.allCases {
            var run = TriadRun(tonic: 0, playAs: playAs, roundTrip: true)
            let straight = run.expanded(beatsPerBar: 4)
            run.repeats = .onBeatOne
            assertComesHome(straight, like: run.expanded(beatsPerBar: 4), "\(playAs)")
            XCTAssertEqual(straight.onePass.last.flatMap(straight.chordIndex(at:)), straight.chordIndex(at: 0))
        }
    }

    // MARK: - What plays as it always did

    func testNothingIsAddedToARunThatAlreadyEndsWhereItShould() {
        var oneWay = ScaleRun.aMinorPentatonic
        oneWay.roundTrip = false
        var rests = ScaleRun.aMinorPentatonic
        rests.repeats = .onBeatOne
        var picking = FretboardRun.chromaticWarmup
        picking.roundTrip = false
        let progression = TriadRun(tonic: 0, source: .progression, progression: TriadRun.defaultProgression)
        let drills = [
            "one way": oneWay.expanded(instrument: .guitar, beatsPerBar: 4),
            "resting": rests.expanded(instrument: .guitar, beatsPerBar: 4),
            "a one-way picking run": picking.expanded(beatsPerBar: 4),
            "a progression": progression.expanded(beatsPerBar: 4),
            "drawn": FretboardDrill.spiderWalk
        ]
        for (what, drill) in drills {
            XCTAssertEqual(drill.onePass, Array(drill.notes.indices), what)
            XCTAssertEqual(drill.onePassInBeats, drill.lengthInBeats, accuracy: 1e-9, what)
        }
    }

    /// The way home is worked out each time, never saved: it isn't in what an exercise writes down.
    func testTheWayHomeIsNeverSaved() throws {
        let drill = ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)
        XCTAssertNotNil(drill.homeSlots)
        let written = try JSONEncoder().encode(drill)
        XCTAssertFalse(try XCTUnwrap(String(bytes: written, encoding: .utf8)).contains("homeSlots"))
        XCTAssertNil(try JSONDecoder().decode(FretboardDrill.self, from: written).homeSlots)
    }

    // MARK: - The board's walk

    /// The board lights the pass's own slots, a slot at a time, and the run's loop is unchanged.
    func testTheBoardLightsTheNoteItEndsOn() {
        let drill = ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)
        let slot = 1 / Double(drill.notesPerBeat)
        XCTAssertEqual(drill.onePassInBeats, drill.lengthInBeats + slot, accuracy: 1e-9)
        for (step, index) in drill.onePass.enumerated() {
            XCTAssertEqual(drill.onePassSlot(atBeat: (Double(step) + 0.5) * slot), index, "slot \(step)")
        }
        XCTAssertNil(drill.onePassSlot(atBeat: -0.1), "before the sound starts, nothing is lit")
        XCTAssertEqual(drill.activeNoteIndex(atBeat: drill.lengthInBeats + slot / 2), 0, "the run goes round as before")
    }

    /// Whoever walks the board hears that a pass is over a moment late. Until then it stays on the note the pass ended
    /// on: going round again lit the run's second note.
    func testTheBoardStaysOnItsLastNoteUntilThePassIsOver() {
        var oneWay = ScaleRun.aMinorPentatonic
        oneWay.roundTrip = false
        let drills = [
            "up and back": ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4),
            "one way": oneWay.expanded(instrument: .guitar, beatsPerBar: 4),
            "triads": TriadRun(tonic: 0, playAs: .broken, roundTrip: true).expanded(beatsPerBar: 4),
            "climbing": Self.climbing
        ]
        for (what, drill) in drills {
            for late in [0, 0.001, 0.4, 50, 1e9] {
                XCTAssertEqual(drill.onePassSlot(atBeat: drill.onePassInBeats + late), drill.onePass.last,
                               "\(what), \(late) beats late")
            }
        }
        XCTAssertNil(FretboardDrill(notesPerBeat: 2, notes: []).onePassSlot(atBeat: 1), "nothing to stay on")
    }

    /// 1-2-3-4 on every string, then again three frets higher, up and back: its home note has a slot before it in the
    /// run, on another fret, so there the run draws an arrow into it.
    private static var climbing: FretboardDrill {
        var run = FretboardRun.chromaticWarmup
        run.fretShiftPerPass = 3
        run.passCount = 2
        return run.expanded(beatsPerBar: 4)
    }

    /// The arrow into a note starts at the slot before it in the run. A pass coming home comes from the run's last note
    /// instead, so none is drawn, for as long as that note is lit.
    func testNoArrowIsDrawnIntoTheNoteAPassComesHomeTo() throws {
        let climbing = Self.climbing, slot = 1 / Double(climbing.notesPerBeat)
        XCTAssertGreaterThan(try XCTUnwrap(climbing.onePass.last), 0, "no slot before it, so this proves nothing")
        XCTAssertFalse(climbing.onePassComesHome(atBeat: climbing.lengthInBeats - slot / 2), "the run itself")
        XCTAssertTrue(climbing.onePassComesHome(atBeat: climbing.lengthInBeats + slot / 2))
        XCTAssertTrue(climbing.onePassComesHome(atBeat: climbing.onePassInBeats + slot / 2), "it came back at the end")

        // Triads come home a chord at a time: one jump to it, then up through it as ever.
        let triads = TriadRun(tonic: 0, playAs: .broken, roundTrip: true).expanded(beatsPerBar: 4)
        let third = 1 / Double(triads.notesPerBeat)
        let home = (0..<3).map { triads.onePassComesHome(atBeat: triads.lengthInBeats + (Double($0) + 0.5) * third) }
        XCTAssertEqual(home, [true, false, false])
    }

    /// The board draws that note as it does with **Display**'s arrows turned off, and the run's own pass over it with one.
    @MainActor
    func testTheBoardLeavesTheArrowOut() throws {
        let drill = Self.climbing, home = try XCTUnwrap(drill.onePass.last)
        XCTAssertNotEqual(drill.notes[home]?.position, drill.notes[home - 1]?.position, "no arrow to leave out")
        let drawn = { (comesHome: Bool, showsMoves: Bool) throws -> Data in
            let defaults = try XCTUnwrap(UserDefaults(suiteName: "FretboardOnePassTests"))
            defer { defaults.removePersistentDomain(forName: "FretboardOnePassTests") }
            defaults.set(showsMoves, forKey: AppSettings.Key.fretboardShowsMoves)
            let board = FretboardGrid(drill: drill, activeIndex: home, comesHome: comesHome)
                .frame(width: 360).defaultAppStorage(defaults)
            return try XCTUnwrap(ImageRenderer(content: board).uiImage?.pngData())
        }
        let withArrow = try drawn(false, true), comingHome = try drawn(true, true), arrowsOff = try drawn(true, false)
        XCTAssertNotEqual(withArrow, comingHome, "the arrow is still there")
        XCTAssertEqual(comingHome, arrowsOff, "something else changed with it")
    }

    // MARK: - What Hear plays

    /// A sequence turns on its top note, picked twice (ADR 0427 D1), and Hear picks both.
    func testHearPicksASequencesTopNoteTwice() {
        let run = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: ScaleRun.aMinorPentatonic.position,
                           sequence: .groupsOfFour)
        let drill = run.expanded(instrument: .guitar, beatsPerBar: 4)
        let spots = GuitarPhrase.drill(drill, bpm: 60).picks.map(\.spot)
        let top = spots.count / 2
        XCTAssertEqual(spots.count, drill.noteCount)
        XCTAssertEqual(spots[top], spots[top - 1])
        XCTAssertEqual(spots[top], run.ascendingNotes.last.map { NeckSpot(string: $0.string, fret: $0.fret) })
        XCTAssertEqual(spots.last, spots.first)
    }

    func testHearPicksTheNoteItEndsOnAndLetsItGoASlotLater() throws {
        let drill = ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)
        let phrase = GuitarPhrase.drill(drill, bpm: 60)
        XCTAssertEqual(phrase.picks.count, drill.noteCount + 1)
        XCTAssertEqual(phrase.picks.last?.spot, phrase.picks.first?.spot)
        XCTAssertEqual(try XCTUnwrap(phrase.picks.last).time, drill.lengthInBeats, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(phrase.lifts.last).time, drill.onePassInBeats, accuracy: 1e-9)
        XCTAssertEqual(FretboardHearButton.seconds(drill), drill.onePassInBeats, accuracy: 1e-9,
                       "Hear stops before its last note has sounded")
    }
}
