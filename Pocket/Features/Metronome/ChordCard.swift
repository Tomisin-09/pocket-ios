import Foundation

/// What the chord card on the playing metronome shows (ADR 0363 D2), worked out from the bar being heard
/// (D8). Pure, so the counting is tested without a screen or a clock.
///
/// - **Now** is the chord heard, a split bar's second from its beat (ADR 0372 D5); **Next** the next chord
///   that differs from it, with the beats until it, a held chord counted through. A loop that never changes
///   chord shows Next with no count.
/// - **The strip** is the line of four bars being played: the bar heard is outlined and fills beat by beat,
///   and the bars before it in the line are filled.
/// - **The line** is named under the strip, with a dot a line up to `mostLineDots`; a loop of four bars or
///   fewer has none.
/// - **An empty bar is a dash** (`nil` here), and VoiceOver says *no chord*.
struct ChordCard: Equatable {

    /// One bar of the strip.
    struct Bar: Equatable {
        /// The chord's name; `nil` for an empty bar.
        let chord: String?
        /// The bar being heard, outlined.
        let isNow: Bool
        /// How much of it is filled, 0 to 1.
        let filled: Double
    }

    /// The chord heard now: `nil` for an empty bar, and before the chords come in.
    let nowChord: LoopChord?
    /// The next chord that differs from now, or before the chords come in, bar 1's. `nil` for an empty bar.
    let nextChord: LoopChord?
    /// The beats until `next`; `nil` when the loop never changes chord, or when it can't yet be counted.
    let beatsToNext: Int?
    let strip: [Bar]
    /// The line of four bars being played, from 0.
    let line: Int
    /// How many lines the loop has.
    let lines: Int
    /// What VoiceOver reads for the whole card.
    let spoken: String

    static let barsPerLine = 4
    /// Up to this many lines each has a dot; past it, a loop of more than 32 bars, the line is said in words.
    static let mostLineDots = 8

    /// Now's name, *D7*; `nil` for an empty bar.
    var now: String? { nowChord?.name }
    /// Next's name.
    var next: String? { nextChord?.name }

    /// The card names its line: the loop has more than one.
    var namesLine: Bool { lines > 1 }
    var showsLineDots: Bool { namesLine && lines <= Self.mostLineDots }
    /// What Next's label says: *Next · in 8*, or *Next* alone.
    var nextLabel: String { beatsToNext.map { "Next · in \($0)" } ?? "Next" }
}

extension ChordCard {

    /// The card while the chords play: bar `bar` of `loop` heard, `beatInBar` beats into a bar `beatsPerBar` long.
    init(playing loop: ChordLoop, bar: Int, beatInBar: Int, beatsPerBar: Int) {
        let bars = loop.bars
        let count = bars.count
        let index = min(max(0, bar), max(0, count - 1))
        let perBar = max(1, beatsPerBar)
        let into = min(max(0, beatInBar), perBar - 1)
        // Where each chord comes in, in beats from the loop's start: a bar's first, and a split's second
        // where the bar reaches it (ADR 0372 D5).
        let changes = Self.changes(bars, beatsPerBar: perBar)
        let total = max(1, count * perBar)
        let position = index * perBar + into
        let here = changes.lastIndex { $0.beat <= position } ?? 0
        let current = changes.isEmpty ? nil : changes[here].chord
        // The first change ahead whose chord differs, going round the loop; none if it never changes.
        let ahead = (1..<max(1, changes.count)).map { changes[(here + $0) % changes.count] }
            .first { $0.chord != current }
        nowChord = current
        nextChord = ahead == nil ? current : ahead?.chord
        beatsToNext = ahead.map { (($0.beat - position) % total + total - 1) % total + 1 }
        line = index / Self.barsPerLine
        lines = Self.lines(count)
        strip = Self.strip(bars, line: line, now: index, nowFilled: Double(into + 1) / Double(perBar))
        spoken = Self.spoken(now: current, next: ahead?.chord, beats: beatsToNext, line: line, lines: lines)
    }

    /// The card before the chords come in (D2): a dash now, and bar 1's chord next, `beatsToEntry` away when
    /// that can be counted. That is while a ramp counts in, after Chords is turned on mid-play, and while
    /// their notes load.
    init(waitingFor loop: ChordLoop, beatsToEntry: Int?) {
        let first = loop.bars.first?.chord
        nowChord = nil
        nextChord = first
        beatsToNext = beatsToEntry
        line = 0
        lines = Self.lines(loop.bars.count)
        strip = Self.strip(loop.bars, line: 0, now: nil, nowFilled: 0)
        let with = first.map { "with \($0.name)" } ?? "bar 1 empty"
        spoken = beatsToEntry.map { "Chords start in \(Self.beats($0)), \(with)" } ?? "Chords start \(with)"
    }

    /// The beats until the chords come in (D2): what a count-in has left, which they wait out (ADR 0360 D1);
    /// else to the next downbeat, where chords turned on come in. `nil` before the first beat is heard.
    static func beatsToEntry(countdown: Int?, beatInBar: Int, beatsPerBar: Int) -> Int? {
        if let countdown { return countdown }
        guard beatInBar >= 0 else { return nil }
        return max(1, beatsPerBar - beatInBar)
    }

    /// Each chord's entry, in beats from the loop's start: every bar's first, and a split's second where the
    /// bar reaches its beat.
    private static func changes(_ bars: [LoopBar], beatsPerBar: Int) -> [(beat: Int, chord: LoopChord?)] {
        bars.enumerated().flatMap { index, bar -> [(beat: Int, chord: LoopChord?)] in
            let start = index * beatsPerBar
            guard let split = bar.split, split.beat < beatsPerBar else { return [(start, bar.chord)] }
            return [(start, bar.chord), (start + split.beat, split.chord)]
        }
    }

    private static func lines(_ count: Int) -> Int {
        max(1, (count + barsPerLine - 1) / barsPerLine)
    }

    private static func strip(_ bars: [LoopBar], line: Int, now: Int?, nowFilled: Double) -> [Bar] {
        let start = line * barsPerLine
        guard start < bars.count else { return [] }
        return (start..<min(start + barsPerLine, bars.count)).map { index in
            let filled: Double
            if index == now {
                filled = nowFilled
            } else if let now, index < now {
                filled = 1
            } else {
                filled = 0
            }
            return Bar(chord: bars[index].name, isNow: index == now, filled: filled)
        }
    }

    /// *Chord now D7, next A7 in 8 beats, line 2 of 3*; *Chord now A7, the only chord*; *No chords*.
    private static func spoken(now: LoopChord?, next: LoopChord?, beats: Int?, line: Int, lines: Int) -> String {
        guard let beats else { return now.map { "Chord now \($0.name), the only chord" } ?? "No chords" }
        let words = "Chord now \(say(now)), next \(say(next)) in \(Self.beats(beats))"
        return lines > 1 ? words + ", line \(line + 1) of \(lines)" : words
    }

    private static func say(_ chord: LoopChord?) -> String { chord?.name ?? "no chord" }

    private static func beats(_ count: Int) -> String { count == 1 ? "1 beat" : "\(count) beats" }
}
