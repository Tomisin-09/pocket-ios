import SwiftData
import XCTest
@testable import Pocket

/// What an Undo in the song player says it does, for VoiceOver (`UndoToastView.hint`): after a delete it restores
/// what was deleted, and after anything else it says what goes back. They all said the delete's words once.
///
/// `@Model`s are used uninserted, as in `DownbeatCorrectionTests`, and never saved.
@MainActor
final class UndoToastTests: XCTestCase {

    private func makeModel() throws -> WaveformPracticeModel {
        let container = try ModelContainer(for: Song.self, Loop.self, Marker.self, JournalEntry.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        return WaveformPracticeModel(song: Song.sample(), context: container.mainContext)
    }

    /// The message as well as the hint, so a toast left from the step before can't pass for this one.
    private func expect(_ message: String, _ hint: String, in model: WaveformPracticeModel, line: UInt = #line) {
        XCTAssertEqual(model.undoToast?.message, message, line: line)
        XCTAssertEqual(model.undoToast?.hint, hint, line: line)
    }

    func testADeleteSaysItRestoresWhatWasDeleted() throws {
        let withLoops = try makeModel()
        withLoops.deleteLoop(try XCTUnwrap(withLoops.loops.first))
        expect("Deleted Verse riff", "Restores the deleted item", in: withLoops)

        let withMarkers = try makeModel()
        withMarkers.deleteMarker(try XCTUnwrap(withMarkers.markers.first))
        expect("Deleted Intro turnaround", "Restores the deleted item", in: withMarkers)
    }

    func testSettingACommandSaysTheCommandGoesBack() throws {
        let model = try makeModel()
        model.setCommand(of: try XCTUnwrap(model.loops.first), toPercent: 90)
        expect("Command set to 90%", "Puts the command back as it was", in: model)
    }

    func testANewTempoSaysTheOldOneGoesBack() throws {
        let model = try makeModel()
        let taps: [TimeInterval] = [2.0, 2.5, 3.0, 3.5, 4.0, 4.5]
        model.commitBeatMap(taps: taps, onsets: nil)
        expect("Using 6 beats", "Puts the tempo back as it was", in: model)
        model.clearBeatMap()
        expect("Back to one tempo", "Puts the tempo back as it was", in: model)

        model.commitBeatMap(taps: taps, onsets: nil)
        expect("Using 6 beats", "Puts the tempo back as it was", in: model)
        model.commitTempo(bpm: 100, downbeat: nil)      // a typed tempo replaces the beats, and offers Undo as well
        expect("Back to one tempo", "Puts the tempo back as it was", in: model)
    }

    func testClearingCorrectionsSaysTheyGoBack() throws {
        let model = try makeModel()
        model.song.downbeatSeconds = 2
        model.song.extraDownbeatSeconds = [10, 20]
        model.clearDownbeatCorrections()
        expect("Cleared 2 corrections", "Puts back what was cleared", in: model)
    }
}
