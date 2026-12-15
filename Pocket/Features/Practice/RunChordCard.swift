import Foundation

/// What the chord card on an exercise's run screen shows (ADR 0369 D5): the chord the band plays now, large,
/// and the next, each with its numeral read against the loop's key (ADR 0308 D6), whose degree picks its
/// colour (D7), and the beats to the next change. The counting is the metronome card's (`ChordCard`, ADR 0372
/// D5); this adds the numerals and the bar. Pure, so it's tested without a screen or a clock.
struct RunChordCard: Equatable {

    /// The counting: now, next, the beats between.
    let card: ChordCard
    /// The key the chords are read in (`key(of:)`).
    let key: MusicalKey
    /// *Bar 2 of 4*, or `nil` before the chords come in.
    let barLine: String?

    var nowNumeral: ChordNumeral? { Self.numeral(card.nowChord, in: key) }
    var nextNumeral: ChordNumeral? { Self.numeral(card.nextChord, in: key) }

    /// Now's label: the bar heard, or *Now* before the chords come in.
    var nowLabel: String { barLine ?? "Now" }

    /// The card while the chords play: bar `bar` of `loop` heard, `beatInBar` beats into a bar `beatsPerBar` long.
    init(playing loop: ChordLoop, bar: Int, beatInBar: Int, beatsPerBar: Int) {
        card = ChordCard(playing: loop, bar: bar, beatInBar: beatInBar, beatsPerBar: beatsPerBar)
        key = Self.key(of: loop)
        let count = loop.bars.count
        barLine = count > 0 ? "Bar \(min(max(0, bar), count - 1) + 1) of \(count)" : nil
    }

    /// The card before the chords come in: during the count-in, and while their notes load.
    init(waitingFor loop: ChordLoop, beatsToEntry: Int?) {
        card = ChordCard(waitingFor: loop, beatsToEntry: beatsToEntry)
        key = Self.key(of: loop)
        barLine = nil
    }

    /// The loop's key as its chords read (ADR 0358 D5): its tonic, minor when the first chord is the tonic's
    /// minor, as the band's Chords page names it. So *Am–Dm–Am–Em* is in A minor and Dm is **iv**.
    static func key(of loop: ChordLoop) -> MusicalKey {
        MusicalKey.make(pitchClass: loop.key, quality: loop.steps.readsAsMinor ? .minor : .major)
    }

    /// What VoiceOver reads for the whole card: *Bar 2 of 4, chord now Dm, iv, next Am, i, in 3 beats*;
    /// *Chords start in 4 beats, with Am, i*.
    var spoken: String {
        guard let barLine else {
            let with = card.nextChord == nil ? "bar 1 empty" : "with \(say(card.nextChord))"
            return card.beatsToNext.map { "Chords start in \(Self.beats($0)), \(with)" } ?? "Chords start \(with)"
        }
        let now = "\(barLine), chord now \(say(card.nowChord))"
        guard let beats = card.beatsToNext else { return card.nowChord == nil ? now : now + ", the only chord" }
        return now + ", next \(say(card.nextChord)), in \(Self.beats(beats))"
    }

    private func say(_ chord: LoopChord?) -> String {
        guard let chord else { return "no chord" }
        return Self.numeral(chord, in: key).map { "\(chord.name), \($0.numeral)" } ?? chord.name
    }

    private static func numeral(_ chord: LoopChord?, in key: MusicalKey) -> ChordNumeral? {
        chord.flatMap { ChordNumeral.read(root: $0.pitchClass, suffix: $0.quality.nameSuffix, in: key) }
    }

    private static func beats(_ count: Int) -> String { count == 1 ? "1 beat" : "\(count) beats" }
}
