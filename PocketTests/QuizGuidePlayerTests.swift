import XCTest
@testable import Pocket

/// **What a guide plays, and when it takes the sound** (ADR 0418 D2, D3). A guide that's only read leaves the player's
/// music alone, one opened from an answer plays through the round's guitar and gives it back as it was, and what lights
/// is what's heard. These start a real engine, as `QuizGuitarRestTests` do.
@MainActor
final class QuizGuidePlayerTests: XCTestCase {

    private let note = GuitarPhrase.note(NeckSpot(string: 5, fret: 3))
    /// Lights for three seconds, each for a quarter of one: a test that has to catch one can be held up for longer than a
    /// single light lasts, and one that waits for the next hasn't long to wait.
    private let manySteps = (0..<12).map { Double($0) / 4 }
    private lazy var ofItsOwn = QuizGuidePlayer()
    private lazy var rounds = QuizGuitar()

    override func tearDown() async throws {
        AudioPlumbing.refusesSound = false
        ofItsOwn.rest()
        rounds.close()
        try await letItStop()       // or the next test counts this one's hold on the sound
    }

    private func letItStop() async throws { try await Task.sleep(for: .seconds(QuizGuitar.closeDelay * 2)) }

    private func openTheRounds() async throws {
        for _ in 0..<5 where rounds.state != .ready { await rounds.open() }
        try XCTSkipUnless(rounds.state == .ready, "this machine starts no sound")
    }

    /// Wait for `condition`, as long as a busy machine can need to load the notes and start.
    private func waits(for condition: () -> Bool) async throws -> Bool {
        for _ in 0..<2_000 {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    /// What lights, in order, from now until nothing has been lit for half a second. A light that never goes out ends the
    /// wait too, so it fails its test and holds up no other.
    private func lights(of player: QuizGuidePlayer) async throws -> [Int?] {
        var seen: [Int?] = [], quiet = 0
        guard try await waits(for: { player.lit != nil }) else { return [] }
        for _ in 0..<2_000 {
            if seen.last != .some(player.lit) { seen.append(player.lit) }
            quiet = player.lit == nil ? quiet + 1 : 0
            if quiet == 100 { break }
            try await Task.sleep(for: .milliseconds(5))
        }
        return seen
    }

    func testAGuideThatsOnlyReadNeverTakesTheSound() async throws {
        let holders = AudioPlumbing.sessionHolders
        let player = ofItsOwn
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "opening it stopped the player's music")

        player.play(note)
        let took = try await waits { AudioPlumbing.sessionHolders == holders + 1 }
        XCTAssertTrue(took, "nothing opened its guitar")
        player.rest()
        try await letItStop()
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "it kept the sound for a guide that's gone")
    }

    func testEachStepLightsInItsTurnAndThenNoneDoes() async throws {
        try await openTheRounds()
        let player = QuizGuidePlayer(borrowing: rounds)
        player.play(note, steps: [0, 0.6, 1.2], last: 0.6)
        XCTAssertNil(player.lit, "nothing has been heard yet")
        let seen = try await lights(of: player)
        XCTAssertEqual(seen, [0, 1, 2, nil])
    }

    /// Something else tapped, the last thing's lights go out at once and don't come back.
    func testWhatsPlayedNextTakesTheLight() async throws {
        try await openTheRounds()
        let player = QuizGuidePlayer(borrowing: rounds)
        player.play(note, steps: manySteps, last: 0.25)
        let first = try await waits { player.lit != nil }
        XCTAssertTrue(first)
        player.play(note)
        XCTAssertNil(player.lit)
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(player.lit, "the first one's next step lit over the second")
    }

    /// Closing a guide opened from an answer stops what it was playing, and the round's guitar is as ready as it was.
    func testARoundsGuitarIsStoppedNotRested() async throws {
        try await openTheRounds()
        let player = QuizGuidePlayer(borrowing: rounds)
        player.play(note, steps: manySteps, last: 0.25)
        let first = try await waits { player.lit != nil }
        XCTAssertTrue(first)
        player.rest()
        XCTAssertNil(player.lit)
        try await letItStop()
        XCTAssertNil(player.lit)
        XCTAssertEqual(rounds.state, .ready)
        XCTAssertTrue(rounds.engine.isRunning, "the round's next question would have to start it again")
    }

    /// Which scale?'s organ comes in with its scale, and goes with a stop, or with the next thing that has none.
    func testTheOrganComesAndGoesWithWhatItsUnder() async throws {
        try await openTheRounds()
        let scale = QuizSound.scaleOverADrone(.dorian, root: 9), seconds = try XCTUnwrap(scale.drone).seconds
        func held() -> [DroneSchedule.Fades] { rounds.organFeed.schedule?.layers.map(\.fades) ?? [] }
        for stops in [true, false] {
            let heard = await rounds.heard(rounds.play(scale))
            XCTAssertNotNil(heard)
            let organ = try XCTUnwrap(held().last, "the scale has no organ under it")
            XCTAssertEqual(Double(organ.outStart - organ.inStart) / 44_100, seconds, accuracy: 0.001)
            if stops { rounds.stop() } else { _ = await rounds.heard(rounds.play(note)) }
            let quick = Int64(DroneSchedule.exitSeconds * 44_100)
            XCTAssertTrue(held().allSatisfy { $0.outFrames <= quick }, stops ? "a stop left it" : "a note left it")
        }
    }

    /// Left just as a scale ends, with its organ on the way out: the engine used to stop halfway through the fade.
    func testAGuideLeftAsItsOrganFadesLetsItFinish() async throws {
        try await openTheRounds()
        rounds.play(note.over(drone: 9, for: 0.5))
        func fades() -> DroneSchedule.Fades? { rounds.organFeed.schedule?.layers.last?.fades }
        func played() -> Int64 { rounds.organ.renderer.withShared { $0.renderedThrough } ?? 0 }
        let isFading = try await waits { played() >= (fades()?.outStart ?? .max) }
        XCTAssertTrue(isFading, "the organ never ends")
        let end = try XCTUnwrap(fades()).end
        rounds.rest()
        let hasStopped = try await waits { !self.rounds.engine.isRunning }
        XCTAssertTrue(hasStopped, "it holds on to the sound")
        // To the last hundredth of a second, which is 60 dB down.
        XCTAssertGreaterThanOrEqual(played(), end - 441, "the organ was cut off")
    }

    /// A call takes the sound and says nothing to the guide, whose lights have to stop with it.
    func testNothingLightsOnceItsGuitarHasStopped() async throws {
        try await openTheRounds()
        let player = QuizGuidePlayer(borrowing: rounds)
        player.play(note, steps: manySteps, last: 0.25)
        let first = try await waits { player.lit != nil }
        XCTAssertTrue(first)
        let lit = player.lit
        rounds.rest()
        let after = try await lights(of: player)
        XCTAssertEqual(after, [lit, nil], "it went on lighting what nobody could hear")
    }
}
