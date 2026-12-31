import Foundation

/// Where the music is, for a groove of two bars (ADR 0390 D4) and for its fill (ADR 0426): counted at every downbeat,
/// whether or not the drums are on, so a groove turned on or changed keeps the music's place, as the chords do.
///
/// It starts over at the play's first bar, at the first after the count-in the play opened with, at the first of a new
/// meter, and where the chords begin, so a groove's two bars fall the same way round under them (ADR 0425 D6). A ramp
/// started while the click plays counts in over the music, and that moves nothing.
///
/// The chords count the same way for a rhythm of two bars (ADR 0431 D2).
///
/// Pure.
struct DrumPhrase: Equatable, Sendable {

    /// How many bars pass from one fill to the next: the eighth is the fill's (ADR 0426 D2).
    static let barsToAFill = 8
    /// The same for this play: a preview's fill is its second bar (ADR 0430 D4).
    var barsToAFill = Self.barsToAFill

    /// Bars since the groove's first.
    private(set) var bar = 0
    /// Bars since the last place for a fill, this one included.
    private var sinceFill = 0
    private var last: MetronomeTimeline.Beat?
    /// In the count-in the play opened with.
    private var openingCountIn = false

    /// Whether a fill goes in this bar: the eighth, or with chords their last bar once eight have gone by, so a fill
    /// always leads back to their first (ADR 0426 D3).
    var isAPlaceForAFill: Bool { sinceFill >= barsToAFill && last?.chords?.isLast != false }

    /// The next bar begins. `afterAFill`: the drums played one in the bar before, and the groove comes back on its first.
    mutating func count(_ downbeat: MetronomeTimeline.Beat, afterAFill: Bool) {
        let startsOver = startsOver(at: downbeat)
        sinceFill = startsOver || isAPlaceForAFill ? 1 : sinceFill + 1
        bar = startsOver || afterAFill ? 0 : bar + 1
        openingCountIn = (last == nil || openingCountIn) && downbeat.countsIn
        last = downbeat
    }

    private func startsOver(at downbeat: MetronomeTimeline.Beat) -> Bool {
        guard let last else { return true }
        let countInEnds = openingCountIn && !downbeat.countsIn
        // They come round from their last bar to their first, and that isn't beginning.
        let chordsBegin = downbeat.chords?.isFirst == true && last.chords?.isLast != true
        return countInEnds || chordsBegin || last.beatsPerBar != downbeat.beatsPerBar
    }
}
