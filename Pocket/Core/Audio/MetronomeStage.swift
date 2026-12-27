import Foundation

/// What the metronome's playing view reads of the click as it is **heard** (ADR 0363): the bar its title
/// counts, the chords' bar the card shows, and the tempo a ramp finished on.
///
/// Pure. The engine hands it every reading (`StandaloneMetronomeEngine+Stage`) and publishes it only when it
/// changes, which is once a bar, so the views that read it redraw once a bar rather than every tick.
struct MetronomeStage: Equatable, Sendable {
    /// Bars heard since the play began, counted across meter changes; -1 before the first beat.
    private(set) var bar = -1
    /// The heard bar's length in beats, in the meter that was sounding.
    private(set) var beatsPerBar = 4
    /// The bar the title counts from: the play's first, or the one a count-in counted in to (D7).
    private(set) var originBar = 0
    /// A count-in was sounding at the last reading.
    private(set) var countingIn = false
    /// The beat a run's drill begins on, counted from the play's first: that one, or the one a count-in counts in to. Known as
    /// the play begins, as it is to the band (`MetronomeTimeline.countInBeats`), so a main thread held up when it comes
    /// round can't start the board late.
    let originBeat: Int
    /// The chords' downbeat being heard; `nil` before their first (D8).
    private(set) var chord: ChordSchedule.Downbeat?
    /// The tempo a finished ramp left the click playing at, while it plays on there (D7).
    private(set) var reachedBPM: Int?

    init(originBeat: Int = 0) { self.originBeat = originBeat }

    /// One reading: what is heard, and whether a count-in is sounding. The bar a count-in ends in becomes
    /// the title's bar 1.
    mutating func hear(_ heard: MetronomeTimeline.Heard, chord: ChordSchedule.Downbeat?, countingIn: Bool) {
        if self.countingIn, !countingIn { originBar = heard.bar }
        self.countingIn = countingIn
        bar = heard.bar
        beatsPerBar = heard.beatsPerBar
        self.chord = chord
    }

    /// A ramp has finished at `bpm`, and the click plays on at it.
    mutating func rampReached(_ bpm: Int) {
        reachedBPM = bpm
    }

    /// What a finished ramp reached is forgotten once a ramp drives the tempo again, or the tempo moves.
    mutating func keepReached(bpm: Int, rampActive: Bool) {
        if rampActive || reachedBPM != bpm { reachedBPM = nil }
    }

    /// The bar the title shows, from 1: bars since the play began, or since a count-in ended.
    var playBar: Int { max(0, bar - originBar) + 1 }

    /// The chords' bar being heard, from 0, and the loop's length; `nil` while they aren't in.
    var loopBar: (bar: Int, of: Int)? {
        guard let chord, let bar = chord.bar else { return nil }
        return (bar, chord.loop.bars.count)
    }
}
