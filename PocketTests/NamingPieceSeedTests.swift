import XCTest
@testable import Pocket

/// The seed `NameTheNotesUITests` opens *Name the notes* on (ADR 0235, build order 4). The launch rule is
/// what keeps the rest of the suite clean: an ordinary test launch must take the seeded song back out.
final class NamingPieceSeedTests: XCTestCase {

    private let uiTesting = UITestHooks.launchArgument
    private let seed = UITestHooks.namingPieceArgument

    func testTheNamingTestAsksForItByName() {
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, seed]), .seed)
        XCTAssertEqual(NamingPieceSeed.action(for: ["/path/to/Pocket.app", seed, "-seedHistory", uiTesting]), .seed)
    }

    /// *Watch it on the neck* (ADR 0254) asks for the same song with its notes placed, and gets that even
    /// alongside the naming argument.
    func testTheWatchTestAsksForItPlaced() {
        let watch = UITestHooks.watchPieceArgument
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, watch]), .seedFretted)
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, seed, watch]), .seedFretted)
        XCTAssertEqual(NamingPieceSeed.action(for: [watch]), NamingPieceSeed.Action.none)
    }

    /// The case the removal is for: every other UI test, and the shoot, clean up after a naming run.
    func testEveryOtherTestLaunchTakesItOut() {
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting]), .remove)
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, "-seedScreenshots", "-seedHistory",
                                                    UITestHooks.shotHourArgument, "9"]), .remove)
    }

    /// A test that closes the app and opens it again asks for the song as it left it, whatever else it asks for.
    func testAReopenedAppFindsTheSongAsItWas() {
        let keep = UITestHooks.keepSeededSongArgument
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, keep]), NamingPieceSeed.Action.none)
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, seed, keep]), NamingPieceSeed.Action.none)
    }

    /// A player's launch touches nothing, and a stray argument without `-uiTesting` can't seed a song.
    func testAPlayersLaunchLeavesTheStoreAlone() {
        XCTAssertEqual(NamingPieceSeed.action(for: []), NamingPieceSeed.Action.none)
        XCTAssertEqual(NamingPieceSeed.action(for: [seed]), NamingPieceSeed.Action.none)
    }

    /// The resized-loop tests (ADR 0376) ask for the same song with its piece counted over half the loop, or
    /// with notes past its end.
    func testTheResizedLoopTestsAskForTheirPieces() {
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, UITestHooks.grownLoopArgument]), .seedGrown)
        XCTAssertEqual(NamingPieceSeed.action(for: [uiTesting, UITestHooks.overhangArgument]), .seedOverhang)
        XCTAssertEqual(NamingPieceSeed.action(for: [UITestHooks.grownLoopArgument]), NamingPieceSeed.Action.none)
    }

    func testTheGrownPieceIsTheFirstHalfAndTheOverhangTwoMore() throws {
        let piece = NamingPieceSeed.piece(duration: 30, start: 0.29, end: 0.47)
        let loop = 8.7...14.1
        let grown = NamingPieceSeed.resized(piece, for: .seedGrown)
        XCTAssertEqual(grown.count, 3)
        let part = try XCTUnwrap(PieceFit(taps: grown.taps.map(\.seconds), span: grown.span, loop: loop, tempo: 76)
            .newParts.first)
        XCTAssertEqual(part.side, .end)
        XCTAssertEqual(part.length, 2.7, accuracy: 1e-6, "half the loop to count")

        let overhang = NamingPieceSeed.resized(piece, for: .seedOverhang)
        let fit = PieceFit(taps: overhang.taps.map(\.seconds), span: overhang.span, loop: loop, tempo: 76)
        XCTAssertEqual(fit.after.count, 2)
        XCTAssertTrue(fit.newParts.isEmpty)
        XCTAssertEqual(NamingPieceSeed.resized(piece, for: .seed), piece)
    }

    func testThePieceIsSixUnnamedNotesInsideTheLoop() {
        let piece = NamingPieceSeed.piece(duration: 30, start: 0.29, end: 0.47)
        XCTAssertEqual(piece.count, NamingPieceSeed.noteCount)
        XCTAssertTrue(piece.labels.allSatisfy { $0 == nil })
        XCTAssertTrue(piece.taps.allSatisfy { (8.7...14.1).contains($0.seconds) }, "\(piece.taps.map(\.seconds))")
        XCTAssertEqual(piece.taps.map(\.seconds), piece.taps.map(\.seconds).sorted())
        XCTAssertNotNil(piece.changedAt, "dated, as a saved piece is (ADR 0229)")
        XCTAssertEqual(piece.openMidi, Instrument.guitar.standardTuning.engineOpenMidi,
                       "standard guitar, whatever the tuner says, so the test's frets read the same every run")
    }

    /// Every note on the neck, so every door shows and the sheet says "6 on the neck"; the same taps as the
    /// unnamed piece, so the loop plays them in the same places.
    func testThePlacedPieceIsTheSameTapsAllOnTheNeck() {
        let placed = NamingPieceSeed.piece(duration: 30, start: 0.29, end: 0.47, placed: true)
        let unnamed = NamingPieceSeed.piece(duration: 30, start: 0.29, end: 0.47)
        XCTAssertEqual(placed.taps.map(\.seconds), unnamed.taps.map(\.seconds))
        XCTAssertEqual(placed.labels.compactMap { $0 }, NamingPieceSeed.placedLabels)
        XCTAssertTrue(placed.labels.allSatisfy { $0?.isOnTheNeck == true })
        XCTAssertEqual(NamingPieceSeed.placedLabels.count, NamingPieceSeed.noteCount)
        XCTAssertEqual(PieceNeck.spots(of: placed.labels).count, 4, "G5 G7 B5 B8: two of the six are repeats")
    }
}
