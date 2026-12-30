import Foundation

/// **What a tap on the Groove and Chords pages plays before Start** (ADR 0430 D4): a groove, the chords once through, a
/// rhythm or one chord. A short play that ends by itself, in the band's meter and with its swing, as Start would play it, but
/// with no click. `BandPreviewPlayer` plays it. Pure, so what each tap plays is tested without a sound.
struct BandPreview: Equatable, Sendable {

    /// What was tapped, for the button, tile or bar that shows it's sounding.
    enum Subject: Equatable, Sendable {
        case groove(DrumGroove.Name)
        case loop
        case rhythm
        /// The rhythm with a groove it suits (ADR 0431 D6).
        case rhythmWithDrums
        case chord
    }

    let subject: Subject
    let feel: ClickFeel
    let bpm: Int
    /// How many beats it sounds for.
    let beats: Int
    /// The drums' part of it, for as long as it sounds, and whether its second bar is the groove's fill; `nil` leaves the
    /// drums out.
    var groove: DrumGroove.Name?
    var playsFill = false
    /// The chords' part, with an empty bar after its last; `nil` leaves the chords out.
    var chords: ChordLoop?
    /// Which bar of the page's strip each of its bars is, so the one being heard can be lit.
    var bars: [Int] = []

    /// Where the timeline ends. Chords have one beat more than they sound for, the empty bar's downbeat, which damps the last
    /// of them.
    var endBeat: Int { chords == nil ? beats : beats + 1 }

    /// The page's bar being heard while its bar `bar` is, or `nil` in the empty one.
    func shownBar(_ bar: Int?) -> Int? {
        guard let bar, bars.indices.contains(bar) else { return nil }
        return bars[bar]
    }

    // MARK: - What each tap plays

    /// Two bars of a groove at its own tempo, or a bar of it and its fill. One that rests in this meter is heard in its own.
    /// `nil` for a groove this build hasn't got.
    static func groove(_ name: DrumGroove.Name, fill: Bool = false, in feel: ClickFeel) -> BandPreview? {
        let groove = DrumGroove.named(name)
        guard !groove.hits.isEmpty else { return nil }
        let own = TimeSignature.presets.first { $0.beats == groove.beatsPerBar } ?? .standard
        let feel = groove.fits(beatsPerBar: feel.signature.beats) ? feel : ClickFeel(signature: own)
        let beats = feel.signature.beats
        return BandPreview(subject: .groove(name), feel: feel, bpm: groove.tempo(beatsPerBar: beats), beats: 2 * beats,
                           groove: name, playsFill: fill && groove.hasFill)
    }

    /// The loop once through, at the player's tempo. `nil` with every bar empty.
    static func loop(_ loop: ChordLoop, in feel: ClickFeel, bpm: Int) -> BandPreview? {
        guard loop.hasChords else { return nil }
        return chords(.loop, of: loop, bars: Array(loop.bars.indices), in: feel, bpm: bpm)
    }

    /// The rhythm over the first two bars that have a chord, at the player's tempo; one alone goes twice.
    static func rhythm(of loop: ChordLoop, in feel: ClickFeel, bpm: Int) -> BandPreview? {
        let filled = loop.bars.indices.filter { loop.bars[$0].hasChord }.prefix(2)
        guard let first = filled.first, let last = filled.last else { return nil }
        return chords(.rhythm, of: loop, bars: [first, last], in: feel, bpm: bpm)
    }

    /// The rhythm with the drums, over four bars of the loop from its first with a chord, at the groove's tempo. `nil` with
    /// every bar empty, and for a groove that rests in this meter.
    static func rhythm(of loop: ChordLoop, with groove: DrumGroove, in feel: ClickFeel) -> BandPreview? {
        let beats = feel.signature.beats
        guard groove.fits(beatsPerBar: beats), let first = loop.bars.firstIndex(where: \.hasChord) else { return nil }
        let bars = (first..<first + 4).map { $0 % loop.bars.count }
        var heard = chords(.rhythmWithDrums, of: loop, bars: bars, in: feel, bpm: groove.tempo(beatsPerBar: beats))
        heard.groove = groove.id
        return heard
    }

    /// A bar as it's tapped: its chord struck once and left to ring, or both chords of a bar that's split.
    static func bar(_ index: Int, of loop: ChordLoop, in feel: ClickFeel) -> BandPreview? {
        guard loop.bars.indices.contains(index), loop.bars[index].hasChord else { return nil }
        var struck = loop
        struck.picked = .onOne
        return chords(.chord, of: struck, bars: [index], in: feel, bpm: strikeBPM(feel))
    }

    /// The chord just picked for a bar, by itself, whichever half of the bar it's for.
    static func chord(_ chord: LoopChord, inBar index: Int, of loop: ChordLoop, in feel: ClickFeel) -> BandPreview? {
        guard loop.bars.indices.contains(index) else { return nil }
        var alone = loop
        alone.bars[index] = LoopBar(chord)
        return bar(index, of: alone, in: feel)
    }

    /// A tempo that makes a bar two seconds, or as near as the metronome goes: a chord isn't in time with anything.
    private static func strikeBPM(_ feel: ClickFeel) -> Int {
        min(Int(TempoMath.maxTapBPM), feel.signature.beats * 30)
    }

    private static func chords(_ subject: Subject, of loop: ChordLoop, bars: [Int], in feel: ClickFeel,
                               bpm: Int) -> BandPreview {
        var played = loop
        played.bars = bars.map { loop.bars[$0] } + [LoopBar()]
        return BandPreview(subject: subject, feel: feel, bpm: bpm, beats: bars.count * feel.signature.beats,
                           chords: played, bars: bars)
    }
}
