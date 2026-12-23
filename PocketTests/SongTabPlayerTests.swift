import XCTest
@testable import Pocket

/// What the song's tab beside an iPad's player does to that player (ADR 0386 D3, D4): a tap on a line goes there,
/// and no tap loses a loop that isn't saved.
@MainActor
final class SongTabPlayerTests: SongTabTestCase {

    /// A song's player with 100 s of silence in it, and one loop armed from 20 to 40 s.
    private func playerInALoop() async throws -> (model: WaveformPracticeModel, follow: SongTabFollow) {
        let riff = loop("Riff", 0.2, 0.4, notes: [22, 30])
        let model = try model(song([riff]))
        try await model.engine.load(url: try silence(seconds: 100))
        model.activeLoopID = riff.uid
        model.applyActiveLoopToEngine()
        return (model, SongTabFollow(model.songTab))
    }

    func testATapInTheLoopKeepsIt() async throws {
        let (model, follow) = try await playerInALoop()
        model.jump(to: .row(32), in: follow)
        XCTAssertEqual(model.engine.currentTime, 32, accuracy: 0.01)
        XCTAssertNotNil(model.activeLoopID)
        XCTAssertFalse(model.engine.isPlaying, "a tap goes there; it doesn't start the song")
        model.jump(to: .row(16), in: follow)
        XCTAssertEqual(model.engine.currentTime, 20, accuracy: 0.01, "the loop's own start, on the line it's in")
        XCTAssertNotNil(model.loopedStretch)
    }

    func testATapOutsideTheLoopLetsItGo() async throws {
        let (model, follow) = try await playerInALoop()
        model.jump(to: .row(72), in: follow)
        XCTAssertEqual(model.engine.currentTime, 72, accuracy: 0.01)
        XCTAssertNil(model.activeLoopID)
        XCTAssertNil(model.loopedStretch, "or the song would only be sent back to the loop")
    }

    /// A span being made isn't saved, so letting it go would lose it.
    func testATapNeverLetsAnUnsavedLoopGo() async throws {
        let (model, follow) = try await playerInALoop()
        model.clearActiveLoop()
        model.abSpan = .set(start: 0.2, end: 0.4)
        model.engine.setLoop(start: 20, end: 40)
        model.jump(to: .row(72), in: follow)
        XCTAssertEqual(model.abSpan, .set(start: 0.2, end: 0.4))
        XCTAssertNotNil(model.loopedStretch)
    }

    /// A saved loop being resized is still the armed one, and its new edges aren't saved either.
    func testATapNeverLetsALoopBeingResizedGo() async throws {
        let (model, follow) = try await playerInALoop()
        model.liftActiveLoopToSpan()
        model.moveABHandle(.end, 0.5)
        model.jump(to: .row(72), in: follow)
        XCTAssertEqual(model.abSpan, .set(start: 0.2, end: 0.5))
        XCTAssertNotNil(model.activeLoopID)
        XCTAssertNotNil(model.loopedStretch)
    }

    /// *Active listening* plays the loop itself, so the song's own player stops first.
    func testActiveListeningOpensOnTheLoopAndQuietensThePlayer() async throws {
        let (model, _) = try await playerInALoop()
        let riff = try XCTUnwrap(model.activeLoop)
        model.engine.play()
        XCTAssertTrue(model.engine.isPlaying)
        model.listen(to: riff)
        XCTAssertFalse(model.engine.isPlaying)
        XCTAssertEqual(model.listeningTo?.value.uid, riff.uid)
        model.engine.stop()
    }
}
