import XCTest
@testable import Pocket

/// The bar the chord card shows (ADR 0363 D8): the chords' downbeats as they are **heard**, not as the fill
/// plans them, through the cases that move the loop. A click and its chords at 48 kHz and 120 BPM, filled
/// every 10 ms as the scheduler fills them: beat 0 at frame 2 880, a 4/4 bar every 96 000 frames.
final class HeardChordBarTests: XCTestCase {

    private let rate = 48_000.0
    private let aMajor = LoopChord(letter: 5)
    private let eMajor = LoopChord(letter: 2)
    private let cMajor = LoopChord(letter: 0)
    private let gMajor = LoopChord(letter: 4)

    private func loop(_ bars: [LoopChord?]) -> ChordLoop { ChordLoop(chords: bars, key: 9, rhythm: .onOne) }

    /// A play stretch: the timeline and the chords, filled every 480 frames up to a render head.
    private struct Play {
        var timeline: MetronomeTimeline
        var chords: ChordSchedule
        var render: Int64 = 0

        /// Fill up to `end`, `horizon` ahead: 100 ms awake, 768 ms asleep.
        mutating func run(to end: Int64, horizon: Int64 = 4_800) {
            while render <= end {
                let fill = timeline.fillBars(renderSample: render, horizonFrames: horizon, leadFrames: 2_880)
                chords.pass(beats: fill.beats, reach: ChordSchedule.Reach(rendered: render, margin: 512))
                render += 480
            }
        }

        var reach: ChordSchedule.Reach { ChordSchedule.Reach(rendered: render, margin: 512) }

        /// The loop's bar heard at `position`, and the click's.
        func heard(at position: Int64) -> (loop: Int?, click: Int?) {
            (chords.downbeat(heardAt: position)?.bar, timeline.heard(renderSample: position, latencyFrames: 0)?.bar)
        }
    }

    private func play(_ chords: ChordLoop) -> Play {
        Play(timeline: MetronomeTimeline(sampleRate: rate, bpm: 120, grid: .standard),
             chords: ChordSchedule(sampleRate: rate, loop: chords, chordsOn: true, ready: true,
                                   random: SeededRandom(seed: 1)))
    }

    /// Where bar `index` begins, at 120 in 4/4.
    private func downbeat(_ index: Int64) -> Int64 { 2_880 + index * 96_000 }

    // MARK: - The first downbeat, and round the loop

    func testTheCardsBarIsTheDownbeatHeardAndGoesRound() {
        var play = play(loop([aMajor, eMajor, cMajor]))
        play.run(to: downbeat(4))
        XCTAssertNil(play.chords.downbeat(heardAt: downbeat(0) - 1), "nothing is heard before the first downbeat")
        XCTAssertEqual((0..<5).map { play.heard(at: downbeat($0) + 10).loop }, [0, 1, 2, 0, 1])
        XCTAssertEqual((0..<5).map { play.heard(at: downbeat($0) + 10).click }, [0, 1, 2, 3, 4])
        XCTAssertEqual(play.heard(at: downbeat(2) - 1).loop, 1, "a bar lasts up to the next downbeat")
    }

    /// The test D8 asks for by name: asleep, the fill looks 768 ms ahead and passes a downbeat long before it
    /// sounds. The plan has moved on a bar; the card has not.
    func testTheCardFollowsTheHeardPositionNotThePlan() {
        var play = play(loop([aMajor, eMajor]))
        play.run(to: downbeat(1) - 20_000, horizon: 36_864)
        XCTAssertEqual(play.chords.bar, 1, "the fill has passed bar 2's downbeat")
        XCTAssertEqual(play.heard(at: downbeat(1) - 20_000).loop, 0, "the listener is still in bar 1")
        XCTAssertEqual(play.heard(at: downbeat(1)).loop, 1, "until its downbeat sounds")
    }

    /// The card and the lit dot read one position, the render head less the output latency (ADR 0325): with a
    /// Bluetooth headset's 250 ms, the render head passes a downbeat a quarter of a second before it is heard.
    func testTheCardReadsTheRenderHeadLessTheLatencyAsTheDotDoes() {
        var play = play(loop([aMajor, eMajor]))
        play.run(to: downbeat(2))
        let latency: Int64 = 12_000
        func hearing(render: Int64) -> MetronomeScheduler.Hearing? {
            MetronomeScheduler.Hearing(render: render, latencyFrames: latency, timeline: play.timeline,
                                       chords: play.chords)
        }
        let early = hearing(render: downbeat(1) + latency - 1)
        XCTAssertEqual(early?.chord?.bar, 0, "the render head is past bar 2's downbeat; the ear is not")
        XCTAssertEqual(early?.beat.bar, 0, "and nor is the dot")
        let onTime = hearing(render: downbeat(1) + latency)
        XCTAssertEqual(onTime?.chord?.bar, 1)
        XCTAssertEqual(onTime?.beat.bar, 1)
        XCTAssertNil(hearing(render: downbeat(0) + latency - 1), "nothing is heard before the first beat")
    }

    // MARK: - Changes

    func testAnEditIsShownFromTheDownbeatItIsHeardOn() {
        let before = loop([aMajor, eMajor])
        let edited = loop([aMajor, gMajor])
        var play = play(before)
        play.run(to: downbeat(0) + 30_000)
        play.chords.change(to: edited, restart: false)
        play.run(to: downbeat(2))
        XCTAssertEqual(play.chords.downbeat(heardAt: downbeat(1) - 1)?.loop, before, "bar 1 plays out as it was")
        XCTAssertEqual(play.chords.downbeat(heardAt: downbeat(1))?.loop, edited)
        XCTAssertEqual(play.heard(at: downbeat(1)).loop, 1, "the loop keeps its place")
    }

    func testStartFromIsShownFromItsFirstBar() {
        var play = play(loop([aMajor, eMajor, cMajor, gMajor]))
        play.run(to: downbeat(1) + 30_000)
        play.chords.change(to: loop([gMajor, cMajor]), restart: true)
        play.run(to: downbeat(3))
        XCTAssertEqual(play.heard(at: downbeat(1) + 40_000).loop, 1)
        XCTAssertEqual(play.heard(at: downbeat(2)).loop, 0, "the new chords from their first bar")
        XCTAssertEqual(play.heard(at: downbeat(3)).loop, 1)
    }

    func testChordsTurnedOffAndOnComeBackFromBarOne() {
        var play = play(loop([aMajor, eMajor, cMajor]))
        play.run(to: downbeat(1) + 30_000)
        play.chords.setChordsOn(false, reach: play.reach)
        play.run(to: downbeat(2) + 30_000)
        XCTAssertNotNil(play.chords.downbeat(heardAt: downbeat(2)))
        XCTAssertNil(play.heard(at: downbeat(2)).loop, "off, the downbeat begins no bar of the loop")
        play.chords.setChordsOn(true, reach: play.reach)
        play.run(to: downbeat(4))
        XCTAssertEqual(play.heard(at: downbeat(3)).loop, 0, "on again: bar 1, from the next downbeat")
        XCTAssertEqual(play.heard(at: downbeat(4)).loop, 1)
    }

    /// Resume begins a new play: the engine gives it a fresh timeline and schedule (`beginPlayStretch`).
    func testAResumedPlayShowsBarOneAgain() {
        var play = play(loop([aMajor, eMajor, cMajor]))
        play.run(to: downbeat(1) + 30_000)
        XCTAssertEqual(play.heard(at: downbeat(1) + 10).loop, 1)
        play.timeline.restart()
        play.chords = ChordSchedule(sampleRate: rate, loop: play.chords.loop, chordsOn: true, ready: true,
                                    random: SeededRandom(seed: 2))
        let first = play.render + 2_880
        play.run(to: first + 100_000)
        XCTAssertNil(play.chords.downbeat(heardAt: first - 1), "nothing of the last play is left")
        XCTAssertEqual(play.heard(at: first + 10).loop, 0)
        XCTAssertEqual(play.heard(at: first + 10).click, 0)
    }

    // MARK: - The clock

    func testACountInIsNoBarOfTheLoop() {
        var play = play(loop([aMajor, eMajor]))
        play.timeline.countInBeats = 0..<4
        play.run(to: downbeat(2))
        XCTAssertNotNil(play.chords.downbeat(heardAt: downbeat(0)))
        XCTAssertNil(play.heard(at: downbeat(0)).loop, "the chords wait out the count-in")
        XCTAssertEqual(play.heard(at: downbeat(1)).loop, 0, "bar 1 is the bar it counts in to")
        XCTAssertEqual(play.heard(at: downbeat(1)).click, 1)
    }

    /// A meter changed mid-loop: the next bar is heard in its own beats, and the card counts in them.
    func testAMeterChangeIsHeardAndCountedInItsOwnBeats() {
        let blues = loop([aMajor, eMajor, cMajor])
        var play = play(blues)
        play.run(to: downbeat(0) + 30_000)
        play.timeline.setGrid(ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, .beat]), playing: true)
        play.run(to: downbeat(1) + 72_000 + 10)
        let second = play.timeline.heard(renderSample: downbeat(1) + 24_010, latencyFrames: 0)
        XCTAssertEqual(second?.bar, 1)
        XCTAssertEqual(second?.beatsPerBar, 3)
        XCTAssertEqual(second?.beatInBar, 1)
        assertHeard(play.heard(at: downbeat(1) + 72_000), (loop: 2, click: 2), "a 3/4 bar is three beats long")
        let card = ChordCard(playing: blues, bar: 1, beatInBar: 1, beatsPerBar: second?.beatsPerBar ?? 0)
        XCTAssertEqual(card.beatsToNext, 2, "E for the rest of a bar of three")
    }

    /// A tempo change splices the grid at the last queued tick (ADR 0047): the downbeats the chords note are
    /// still where the click's bars begin.
    func testATempoChangeKeepsTheHeardBarOnTheClicksDownbeats() {
        var play = play(loop([aMajor, eMajor, cMajor]))
        play.run(to: downbeat(0) + 30_000)
        play.timeline.setTempo(180)
        play.run(to: 500_000)
        let noted = play.chords.downbeats.map(\.sample)
        XCTAssertGreaterThan(noted.count, 4)
        // From bar 2: the timeline reads only what follows its splice, which is past bar 1's downbeat.
        for (index, sample) in noted.enumerated() where index > 0 {
            let heard = play.timeline.heard(renderSample: sample + 10, latencyFrames: 0)
            XCTAssertEqual(heard?.bar, index)
            XCTAssertEqual(heard?.beatInBar, 0)
            XCTAssertEqual(play.chords.downbeat(heardAt: sample + 10)?.bar, index % 3)
        }
    }

    /// Few are kept, and still the bar being heard at the longest look-ahead, at the fastest bars the
    /// metronome can play (one beat to the bar at 300 BPM) and a Bluetooth headset's 250 ms of latency.
    func testTheDownbeatsKeptAreFewAndHoldTheBarHeard() {
        var play = Play(timeline: MetronomeTimeline(sampleRate: rate, bpm: 300,
                                                    grid: ClickGrid(ticksPerBeat: 1, beatLevels: [.accent])),
                        chords: ChordSchedule(sampleRate: rate, loop: loop([aMajor, eMajor]), chordsOn: true,
                                              ready: true, random: SeededRandom(seed: 1)))
        play.run(to: 480_000, horizon: 36_864)
        XCTAssertEqual(play.chords.downbeats.count, ChordSchedule.keptDownbeats)
        XCTAssertNotNil(play.chords.downbeat(heardAt: play.render - 480 - 12_000), "the bar heard is kept")
    }
}

/// `(Int?, Int?)` isn't Equatable, so XCTAssertEqual can't take one.
private func assertHeard(_ actual: (loop: Int?, click: Int?), _ expected: (loop: Int?, click: Int?),
                         _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(actual.loop == expected.loop && actual.click == expected.click,
                  "\(actual) is not \(expected). \(message)", file: file, line: line)
}
