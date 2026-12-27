import Foundation

/// **Where a run has got to in its drill**, for the surfaces that light it: the fretboard, the strumming lane and the
/// chords (ADR 0065).
///
/// The drill's beats are counted from the one the count-in counts in to (`MetronomeStage.originBeat`), so through the
/// count-in the surface stands still, and its first note, slot or chord lands on the first musical downbeat.
/// After a pause the click begins again from a downbeat, and the drill from its first note with it, as the band's chords
/// and the drill's own notes do (ADR 0369 D9, 0416 D2).
///
/// Between two beats it goes by the clock, since the engine says only when each is heard.
struct RunWalk {
    /// The beat last heard, as the engine counts them, and when. The clock is measured from it, so drawing again part-way
    /// through a beat keeps its place.
    private var beat = -1
    private var heardAt = Date.now

    mutating func hear(_ beat: Int, at now: Date = .now) {
        self.beat = beat
        heardAt = now
    }

    /// How many beats into the drill `now` is, on `engine`'s click. `takesSwing`: the drill's notes land where the click's
    /// swing puts them (`FretboardDrill.takesSwing`), and light there.
    @MainActor
    func position(at now: Date, in engine: StandaloneMetronomeEngine, takesSwing: Bool = false) -> Double? {
        position(at: now, from: engine.stage.originBeat, bpm: engine.bpm, swing: takesSwing ? engine.clickGrid : nil)
    }

    /// The same, from the drill's first beat and the tempo. `nil` until that beat is heard: through the count-in, and while
    /// nothing plays.
    func position(at now: Date, from origin: Int, bpm: Int, swing grid: ClickGrid? = nil) -> Double? {
        guard beat >= origin else { return nil }
        let gone = min(1, max(0, now.timeIntervalSince(heardAt) * Double(max(1, bpm)) / 60))
        return Double(beat - origin) + (grid?.written(at: gone) ?? gone)
    }
}

extension ClickGrid {
    /// The place in a beat, as it's written, of what sounds `heard` of the way through it: swung, the *and* sounds late
    /// and is still written at a half. The other way about from `MetronomeTimeline.Beat.sample(ofPart:of:)`.
    func written(at heard: Double) -> Double {
        guard swings, heard > 0, heard < 1 else { return heard }
        // Sixteenths swing within each half of the beat, and eighths across the whole of it.
        let span = max(1, ticksPerBeat) % 4 == 0 ? 0.5 : 1.0
        let pair = (heard / span).rounded(.down)
        let into = heard / span - pair
        return (pair + (into < swing ? into / swing / 2 : 0.5 + (into - swing) / (1 - swing) / 2)) * span
    }
}
