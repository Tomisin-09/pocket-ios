import SwiftData
import XCTest
@testable import Pocket

/// What the song player hands the two haptics that follow a song (ADR 0441), and when.
@MainActor
final class FeelTheSongTests: XCTestCase {
    private let key = AppSettings.Key.hapticsWhileDragging
    private var kept: Any?

    override func setUp() async throws { kept = UserDefaults.standard.object(forKey: key) }
    override func tearDown() async throws { UserDefaults.standard.set(kept, forKey: key) }

    private func makeModel(downbeat: TimeInterval?) throws -> WaveformPracticeModel {
        let container = try ModelContainer(for: Song.self, Loop.self, Marker.self, JournalEntry.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        let song = Song.sample()
        song.downbeatSeconds = downbeat
        return WaveformPracticeModel(song: song, context: container.mainContext)
    }

    func testBothAreOffUntilTheyAreAskedFor() throws {
        UserDefaults.standard.removeObject(forKey: key)
        XCTAssertFalse(AppSettings.hapticsEachBarDefault)
        let model = try makeModel(downbeat: 0)
        model.beginWaveformTouch()
        XCTAssertNil(model.dragFelt)
    }

    func testTheBarsAreTheGridsAndThereAreNoneWithoutTheOne() throws {
        let model = try makeModel(downbeat: 0)
        XCTAssertEqual(model.barLines, model.beatGrid.filter(\.isDownbeat).map(\.fraction))
        XCTAssertFalse(model.barLines.isEmpty)
        XCTAssertEqual(try makeModel(downbeat: nil).barLines, [])
    }

    /// From the moment it goes round, and not once it's saved: a loop just marked out wasn't felt where it starts.
    func testALoopOnlyMarkedOutHasAStartToFeel() throws {
        let model = try makeModel(downbeat: 0)
        XCTAssertNil(model.roundStart)
        model.engine.setLoop(start: model.duration / 4, end: model.duration / 2)
        XCTAssertNil(model.activeLoop)
        XCTAssertEqual(try XCTUnwrap(model.roundStart), 0.25, accuracy: 1e-9)
    }

    func testADragFeelsTheMarkersAndTheLoopsAndLastsAsLongAsTheTouch() throws {
        UserDefaults.standard.set(true, forKey: key)
        let model = try makeModel(downbeat: 0)
        model.beginWaveformTouch()
        XCTAssertEqual(model.dragFelt?.detents.landmarks, model.landmarkCandidates().sorted())
        model.scrub(to: 0.4)
        XCTAssertEqual(model.dragFelt?.last, 0.4)
        model.endWaveformTouch()
        XCTAssertNil(model.dragFelt)
    }

    /// The minimap is the whole song, where bars are closer together than a finger can tell.
    func testTheMinimapHasTheLandmarksAlone() throws {
        UserDefaults.standard.set(true, forKey: key)
        let model = try makeModel(downbeat: 0)
        model.scrubMinimap(to: 0.4)
        XCTAssertEqual(model.dragFelt?.detents.lines, [])
        XCTAssertEqual(model.dragFelt?.detents.landmarks.isEmpty, false)
    }
}
