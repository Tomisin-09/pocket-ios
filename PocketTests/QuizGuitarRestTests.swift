import AVFoundation
import XCTest
@testable import Pocket

/// **A round's guitar stops, and starts again when it's asked for** (ADR 0404). A running engine keeps Red Moon running
/// behind a locked phone, and one that starts by itself stops the music the player has put on. So it rests when Red Moon
/// leaves the screen, or a call takes the sound, and the next note opens it.
///
/// These start a real engine, and `AudioPlumbing.refusesSound` stands in for a call that won't let one start. What a real
/// call does is the phone pass's.
@MainActor
final class QuizGuitarRestTests: XCTestCase {

    private let note = GuitarPhrase.note(NeckSpot(string: 5, fret: 3))
    private lazy var guitar = QuizGuitar()

    override func tearDown() async throws {
        AudioPlumbing.refusesSound = false
        guitar.close()
        try await letItStop()       // or the next test counts this one's hold on the sound
    }

    /// Open and running. The guitar gives its engine a second to make a sound, and a busy machine can need longer.
    private func open() async throws {
        for _ in 0..<5 where guitar.state != .ready { await guitar.open() }
        try XCTSkipUnless(guitar.state == .ready, "this machine starts no sound")
    }

    private func isHeard() async -> Bool {
        var heard: QuizGuitar.Heard?
        for _ in 0..<5 where heard == nil { heard = await guitar.heard(guitar.play(note)) }
        return heard != nil
    }

    /// Long enough for a guitar that's been let go of to stop its engine.
    private func letItStop() async throws { try await Task.sleep(for: .seconds(QuizGuitar.closeDelay * 2)) }

    func testAtRestItGivesTheSoundBackAndTheNextNoteOpensIt() async throws {
        let holders = AudioPlumbing.sessionHolders
        try await open()
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders + 1)
        guitar.rest()
        try await letItStop()
        XCTAssertEqual(guitar.state, .resting)
        XCTAssertFalse(guitar.engine.isRunning, "it keeps Red Moon running behind a locked phone")
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "it kept the sound for a screen that isn't there")

        let heard = await isHeard()
        XCTAssertTrue(heard)
        XCTAssertEqual(guitar.state, .ready)
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders + 1)
    }

    /// A note asked for at once, before it has stopped, isn't cut off by the stop that was coming.
    func testANoteAskedForAsItRestsIsHeard() async throws {
        try await open()
        guitar.rest()
        let heard = await isHeard()
        XCTAssertTrue(heard)
        try await letItStop()
        XCTAssertEqual(guitar.state, .ready)
        XCTAssertTrue(guitar.engine.isRunning)
    }

    func testACallRestsAnOpenGuitarAndLeavesAClosedOneClosed() async throws {
        try await open()
        try await beginACall()
        XCTAssertEqual(guitar.state, .resting)
        guitar.close()
        XCTAssertEqual(guitar.state, .closed)
        try await beginACall()
        XCTAssertEqual(guitar.state, .closed)
        guitar.play(note)
        XCTAssertEqual(guitar.state, .closed, "a round that's over opened the guitar")
    }

    /// Left while its notes were loading: it stays as it was left, and opens for whoever comes back.
    func testLeftAsItOpensItRests() async throws {
        let opening = Task { await guitar.open() }
        while guitar.state != .opening { await Task.yield() }
        guitar.rest()
        await opening.value
        XCTAssertEqual(guitar.state, .resting)
        let heard = await isHeard()
        XCTAssertTrue(heard)
    }

    /// A round opened during a call has no guitar, and used to stay silent to its end.
    func testRefusedItTriesAgainWithTheNextNote() async throws {
        AudioPlumbing.refusesSound = true
        await guitar.open()
        XCTAssertEqual(guitar.state, .failed)
        let refused = await guitar.heard(guitar.play(note))
        XCTAssertNil(refused)
        XCTAssertEqual(guitar.state, .failed, "it tried, and there's still a call")

        AudioPlumbing.refusesSound = false
        let heard = await isHeard()
        XCTAssertTrue(heard)
        XCTAssertEqual(guitar.state, .ready)
    }

    /// By the time it can play, another question may be asked.
    func testANoteThatWasRefusedDoesntPlayLater() async throws {
        AudioPlumbing.refusesSound = true
        await guitar.open()
        _ = await guitar.heard(guitar.play(note))

        AudioPlumbing.refusesSound = false
        try await open()
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertNil(guitar.heard)
    }

    /// Closed as it was starting again after a call, it stays closed and gives the sound back.
    func testClosedAsItStartsAgainItStaysClosed() async throws {
        let holders = AudioPlumbing.sessionHolders
        try await open()
        guitar.engine.stop()        // as a call does
        AudioPlumbing.refusesSound = true
        guitar.play(note)
        guitar.close()
        try await letItStop()
        XCTAssertEqual(guitar.state, .closed)
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "it kept the sound for a round that's over")
    }

    /// A screen that's gone before its guitar could begin to open. Its close came first, so nothing would close it after.
    func testAScreenThatCameAndWentNeverOpensIt() async throws {
        let holders = AudioPlumbing.sessionHolders
        let opening = Task { await guitar.open() }
        opening.cancel()
        guitar.close()
        await opening.value
        XCTAssertEqual(guitar.state, .closed)
        XCTAssertFalse(guitar.engine.isRunning)
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "it took the sound for a screen that's gone")
    }

    /// The guitar hears of it on the main queue, which can be after `post` returns.
    private func beginACall() async throws {
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification,
                                        object: AVAudioSession.sharedInstance(),
                                        userInfo: [AVAudioSessionInterruptionTypeKey:
                                            AVAudioSession.InterruptionType.began.rawValue])
        try await Task.sleep(for: .milliseconds(100))
    }
}
