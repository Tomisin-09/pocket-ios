import XCTest
@testable import Pocket

/// Where a groove's fill goes (ADR 0426): every eighth bar, or with chords the last bar of their loop once eight have gone
/// by; what starts the count over; and when it doesn't play. On a toy clock: 1 000 frames a second, a beat every 120 from
/// frame 1 000.
final class DrumFillTests: XCTestCase {

    private typealias Hit = DrumGroove.Hit
    private typealias Beat = MetronomeTimeline.Beat
    private typealias ChordsBar = MetronomeTimeline.ChordsBar

    private let open = DrumSchedule.Reach(rendered: 0, margin: 0)

    /// The kick on 1 of its first bar and the snare on 1 of a second, if it has one; a tom on 1 and on 4 of its fill.
    private func groove(bars: Int = 1, fill: Bool = true, first: DrumSound.Piece = .kick) -> DrumGroove {
        DrumGroove(id: DrumGroove.Name("test"), title: "Test", detail: "", beatsPerBar: 4,
                   hits: [Hit(0, .onBeat, first, .hard)] + (bars == 2 ? [Hit(0, .onBeat, .snare, .hard, bar: 1)] : []),
                   trimDecibels: 0, bars: bars,
                   fill: fill ? [Hit(0, .onBeat, .tomHigh, .hard), Hit(3, .onBeat, .tomLow, .hard)] : [])
    }

    private func schedule(_ groove: DrumGroove, isOn: Bool = true, fills: Bool = true) -> DrumSchedule {
        DrumSchedule(sampleRate: 1_000, groove: groove, isOn: isOn, ready: true, fills: fills)
    }

    /// `count` bars of 4/4 with these chords under them, a bar's marked on its downbeat, those in `countIn` a count-in's.
    private func music(_ count: Int, chords: [ChordsBar?] = [], countIn: Range<Int> = 0..<0,
                       withdrawn: [Int: ClickWithdrawal.Level] = [:]) -> [[Beat]] {
        (0..<count).map { bar in
            (0..<4).map { index in
                let sample = Int64(1_000 + (bar * 4 + index) * 120)
                return Beat(sample: sample, indexInBar: index, beatsPerBar: 4, andSample: sample + 60,
                            countsIn: countIn.contains(bar), framesPerBeat: 120,
                            withdrawal: withdrawn[bar + 1] ?? .full,
                            chords: index == 0 && chords.indices.contains(bar) ? chords[bar] : nil)
            }
        }
    }

    /// `bars` bars of a loop of `count`, from the one at `index`.
    private func loop(of count: Int, bars: Int, from index: Int = 0) -> [ChordsBar?] {
        (index..<index + bars).map { ChordsBar(index: $0 % count, count: count) }
    }

    /// What each bar begins with, a letter each: `1` the groove's first bar, `2` its second, `F` the fill, `x` another
    /// groove, `-` nothing. `during` changes the drums inside a bar, counted from 1, after its second beat.
    private func heard(_ drums: DrumSchedule, _ bars: [[Beat]],
                       during changes: [Int: (inout DrumSchedule) -> Void] = [:]) -> String {
        var drums = drums
        return bars.enumerated().map { number, beats in
            drums.pass(beats: Array(beats.prefix(2)), reach: open)
            changes[number + 1]?(&drums)
            drums.pass(beats: Array(beats.dropFirst(2)), reach: open)
            return switch drums.hits.first(where: { $0.start == beats[0].sample })?.sound.piece {
            case .kick: "1"
            case .snare: "2"
            case .tomHigh: "F"
            case .ride: "x"
            default: "-"
            }
        }.joined()
    }

    // MARK: - Every eighth bar (D2)

    func testEveryEighthBarIsTheFill() {
        XCTAssertEqual(heard(schedule(groove()), music(25)), "1111111F1111111F1111111F1")
        XCTAssertEqual(heard(schedule(groove(bars: 2)), music(18)), "1212121F1212121F12")
    }

    /// Turned on before Start, it's heard at once: a bar of the groove and its fill (ADR 0430 D4).
    func testAPreviewsFillIsItsSecondBar() {
        let drums = DrumSchedule(sampleRate: 1_000, groove: groove(bars: 2), isOn: true, ready: true, fills: true,
                                 barsToAFill: 2)
        XCTAssertEqual(heard(drums, music(5)), "1F1F1")
    }

    /// Under a rhythm they play its bars and stop, while the chords have one more beat to end on (ADR 0431 D6). What rings,
    /// rings on.
    func testAPreviewsDrumsPlayTheirBarsAndNoMore() {
        let drums = { (ready: Bool) in
            DrumSchedule(sampleRate: 1_000, groove: self.groove(), isOn: true, ready: ready, barsToPlay: 4)
        }
        XCTAssertEqual(heard(drums(true), music(6)), "1111--")
        XCTAssertEqual(heard(drums(false), music(7), during: [1: { $0.becomeReady() }]), "-1111--",
                       "from where they came in")
        var whole = drums(true)
        for beats in music(6) { whole.pass(beats: beats, reach: open) }
        XCTAssertTrue(whole.hits.allSatisfy { $0.end == .max })
    }

    func testItIsTheWholeBarAndNothingOfTheGrooves() {
        var drums = schedule(groove())
        drums.pass(beats: music(8).flatMap { $0 }, reach: open)
        let eighth = drums.hits.filter { $0.start >= 4_360 }.map { "\($0.start) \($0.sound.piece.rawValue)" }
        XCTAssertEqual(eighth.sorted(), ["4360 tom_high", "4720 tom_low"])
    }

    func testOffOrWithNoneItNeverPlaysOne() {
        XCTAssertEqual(heard(schedule(groove(), fills: false), music(17)), String(repeating: "1", count: 17))
        XCTAssertEqual(heard(schedule(groove(bars: 2, fill: false)), music(17)), "12121212121212121")
    }

    // MARK: - Over chords (D3)

    /// So a fill always leads back to the chords' first: a loop of four has it every second time round, one of twelve
    /// every time, and one of three every ninth bar.
    func testOverChordsItWaitsForTheirLastBar() {
        let fills = [1: [8, 16, 24, 32], 2: [8, 16, 24, 32], 3: [9, 18, 27], 4: [8, 16, 24, 32], 5: [10, 20, 30],
                     7: [14, 28], 8: [8, 16, 24, 32], 12: [12, 24], 16: [16, 32], 20: [20]]
        for (count, expected) in fills {
            let played = heard(schedule(groove()), music(32, chords: loop(of: count, bars: 32)))
            XCTAssertEqual(played.enumerated().filter { $0.element == "F" }.map { $0.offset + 1 }, expected,
                           "a loop of \(count)")
        }
    }

    /// Nine bars of a two-bar groove leave it on its first, and so would the chords' next bar. After a fill it begins
    /// again; with no fill, the two bars go on turn about.
    func testAfterAFillTheGrooveBeginsAgain() {
        let three = music(20, chords: loop(of: 3, bars: 20))
        XCTAssertEqual(heard(schedule(groove(bars: 2)), three), "12121212F12121212F12")
        XCTAssertEqual(heard(schedule(groove(bars: 2), fills: false), three), "12121212121212121212")
    }

    /// Chords turned on under a groove begin the music: its two bars fall the same way round under them as from a Start
    /// (ADR 0425 D6), and the eight are counted from there.
    func testWhereTheChordsBeginTheCountStartsOver() {
        let later = [nil, nil, nil, nil, nil] + loop(of: 4, bars: 13)
        XCTAssertEqual(heard(schedule(groove(bars: 2)), music(18, chords: later)), "121211212121F12121")
        XCTAssertEqual(heard(schedule(groove(bars: 2), fills: false), music(18, chords: later)), "121211212121212121")
        let fromTheTop = loop(of: 4, bars: 3) + loop(of: 4, bars: 9)
        XCTAssertEqual(heard(schedule(groove(bars: 2)), music(12, chords: fromTheTop)), "1211212121F1", "Start from")
    }

    /// An exercise's chords can come in part-way round, on the bar its drill is on, and that begins nothing.
    func testChordsThatComeInPartWayStartNothingOver() {
        let late = [nil, nil] + loop(of: 4, bars: 10, from: 2)
        XCTAssertEqual(heard(schedule(groove(bars: 2)), music(12, chords: late)), "1212121F1212")
    }

    func testChordsTurnedOffLeaveTheCountWhereItIs() {
        XCTAssertEqual(heard(schedule(groove()), music(17, chords: loop(of: 5, bars: 9))), "111111111F1111111")
    }

    // MARK: - Where the music starts (ADR 0390 D4)

    func testTheCountInIsntCounted() {
        XCTAssertEqual(heard(schedule(groove(bars: 2)), music(11, countIn: 0..<2)), "121212121F1", "eight, after two")
        XCTAssertEqual(heard(schedule(groove()), music(9, countIn: 4..<6)), "1111111F1", "a ramp's, over the music")
    }

    func testANewMeterStartsTheCountOver() {
        let four = music(15)
        let waltz = (0..<3).map { index in
            Beat(sample: four[5][index].sample, indexInBar: index, beatsPerBar: 3,
                 andSample: four[5][index].sample + 60, framesPerBeat: 120)
        }
        XCTAssertEqual(heard(schedule(groove()), Array(four[..<5]) + [waltz] + Array(four[6...])), "11111-1111111F1")
    }

    // MARK: - When it doesn't (D4)

    func testTheDrumsNeverComeInOnAFill() {
        let open = open
        XCTAssertEqual(heard(schedule(groove(), isOn: false), music(17), during: [7: { $0.setOn(true, reach: open) }]),
                       "-------11111111F1")
        let other = groove(first: .ride)
        XCTAssertEqual(heard(schedule(groove()), music(17), during: [7: { $0.change(to: other) }]), "1111111xxxxxxxxFx",
                       "nor does a groove picked for that bar")
    }

    /// Turned on in one bar it can come in the next; turned off in the middle of one, that one plays out.
    func testTheSwitchIsHeardFromTheNextBar() {
        XCTAssertEqual(heard(schedule(groove(), fills: false), music(9), during: [7: { $0.setFills(true) }]),
                       "1111111F1")
        var drums = schedule(groove())
        let bars = music(16)
        for bar in bars.prefix(7) { drums.pass(beats: bar, reach: open) }
        drums.pass(beats: Array(bars[7].prefix(2)), reach: open)
        drums.setFills(false)
        drums.pass(beats: Array(bars[7].dropFirst(2)) + bars.dropFirst(8).flatMap { $0 }, reach: open)
        XCTAssertEqual(drums.hits.filter { [.tomHigh, .tomLow].contains($0.sound.piece) }.map(\.start), [4_360, 4_720])
    }

    /// Click withdrawal thins a fill as it thins any bar (ADR 0361 D4).
    func testAFillThinsWithTheClick() {
        for (level, starts) in [(ClickWithdrawal.Level.full, [4_360, 4_720]), (.downbeatOnly, [4_360]), (.silent, [])] {
            var drums = schedule(groove())
            drums.pass(beats: music(9, withdrawn: [8: level]).flatMap { $0 }, reach: open)
            let eighth = drums.hits.map(\.start).filter { (4_360..<4_840).contains($0) }
            XCTAssertEqual(eighth.sorted(), starts.map(Int64.init), "\(level)")
        }
    }

    // MARK: - Its swing (D5)

    /// A fill swings as its groove does, by the groove's own smallest notes, whatever is in the fill.
    func testAFillTakesItsGroovesSwing() {
        func second(of hits: [Hit], fill: [Hit]) -> [Int64] {
            let groove = DrumGroove(id: .rock, title: "", detail: "", beatsPerBar: 4, hits: hits, trimDecibels: 0,
                                    swing: .medium, fill: fill)
            var drums = schedule(groove)
            drums.pass(beats: music(8).flatMap { $0 }, reach: open)
            return drums.hits.map(\.start).filter { $0 >= 4_360 }.map { $0 - 4_360 }.sorted()
        }
        let fill = [Hit(0, .and, .tomHigh, .hard), Hit(0, .fourths(3), .tomLow, .hard)]
        XCTAssertEqual(second(of: [Hit(0, .fourths(1), .kick, .soft)], fill: fill), [60, 96],
                       "a groove of sixteenths swings those")
        XCTAssertEqual(second(of: [Hit(0, .and, .kick, .soft)], fill: fill), [72, 101],
                       "one of eighths swings its ands")
    }

    // MARK: - Under real chords

    /// As the scheduler has it: the timeline's beats go to the chords, then with their bars marked to the drums.
    func testOverChordsThatAreReallyPlaying() {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 240, grid: .standard)
        let loopOfThree = ChordLoop(chords: [1, 4, 5].map { LoopChord(letter: $0) }, key: 0, rhythm: .onOne)
        var chords = ChordSchedule(sampleRate: 1_000, loop: loopOfThree, chordsOn: false, ready: true)
        var drums = schedule(groove(bars: 2))
        var downbeats: [Int64] = [], marks: [ChordsBar?] = []
        for now in stride(from: Int64(0), to: 21_000, by: 10) {
            if now == 1_500 { chords.setChordsOn(true, reach: open) }             // in the second bar
            let fill = timeline.fillBars(renderSample: now, horizonFrames: 100, leadFrames: 60)
            chords.pass(beats: fill.beats, reach: open)
            let beats = chords.marking(fill.beats)
            XCTAssertTrue(beats.allSatisfy { $0.isDownbeat || $0.chords == nil }, "only a downbeat is marked")
            drums.pass(beats: beats, reach: open)
            downbeats += fill.downbeats
            marks += beats.filter(\.isDownbeat).map(\.chords)
        }
        let letters = downbeats.map { downbeat in
            switch drums.hits.first(where: { $0.start == downbeat })?.sound.piece {
            case .kick: "1"
            case .snare: "2"
            case .tomHigh: "F"
            default: "-"
            }
        }.joined()
        // The chords' third time round is the first to end eight bars or more after they came in, and then every third is.
        XCTAssertEqual(letters, "1212121212F12121212F12".prefixed(downbeats.count))
        XCTAssertEqual(marks, [nil, nil] + loop(of: 3, bars: downbeats.count - 2))
    }
}

private extension String {
    func prefixed(_ count: Int) -> String { String(prefix(count)) }
}
