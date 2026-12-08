import XCTest
@testable import Pocket

/// **Each mode gates on what it needs** (ADR 0138), and since ADR 0347 the trainer needs only audio.
///
/// One test — `commandTempo != nil` — was written for the trainer and then inherited by every mode
/// that came after it. That put **ear training** behind a measurement you can only make by playing
/// the passage on your instrument, which is the one thing ear training exists not to require. ADR 0347
/// then took it off the trainer too: an unmeasured loop runs from its own speed, and Start measures it.
///
/// These preconditions fail *silently* in both directions: too strict and a mode that would run is
/// hidden, too loose and a row offers a block that can't play. Neither throws, so they are asserted
/// here rather than eyeballed on the add sheet.
final class LoopModeAccessTests: XCTestCase {

    private func facts(audible: Bool, backing: Bool = false) -> LoopModeAccess.Facts {
        LoopModeAccess.Facts(audioResolves: audible, isBackingTrack: backing)
    }

    private func makeLoop(measured: Bool, source: SongRef.Source? = .localFile,
                          backing: Bool = false) -> Loop {
        let loop = Loop(name: "Chorus lick", start: 0.1, end: 0.2, speed: 0.8, repeats: 3)
        if measured { loop.commandTempo = 0.8 }
        loop.isBackingTrack = backing
        if let source {
            loop.song = Song(title: "Test", duration: 120,
                             ref: SongRef(id: "s1", source: source, bookmark: nil))
        }
        return loop
    }

    // MARK: - The trainer needs a sound, not a measurement (ADR 0347)

    func testTrainerRunsAnyLoopItCanPlay() {
        // The ramp is built around `Loop.command`, which falls back to the loop's own speed until a
        // command tempo is set, so a loop no longer has to be measured before it can be practised.
        XCTAssertTrue(LoopModeAccess.allows(.trainer, makeLoop(measured: false)))
        XCTAssertTrue(LoopModeAccess.allows(.trainer, makeLoop(measured: true)))
    }

    func testTrainerRequiresAudioItCanActuallyPlay() {
        // The ramp time-stretches the loop's audio. A measured loop over Apple Music, or with no song,
        // has none, and the old gate offered it anyway because it read only the tempo.
        XCTAssertFalse(LoopModeAccess.allows(.trainer, facts(audible: false)))
        XCTAssertFalse(LoopModeAccess.allows(.trainer, makeLoop(measured: true, source: .appleMusic)))
        XCTAssertFalse(LoopModeAccess.allows(.trainer, makeLoop(measured: true, source: nil)))
    }

    func testMeasuringALoopChangesNothingItOffers() {
        // The command tempo is a fact about how well a loop is owned, not a key to a mode.
        for backing in [false, true] {
            XCTAssertEqual(LoopModeAccess.modes(for: makeLoop(measured: false, backing: backing)),
                           LoopModeAccess.modes(for: makeLoop(measured: true, backing: backing)))
        }
    }

    // MARK: - Ear training, which is the fix

    func testEarTrainingDoesNotRequireACommandTempo() {
        // The inversion this ADR exists to undo: the mode you can do with no instrument in hand was
        // gated behind having already played the passage on your instrument.
        XCTAssertTrue(LoopModeAccess.allows(.ear, makeLoop(measured: false)))
    }

    func testEarTrainingRequiresAudioItCanActuallyPlay() {
        // If it can be heard it can be sung back — and if it can't, there is nothing to sing back.
        XCTAssertFalse(LoopModeAccess.allows(.ear, facts(audible: false)))
    }

    func testALoopWithNoSongResolvesNoAudio() {
        // Hence `audioResolves` rather than a `song != nil` check: no song means no sound.
        XCTAssertFalse(LoopModeAccess.Facts(makeLoop(measured: true, source: nil)).audioResolves)
        XCTAssertFalse(LoopModeAccess.allows(.ear, makeLoop(measured: true, source: nil)))
    }

    func testAnAppleMusicBackedLoopResolvesNoAudio() {
        // ADR 0001 — catalog audio is browse/metadata only and can't be played back or stretched, the
        // same condition the Songs bucket already applies via `playableSongs`.
        XCTAssertFalse(LoopModeAccess.allows(.ear, makeLoop(measured: true, source: .appleMusic)))
    }

    // MARK: - Improvising, whose precondition is the flag itself (ADR 0135)

    func testImprovisingRequiresTheBackingTrackFlag() {
        // The flag *is* the requirement (ADR 0135 B1). An unflagged loop is perfectly playable and
        // still doesn't qualify: the mode is offered where the player said a bed exists, not
        // wherever audio happens to resolve.
        XCTAssertTrue(LoopModeAccess.allows(.improvise, facts(audible: true, backing: true)))
        XCTAssertFalse(LoopModeAccess.allows(.improvise, facts(audible: true, backing: false)))
    }

    func testImprovisingDoesNotRequireACommandTempo() {
        // A bed is not a measured target (B2). Requiring one would hide exactly the loops a player
        // flags to jam over and never sits down to measure.
        XCTAssertTrue(LoopModeAccess.allows(.improvise, makeLoop(measured: false, backing: true)))
    }

    func testImprovisingStillRequiresAudioItCanActuallyPlay() {
        // The flag is a claim about *suitability*; a claim over audio that doesn't resolve leaves
        // nothing to solo over. Both halves of the precondition, not just the interesting one.
        XCTAssertFalse(LoopModeAccess.allows(.improvise, facts(audible: false, backing: true)))
        XCTAssertFalse(LoopModeAccess.allows(.improvise,
                                             makeLoop(measured: true, source: .appleMusic,
                                                      backing: true)))
    }

    func testTheFlagIsReadOffTheLoop() {
        XCTAssertFalse(LoopModeAccess.Facts(makeLoop(measured: true)).isBackingTrack)
        XCTAssertTrue(LoopModeAccess.Facts(makeLoop(measured: true, backing: true)).isBackingTrack)
    }

    func testTheFlagDoesNotWidenTheOtherTwoModes() {
        // B1's line held in code: the flag drives resurfacing, and must not become a way past the
        // audio the other two modes need.
        let flagged = facts(audible: false, backing: true)
        XCTAssertFalse(LoopModeAccess.allows(.trainer, flagged))
        XCTAssertFalse(LoopModeAccess.allows(.ear, flagged))
    }

    // MARK: - What a row offers

    func testALocalLoopOffersTheTwoUnflaggedModesMeasuredOrNot() {
        XCTAssertEqual(LoopModeAccess.modes(for: makeLoop(measured: true)), [.trainer, .ear])
        // Before ADR 0347 this was `[.ear]`: the loop was in the library only behind Show all loops.
        XCTAssertEqual(LoopModeAccess.modes(for: makeLoop(measured: false)), [.trainer, .ear])
    }

    func testAFlaggedLoopOffersAllThreeMeasuredOrNot() {
        XCTAssertEqual(LoopModeAccess.modes(for: makeLoop(measured: true, backing: true)),
                       [.trainer, .ear, .improvise])
        XCTAssertEqual(LoopModeAccess.modes(for: makeLoop(measured: false, backing: true)),
                       [.trainer, .ear, .improvise])
    }

    func testALoopWithNoSongOffersNothing() {
        XCTAssertTrue(LoopModeAccess.modes(for: makeLoop(measured: false, source: nil)).isEmpty)
        XCTAssertTrue(LoopModeAccess.modes(for: makeLoop(measured: true, source: nil)).isEmpty)
    }

    func testEveryModeIsGatedOnSomething() {
        // Guards the direction that would quietly undo this: a mode added later and left ungated
        // would pass every loop. `allows` is exhaustive over `LoopRunMode` with no `default`, so a
        // new case can't compile without stating its precondition — this asserts the same property
        // for the cases that exist.
        let nothing = facts(audible: false)
        for mode in LoopRunMode.allCases {
            XCTAssertFalse(LoopModeAccess.allows(mode, nothing),
                           "\(mode) admits a loop with no audio")
        }
    }

    // MARK: - Which mode a loop opens in (ADR 0228, 0265, 0267)

    /// The one rule the Journal's captions and Home's Jump back in open a loop by: the mode asked for
    /// while the loop still allows it, else the first it does, else nowhere.
    func testAPreferredModeOpensWhileTheLoopStillAllowsIt() {
        XCTAssertEqual(LoopModeAccess.mode(preferring: .ear, among: [.trainer, .ear]), .ear)
        XCTAssertEqual(LoopModeAccess.mode(preferring: .improvise, among: [.trainer, .ear, .improvise]),
                       .improvise)
    }

    func testALostModeFallsBackToTheFirstAllowed() {
        // Improvise after the backing-track flag came off.
        XCTAssertEqual(LoopModeAccess.mode(preferring: .improvise, among: [.trainer, .ear]), .trainer)
        // A mode list without the trainer, whatever took it away.
        XCTAssertEqual(LoopModeAccess.mode(preferring: .trainer, among: [.ear]), .ear)
    }

    func testNoPreferenceTakesThePrecedenceAndNoModeIsNowhere() {
        XCTAssertEqual(LoopModeAccess.mode(preferring: nil, among: [.ear, .improvise]), .ear)
        XCTAssertNil(LoopModeAccess.mode(preferring: .ear, among: []))
        XCTAssertNil(LoopModeAccess.mode(preferring: nil, among: []))
    }
}
