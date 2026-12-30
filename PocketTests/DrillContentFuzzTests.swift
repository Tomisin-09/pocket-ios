import XCTest
@testable import Pocket

/// Drills no editor could make, a few thousand of them, read through the doors every screen reads and
/// then played the way the board, the strum lane, the chord lane and the metronome play them (ADR 0356
/// D7).
///
/// Every number is drawn from the ones that break arithmetic: both ends of `Int`, around zero, each
/// range's edges and just past them. Lists run longer than any editor makes. A trap or a runaway loop
/// in anything below ends the test process, which is what a failure here looks like, and the seed makes
/// it the same failure on every run, locally and on CI.
@MainActor
final class DrillContentFuzzTests: XCTestCase {

    private static let rounds = 150

    private static let positive = hostile.filter { $0 > 0 }

    private static let hostile: [Int] = [
        .min, .min + 1, -1_000_000_000_000, -1_000, -25, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13,
        16, 17, 24, 25, 1_000, 1_000_000_000_000, .max - 1, .max
    ]

    private var random = SeededGenerator(seed: 0x0356_D7)

    // MARK: - The doors

    func testNoFretboardContentBreaksTheBoard() throws {
        continueAfterFailure = false
        let kinds: [() -> [String: Any]] = [run, scale, arpeggio, triads, drawn]
        for round in 0..<Self.rounds * kinds.count {
            let exercise = try exercise(.warmup, kinds[round % kinds.count]())
            exercise.instrumentRaw = pick(Instrument.allCases.map(\.rawValue))
            guard let content = exercise.fretboardContent else { continue }
            checkHeld(content)
            guard let drill = exercise.fretboardDrill else { continue }
            play(drill)
        }
    }

    func testNoStrumOrChordContentBreaksItsLane() throws {
        continueAfterFailure = false
        for _ in 0..<Self.rounds {
            if let pattern = try exercise(.strumming, strum()).strumPattern { play(pattern) }
            if let progression = try exercise(.chords, chords()).chordProgression { play(progression) }
            if let sheet = try exercise(.strumChords, ["version": 1, "strumPattern": strum(),
                                                       "chordProgression": chords()]).strumChordSheet {
                play(sheet.strumPattern)
                play(sheet.chordProgression)
            }
        }
    }

    func testNoBeatRowBreaksTheMetronome() throws {
        continueAfterFailure = false
        for _ in 0..<Self.rounds {
            var row: [String: Any] = [:]
            if flip() { row["beats"] = list(30) { self.pick(BeatState.allCases.map(\.rawValue) + ["loud"]) } }
            // Half the time every group is positive, the only grouping the check goes on to add up.
            if flip() { row["grouping"] = list(20) { self.flip() ? self.number() : self.pick(Self.positive) } }
            let setup = MetronomeSetup.decoding(try JSONSerialization.data(withJSONObject: row))
            XCTAssertTrue(setup?.grouping?.allSatisfy(DrillContentLimits.beatsInABar.contains) ?? true)
            for signature in TimeSignature.presets {
                XCTAssertEqual(setup?.beatStates(for: signature).count ?? signature.beats, signature.beats)
                _ = setup?.grouping(for: signature)
            }
        }
    }

    // MARK: - Playing what came through

    /// What came through is held, checked before anything plays it: a value that wasn't would loop or
    /// trap in the playing, and the test stops here first (`continueAfterFailure`) rather than hang.
    private func checkHeld(_ content: FretboardContent) {
        typealias Limits = DrillContentLimits
        let strings = 0..<Limits.mostStrings
        switch content {
        case .run(let run):
            XCTAssertTrue(Limits.passes.contains(run.passCount) && run.fingers.count <= Limits.mostFingers
                          && run.fingers.allSatisfy(Limits.fingers.contains)
                          && Limits.anchorFrets.contains(run.baseFret)
                          && strings.contains(run.fromString) && strings.contains(run.toString)
                          && Limits.fretShift.contains(run.fretShiftPerPass)
                          && Limits.fretShift.contains(run.fretShiftPerString)
                          && Limits.notesPerBeat.contains(run.notesPerBeat), "\(run)")
        case .scale(let scaleRun):
            XCTAssertTrue(Limits.notesPerBeat.contains(scaleRun.notesPerBeat))
        case .arpeggio(let arpeggioRun):
            XCTAssertTrue(Limits.notesPerBeat.contains(arpeggioRun.notesPerBeat))
        case .triads(let triadRun):
            let steps = triadRun.progression?.steps ?? []
            XCTAssertTrue(Limits.notesPerBeat.contains(triadRun.notesPerBeat) && steps.count <= Limits.mostChords
                          && steps.allSatisfy { Limits.barsPerStep.contains($0.bars) })
        case .custom(let drill):
            XCTAssertTrue(Limits.notesPerBeat.contains(drill.notesPerBeat) && drill.notes.count <= Limits.mostSlots
                          && (1...Limits.mostStrings).contains(drill.stringCount)
                          && drill.notes.allSatisfy { $0.map { Limits.frets.contains($0.fret) } ?? true })
        }
    }

    private static let beats: [Double] = [0, 0.5, 1, 3.75, 17, 1_000_000]

    private func play(_ drill: FretboardDrill) {
        let notes = drill.notes.compactMap { $0 } + (drill.companions ?? []).flatMap { $0 }
        XCTAssertTrue(notes.allSatisfy { DrillContentLimits.frets.contains($0.fret) }, "a fret off the neck")
        XCTAssertTrue(notes.allSatisfy { (0..<DrillContentLimits.mostStrings).contains($0.string) })
        _ = drill.lengthInBeats
        _ = drill.slotLengths
        _ = drill.plottedPositions
        _ = (drill.displayLowestFret, drill.displayFretSpan)
        for beat in Self.beats { _ = drill.activeNoteIndex(atBeat: beat) }
        for index in [0, 1, -1, drill.noteCount, drill.noteCount * 2 + 1] {
            _ = (drill.note(at: index), drill.sounding(at: index), drill.beatOffset(ofNote: index))
        }
        for index in 0..<min(drill.noteCount, 4) { _ = drill.displayWindow(activeIndex: index) }
        for note in notes { _ = drill.pitchClass(of: note) }
        _ = drill.withLegatoJoins()
    }

    private func play(_ pattern: StrumPattern) {
        XCTAssertTrue(DrillContentLimits.notesPerBeat.contains(pattern.slotsPerBeat))
        _ = (pattern.lengthInBeats, pattern.clickIntensities)
        for beat in Self.beats { _ = pattern.activeSlotIndex(atBeat: beat) }
        for index in [0, 1, -1, pattern.slotCount + 3] {
            _ = (pattern.slot(at: index), pattern.beatOffset(ofSlot: index))
        }
    }

    private func play(_ progression: ChordProgression) {
        XCTAssertTrue(progression.changes.allSatisfy { DrillContentLimits.beatsPerChord.contains($0.beats) })
        _ = (progression.lengthInBeats, progression.resolvedKeyRoot)
        for beat in Self.beats { _ = progression.activeIndex(atBeat: beat) }
        for index in [0, 1, -1, progression.changeCount] {
            _ = (progression.beatOffset(ofChange: index), progression.change(at: index),
                 progression.nextIndex(after: index))
        }
        for change in progression.changes {
            let voicing = change.voicing
            XCTAssertLessThanOrEqual(voicing.frets.count, DrillContentLimits.mostStrings)
            _ = (voicing.midiNotes, voicing.pitchClasses, voicing.rootPitchClass, voicing.isValid)
            _ = (voicing.displayBaseFret, voicing.displayFretWindow(), voicing.degreeLabels, voicing.noteLabels())
            _ = (voicing.lowestFret, voicing.highestFret, progression.numeral(for: voicing))
        }
    }

    // MARK: - Content no editor makes

    private func run() -> [String: Any] {
        ["kind": "run", "run": [
            "version": 1, "fingers": list(20) { self.number() }, "baseFret": number(), "fromString": number(),
            "toString": number(), "roundTrip": flip(), "notesPerBeat": number(), "fretShiftPerPass": number(),
            "passCount": number(), "fretShiftPerString": number(),
            "returnStyle": pick(ReturnStyle.allCases.map(\.rawValue))
        ] as [String: Any]]
    }

    private func scale() -> [String: Any] {
        ["kind": "scale", "scale": [
            "version": 1, "scaleRaw": pick(GuitarScale.allCases.map(\.rawValue) + ["?"]),
            "rootPitchClass": number(), "position": number(), "octaves": number(), "roundTrip": flip(),
            "notesPerBeat": number(), "layoutRaw": pick(ScaleLayout.allCases.map(\.rawValue) + ["?"]),
            "sequenceRaw": pick(SequencePattern.allCases.map(\.rawValue) + ["?"]),
            "startsFromLowestRoot": flip(), "oneOctaveRaw": pick(BoxOctave.allCases.map(\.rawValue) + ["?"])
        ] as [String: Any]]
    }

    private func arpeggio() -> [String: Any] {
        ["kind": "arpeggio", "arpeggio": [
            "version": 1, "qualityRaw": pick(ArpeggioQuality.allCases.map(\.rawValue) + ["?"]),
            "rootPitchClass": number(), "position": number(), "octaves": number(), "roundTrip": flip(),
            "notesPerBeat": number(), "startsFromLowestRoot": flip(),
            "oneOctaveRaw": pick(BoxOctave.allCases.map(\.rawValue)),
            "sequence": pick(SequencePattern.allCases.map(\.rawValue) + ["?"])
        ] as [String: Any]]
    }

    private func triads() -> [String: Any] {
        let steps = list(80) {
            ["semitones": self.number(), "quality": self.pick(ChordGrip.Quality.allCases.map(\.rawValue)),
             "bars": self.number()] as [String: Any]
        }
        return ["kind": "triads", "triads": [
            "version": 1, "tonic": number(), "isMinor": flip(),
            "strings": pick(TriadStrings.allCases.map(\.rawValue)),
            "source": pick(TriadRun.Source.allCases.map(\.rawValue)),
            "placement": pick(TriadRun.Placement.allCases.map(\.rawValue)),
            "playAs": pick(TriadRun.PlayAs.allCases.map(\.rawValue)),
            "lowFret": number(), "highFret": number(), "climbInversion": number(), "notesPerBeat": number(),
            "roundTrip": flip(), "progression": ["name": "Fuzz", "steps": steps] as [String: Any]
        ] as [String: Any]]
    }

    private func drawn() -> [String: Any] {
        let notes: [Any] = list(40) {
            guard self.flip() else { return NSNull() }
            var note: [String: Any] = ["string": self.number(), "fret": self.number()]
            if self.flip() { note["bend"] = self.number() }
            if self.flip() { note["release"] = self.number() }
            if self.flip() { note["technique"] = self.pick(FretTechnique.allCases.map(\.rawValue)) }
            if self.flip() { note["tied"] = true }
            return note
        }
        var drill: [String: Any] = ["version": 1, "notesPerBeat": number(), "stringCount": number(), "notes": notes]
        if flip() { drill["rootPitchClass"] = number() }
        // Half the time a list that fits the notes, so the uneven path is played as well as refused.
        if flip() {
            drill["lengths"] = flip() ? notes.map { _ in self.pick([1, 3, 4, 6, 12]) } : list(40) { self.number() }
        }
        return ["kind": "custom", "drill": drill]
    }

    private func strum() -> [String: Any] {
        let slots: [Any] = list(40) {
            let direction = self.pick(StrumDirection.allCases.map(\.rawValue))
            let keyed: [String: Any] = ["direction": direction, "accented": self.flip()]
            return self.flip() ? direction as Any : keyed as Any
        }
        return ["version": 2, "slotsPerBeat": number(), "slots": slots]
    }

    private func chords() -> [String: Any] {
        let changes = list(80) {
            var voicing: [String: Any] = ["name": "X", "frets": self.list(10) { self.fretOrNone() }]
            if self.flip() { voicing["fingers"] = self.list(10) { self.fretOrNone() } }
            return ["beats": self.number(), "voicing": voicing] as [String: Any]
        }
        var progression: [String: Any] = ["version": 1, "keyIsMinor": flip(), "changes": changes]
        if flip() { progression["keyRoot"] = number() }
        return progression
    }

    // MARK: - Drawing

    private func number() -> Int { pick(Self.hostile) }
    private func fretOrNone() -> Any { flip() ? number() as Any : NSNull() as Any }
    private func flip() -> Bool { Bool.random(using: &random) }
    private func pick<T>(_ values: [T]) -> T { values[Int.random(in: 0..<values.count, using: &random)] }
    private func list<T>(_ most: Int, _ make: () -> T) -> [T] {
        (0..<Int.random(in: 0...most, using: &random)).map { _ in make() }
    }

    private func exercise(_ template: ExerciseTemplate, _ content: [String: Any]) throws -> Exercise {
        Exercise(name: "Fuzz", template: template, templatePayload: try JSONSerialization.data(withJSONObject: content))
    }
}
