import XCTest
@testable import Pocket

/// A routine's block in words (ADR 0393). `.run` is what the routine screen has always said, and has to go on saying;
/// `.preview` and `.kept` are for somebody who was sent the routine.
@MainActor
final class RoutineBlockLineTests: XCTestCase {

    private func song(_ title: String = "Slow Bend", artist: String = "Jack Trader", audio: Bool = false) -> Song {
        Song(title: title, artist: artist, duration: 240, ref: SongRef(id: "line-\(title)", source: .localFile),
             audioFileName: audio ? "line.mp3" : nil)
    }

    private func loop(_ name: String = "Chorus", on song: Song?, _ mode: LoopRunMode = .trainer) -> RoutineItem {
        let loop = Loop(name: name, start: 0, end: 0.25, speed: 1, repeats: 4)
        loop.song = song
        let item = RoutineItem.item(loop)
        item.loopRunMode = mode
        return item
    }

    private func drill(_ name: String = "Pop Changes", _ template: ExerciseTemplate = .basic) -> Exercise {
        let drill = Exercise.commandAnchored(name: name, command: 80, template: template)
        drill.targetTempoOverride = 96
        return drill
    }

    private func words(_ item: RoutineItem, _ wording: RoutineBlockLine.Wording = .run) -> [String?] {
        let line = RoutineBlockLine(item, wording: wording)
        return [line.title, line.detail, line.symbolName]
    }

    /// Everything the row shows, and the repeats only where the editor's button doesn't say them.
    func testVoiceOverHearsWhatTheRowShows() {
        func line(reps: Int, take: Bool, detail: String? = "Command 80 → 96 BPM") -> RoutineBlockLine {
            RoutineBlockLine(id: UUID(), title: "Pop Changes", detail: detail, symbolName: "", kind: .unit, reps: reps,
                             recordsTake: take, wasNotSent: false)
        }
        XCTAssertEqual(line(reps: 1, take: false).spoken(), "Pop Changes. Command 80 → 96 BPM")
        XCTAssertEqual(line(reps: 3, take: true).spoken(),
                       "Pop Changes. Command 80 → 96 BPM. Repeats 3 times. Records a take")
        XCTAssertEqual(line(reps: 3, take: true, detail: nil).spoken(sayingRepeats: false),
                       "Pop Changes. Records a take")
    }

    private func orphan(_ label: String?) -> RoutineItem {
        let item = RoutineItem(kind: .focused)
        item.orphanLabel = label
        return item
    }

    // MARK: - The routine's own screen

    func testTheRoutineScreensWordsAreUnchanged() {
        let exercise = drill()
        XCTAssertEqual(words(.item(exercise)), ["Pop Changes", "Command 80 → 96 BPM", ExerciseTemplate.basic.iconName])
        XCTAssertEqual(words(.item(drill(""))).first, "Untitled exercise")
        let eighths = drill()
        eighths.commandNotesPerBeat = 2
        XCTAssertEqual(words(.item(eighths))[1], eighths.commandProgressLabel)

        XCTAssertEqual(words(loop(on: song())), ["Chorus", "Slow Bend", "repeat"])
        XCTAssertEqual(words(loop("", on: song())).first, "Untitled loop")
        XCTAssertEqual(words(loop(on: nil)), ["Chorus", nil, "repeat"])
        XCTAssertEqual(words(loop(on: song(), .ear)),
                       ["Chorus", "Active listening · Slow Bend", LoopRunMode.ear.symbolName])
        XCTAssertEqual(words(loop(on: song(), .improvise)),
                       ["Chorus", "Improvise · Slow Bend", LoopRunMode.improvise.symbolName])
        XCTAssertEqual(words(loop(on: nil, .ear))[1], "Active listening")

        XCTAssertEqual(words(.item(song())), ["Slow Bend", "Jack Trader", "music.note"])
        XCTAssertEqual(words(.item(song("", artist: ""))), ["Untitled song", "Play-along", "music.note"])
        XCTAssertEqual(words(.rest()), ["Rest", "Breather", "pause.fill"])
    }

    /// Your own practice and a round of puzzles have no tempo, on the routine's screen or on one you were sent.
    func testABlockOfYourOwnAndPuzzlesHaveNoTarget() {
        let own = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
        own.clickEnabled = false
        for wording in [RoutineBlockLine.Wording.run, .preview, .kept] {
            XCTAssertNil(RoutineBlockLine(.item(own), wording: wording).detail, "\(wording)")
        }
        own.clickEnabled = true
        own.clickBPM = 54
        XCTAssertEqual(RoutineBlockLine(.item(own), wording: .kept).detail, "Metronome 54 BPM · 4/4")
        let puzzles = Exercise(name: "Name the note", template: .quiz)
        XCTAssertEqual(puzzles.targetLabel, puzzles.commandProgressLabel)
        XCTAssertFalse(puzzles.targetLabel.contains("Target"), puzzles.targetLabel)
    }

    /// A block that can't run: the thing was deleted, or it never came, and only the second has a name to give.
    func testASkippedBlockSaysWhy() {
        XCTAssertEqual(words(orphan(nil)), ["Unit removed", "Skipped — the unit was deleted", "questionmark"])
        XCTAssertEqual(words(orphan("Chorus — Slow Bend")),
                       ["Chorus — Slow Bend", "Skipped — not on this device", "questionmark"])
        XCTAssertEqual(words(orphan("   ")), ["Unit removed", "Skipped — the unit was deleted", "questionmark"],
                       "a label of nothing but spaces isn't a name")
        XCTAssertEqual(RoutineBlockLine(orphan("Verse")).kind, .skipped)
    }

    /// The badges: how often it runs, on a block that plays; and that it records, by the rule the player acts on.
    func testTheBadgesFollowTheBlock() {
        let item = RoutineItem.item(drill())
        XCTAssertFalse(RoutineBlockLine(item).repeats)
        item.reps = 3
        item.recordsTake = true
        XCTAssertTrue(RoutineBlockLine(item).repeats)
        XCTAssertEqual(RoutineBlockLine(item).reps, 3)
        XCTAssertTrue(RoutineBlockLine(item).recordsTake)

        let rest = RoutineItem.rest(), gone = orphan(nil), whole = RoutineItem.item(song())
        for other in [rest, gone] {
            other.reps = 3
            XCTAssertFalse(RoutineBlockLine(other).repeats)
        }
        whole.recordsTake = true
        XCTAssertFalse(RoutineBlockLine(whole).recordsTake, "a song has no recorder (ADR 0179 D6)")
    }

    // MARK: - One you were sent

    /// Somebody who has never opened a drill reads the tempo it's heading for, and in what notes.
    func testADrillGivesItsTargetAlone() {
        let exercise = drill()
        for wording in [RoutineBlockLine.Wording.preview, .kept] {
            XCTAssertEqual(RoutineBlockLine(.item(exercise), wording: wording).detail, "Target 96 BPM")
        }
        exercise.commandNotesPerBeat = 2
        XCTAssertEqual(exercise.targetLabel, "Target 96 BPM · 8ths")
        exercise.targetTempo = 144
        XCTAssertEqual(exercise.targetLabel, "Target 96 BPM · 8ths", "the old stored target isn't where it goes")
    }

    /// With Reach off, a run climbs no higher than its command.
    func testADrillWithNoReachGivesItsCommand() {
        let exercise = drill()
        exercise.includeReach = false
        XCTAssertEqual(exercise.targetLabel, "Target 80 BPM")
    }

    func testAKeptSongAsksForItsRecordingUntilItHasOne() {
        XCTAssertEqual(words(loop(on: song()), .kept)[1], "Slow Bend · add your recording")
        XCTAssertEqual(words(loop(on: song(), .ear), .kept)[1], "Active listening · Slow Bend · add your recording")
        XCTAssertEqual(words(.item(song()), .kept)[1], "Jack Trader · add your recording")
        XCTAssertEqual(words(loop(on: song(audio: true)), .kept)[1], "Slow Bend")
        XCTAssertEqual(words(loop(on: song()), .preview)[1], "Slow Bend", "before it's added there's nothing to do yet")
    }

    /// The demo song has no file and plays all the same.
    func testTheDemoNeverAsks() {
        let demo = Song.sample()
        XCTAssertEqual(words(.item(demo), .kept)[1], demo.artist)
    }

    // MARK: - How much there is

    func testTheSizeLine() {
        XCTAssertEqual(RoutineSizeLine.text(blocks: 5, minutes: 7), "5 blocks, about 7 minutes")
        XCTAssertEqual(RoutineSizeLine.text(blocks: 5, minutes: 1), "5 blocks, about 1 minute")
        XCTAssertEqual(RoutineSizeLine.text(blocks: 1, minutes: 5), "1 block, about 5 minutes")
        XCTAssertEqual(RoutineSizeLine.text(blocks: 2, minutes: 0), "2 blocks")
        XCTAssertEqual(RoutineSizeLine.short(blocks: 6, minutes: 7), "6 blocks, ~7 min")
        XCTAssertEqual(RoutineSizeLine.short(blocks: 1, minutes: 0), "1 block")
    }
}
