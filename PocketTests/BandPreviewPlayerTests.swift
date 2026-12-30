import XCTest
@testable import Pocket

/// **What the Groove and Chords pages play before Start, on a real engine** (ADR 0430 D4): it ends by itself, it leaves the
/// metronome and the lock screen as they were, and it gives way to the metronome. The checks that need the click to be
/// heard are skipped, not failed, on a host whose audio output never renders.
@MainActor
final class BandPreviewPlayerTests: XCTestCase {

    private let metronome = StandaloneMetronomeEngine()
    private let previews = BandPreviewPlayer()

    override func tearDown() async throws {
        previews.stop()
        metronome.stop()
    }

    private func settle(_ seconds: Double = 6, until done: @MainActor () -> Bool) async throws {
        for _ in 0..<Int(seconds / 0.01) where !done() { try await Task.sleep(for: .milliseconds(10)) }
    }

    /// Wait for the first beat to be heard, or skip.
    private func waitForSound() async throws -> StandaloneMetronomeEngine {
        try await settle(until: { (self.previews.engine?.currentBeat ?? -1) >= 0 })
        let engine = try XCTUnwrap(previews.engine)
        guard engine.currentBeat >= 0 else { throw XCTSkip("this host's audio output doesn't render") }
        return engine
    }

    private var fast: ClickFeel { ClickFeel(signature: .forStored(beats: 3, noteValue: 4, accentBeats: [0])) }

    private func loop(_ letters: [Int], sound: ChordSound = .keys) -> ChordLoop {
        var loop = ChordLoop(chords: letters.map { LoopChord(letter: $0) }, key: 0, rhythm: .onOne)
        loop.sound = sound
        return loop
    }

    // MARK: - Nothing until it's asked for

    func testItHasNoEngineUntilAPageGetsReadyOrSomethingIsTapped() async throws {
        XCTAssertNil(previews.engine)
        previews.stop()
        previews.hear(nil, under: metronome)
        XCTAssertNil(previews.engine, "stopping nothing made one")
        previews.getReady(.drums)
        let engine = try XCTUnwrap(previews.engine)
        try await settle { engine.groove?.isLoaded == true }
        XCTAssertEqual(engine.groove?.isLoaded, true, "the first tap would wait for the drums")
        XCTAssertEqual(engine.transport, .stopped)
        previews.getReady(.chords(.guitar))
        try await settle { engine.chords?.isLoaded == true }
        XCTAssertEqual(engine.chords?.loaded, [.guitar])
        XCTAssertEqual(engine.groove?.isLoaded, true, "a rhythm can be heard with them")
        previews.getReady(.drums)
        XCTAssertEqual(engine.chords?.loaded, [], "the chords' notes are let go with their page")
        XCTAssertTrue(previews.engine === engine)
    }

    // MARK: - A groove

    /// Two bars of three at 158 are 2.3 seconds. It plays each bar's hits and none of a third bar's.
    func testAGrooveEndsByItselfAfterTwoBars() async throws {
        let waltz = DrumGroove.Name("jazz_waltz")
        let preview = try XCTUnwrap(BandPreview.groove(waltz, in: fast))
        previews.hear(preview, under: metronome)
        XCTAssertEqual(previews.subject, .groove(waltz), "its tile answers at once")
        let engine = try await waitForSound()
        XCTAssertEqual(engine.bpm, 158)
        XCTAssertTrue(engine.clickMuted, "the drums alone")
        var starts: Set<Int64> = []
        let begun = ContinuousClock.now
        while previews.subject != nil, .now - begun < .seconds(6) {
            engine.scheduler.updateDrums { schedule, _ in starts.formUnion(schedule.hits.map(\.start)) }
            try await Task.sleep(for: .milliseconds(30))
        }
        XCTAssertNil(previews.subject, "it never ended")
        let took = begun.duration(to: .now)
        XCTAssertTrue((.seconds(1.8)...(.seconds(3))).contains(took), "two bars took \(took)")
        XCTAssertEqual(starts.count, Set(groove(waltz).hits.map { "\($0.bar) \($0.beat) \($0.place)" }).count,
                       "every hit of its two bars, and no more")
        XCTAssertTrue(engine.isPlaying, "its cymbals ring on")
        try await settle { engine.transport == .stopped }
        XCTAssertEqual(engine.transport, .stopped, "and then its engine rests")
    }

    private func groove(_ name: DrumGroove.Name) -> DrumGroove { .named(name) }

    /// Rock's fill, in its second bar: a bar of the groove goes first.
    func testAFillIsHeardInTheSecondBar() async throws {
        previews.hear(.groove(.rock, fill: true, in: ClickFeel()), under: metronome)
        let engine = try await waitForSound()
        var second: Set<DrumSound> = []
        for _ in 0..<300 where previews.subject != nil {
            engine.scheduler.updateDrums { schedule, _ in
                guard let first = schedule.hits.map(\.start).min() else { return }
                let bar = Int64(4 * 0.6 * schedule.sampleRate) - 100
                second.formUnion(schedule.hits.filter { $0.start >= first + bar }.map(\.sound))
            }
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(second, Set(groove(.rock).fill.map(\.sound)))
    }

    func testANewTapStopsTheLastAndASecondOnItStopsIt() async throws {
        previews.hear(.groove(.rock, in: ClickFeel()), under: metronome)
        let engine = try await waitForSound()
        previews.hear(.groove(.jazz, in: ClickFeel()), under: metronome)
        XCTAssertEqual(previews.subject, .groove(.jazz))
        try await settle { engine.isPlaying && engine.groove?.settings.groove == .jazz && engine.currentBeat >= 0 }
        XCTAssertEqual(engine.groove?.settings.groove, .jazz)
        XCTAssertTrue(engine.isPlaying)
        previews.hear(nil, under: metronome)
        XCTAssertNil(previews.subject)
        XCTAssertEqual(engine.transport, .stopped)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(engine.transport, .stopped, "the one that was stopped came back")
    }

    // MARK: - Chords

    /// Two bars, a chord each, then the empty bar that damps them. The bars light in turn.
    func testTheLoopIsHeardOnceAndLightsItsBars() async throws {
        previews.hear(.loop(loop([0, 3]), in: fast, bpm: 240), under: metronome)
        XCTAssertEqual(previews.subject, .loop)
        let engine = try await waitForSound()
        var lit: [Int?] = []
        var strikes: Set<Int64> = [], open = 0
        while previews.subject != nil {
            if lit.last != previews.bar { lit.append(previews.bar) }
            engine.scheduler.updateChords { schedule, _ in
                strikes.formUnion(schedule.notes.map(\.start))
                open = schedule.notes.filter { $0.end == .max }.count
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(lit.compactMap { $0 }, [0, 1])
        XCTAssertEqual(strikes.count, 2)
        XCTAssertEqual(open, 0, "the last chord is damped as the next bar would begin")
        XCTAssertNil(previews.bar)
    }

    /// Four bars of three at 158 are 4.6 seconds. The drums play those and no more, while the chords have a beat more to
    /// end on (ADR 0431 D6). By itself again, the rhythm has no drums.
    func testARhythmIsHeardWithItsGrooveAndTheyEndTogether() async throws {
        previews.getReady(.chords(.keys))
        try await settle { self.previews.engine?.groove?.isLoaded == true }
        XCTAssertEqual(previews.engine?.groove?.isLoaded, true, "the first tap on With would wait for the drums")
        let waltz = groove(DrumGroove.Name("jazz_waltz"))
        previews.hear(.rhythm(of: loop([0, 3]), with: waltz, in: fast), under: metronome)
        XCTAssertEqual(previews.subject, .rhythmWithDrums)
        let engine = try await waitForSound()
        XCTAssertEqual(engine.bpm, 158)
        var hits: Set<Int64> = [], strikes: Set<Int64> = [], open = 0
        while previews.subject != nil {
            engine.scheduler.updateDrums { schedule, _ in hits.formUnion(schedule.hits.map(\.start)) }
            engine.scheduler.updateChords { schedule, _ in
                strikes.formUnion(schedule.notes.map(\.start))
                open = schedule.notes.filter { $0.end == .max }.count
            }
            try await Task.sleep(for: .milliseconds(20))
        }
        let twoBars = Set(waltz.hits.map { "\($0.bar) \($0.beat) \($0.place)" }).count
        XCTAssertEqual(hits.count, twoBars * 4 / waltz.bars, "every hit of four bars, and no more")
        XCTAssertEqual(strikes.count, 4, "a chord a bar")
        XCTAssertTrue(strikes.isSubset(of: hits), "on the drums' own downbeats")
        XCTAssertEqual(open, 0, "the last chord is damped as the next bar would begin")

        previews.hear(.rhythm(of: loop([0, 3]), in: fast, bpm: 240), under: metronome)
        try await settle { engine.isPlaying && engine.bpm == 240 && engine.currentBeat >= 2 }
        XCTAssertEqual(previews.subject, .rhythm)
        engine.scheduler.updateDrums { schedule, _ in XCTAssertTrue(schedule.hits.isEmpty, "the drums came too") }
        XCTAssertEqual(engine.groove?.isLoaded, true, "and are there for the next tap")
    }

    /// From the keys to the guitar and back: each is heard, whichever sound was loaded.
    func testAChangeOfSoundIsHeard() async throws {
        previews.getReady(.chords(.keys))
        for sound in [ChordSound.guitar, .keys] {
            previews.hear(.bar(0, of: loop([0], sound: sound), in: fast), under: metronome)
            let engine = try await waitForSound()
            var notes = 0
            for _ in 0..<100 where notes == 0 {
                engine.scheduler.updateChords { schedule, _ in notes = schedule.notes.count }
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTAssertGreaterThan(notes, 0, sound.label)
            XCTAssertEqual(engine.chords?.loaded, [sound])
            previews.stop()
        }
    }

    // MARK: - The metronome, and the lock screen

    func testItGivesWayToTheMetronome() async throws {
        metronome.start()
        try XCTSkipUnless(metronome.isPlaying, "this host has no sound to start")
        previews.hear(.groove(.rock, in: ClickFeel()), under: metronome)
        XCTAssertNil(previews.subject)
        XCTAssertNil(previews.engine, "the metronome is what's heard")
        XCTAssertTrue(metronome.isPlaying)
    }

    /// A paused metronome keeps its place on the lock screen, its tempo and its time.
    func testAPausedMetronomeIsLeftAsItWas() async throws {
        metronome.nameOnLockScreen("Spider Walk")
        metronome.setBPM(72)
        metronome.start()
        try XCTSkipUnless(metronome.isPlaying, "this host has no sound to start")
        metronome.pause()
        let elapsed = metronome.elapsed
        previews.hear(.groove(.rock, in: ClickFeel()), under: metronome)
        let engine = try await waitForSound()
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Spider Walk")
        previews.stop()
        XCTAssertEqual(engine.transport, .stopped)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Spider Walk", "stopping it cleared the lock screen")
        XCTAssertEqual(metronome.transport, .paused)
        XCTAssertEqual(metronome.bpm, 72)
        XCTAssertEqual(metronome.elapsed, elapsed)
    }
}
