import Foundation

/// **A drill's chords as the band's bars** (ADR 0369 D2): a chord drill's changes as they're held, a
/// triads run's chords by the notes each plays, an arpeggio's one chord, laid out a beat at a time and read
/// bar by bar into a `ChordLoop` the band can follow. Or why it can't be: a change between two beats, a bar
/// with more than two chords (ADR 0372 D1), or more than 64 bars before the chords come round.
///
/// Pure and Foundation-only (AGENTS.md), so which drills can be followed is tested without audio.
enum DrillHarmony: Equatable, Sendable {
    /// The drill names no chords: a scale, a picking run, a strum drill, a drawn drill.
    case none
    /// The band can follow it: its chords as a loop of bars, in its key.
    case loop(ChordLoop)
    /// It has chords the band can't follow, and why (D2).
    case cannotFollow(Reason)

    enum Reason: Equatable, Sendable {
        /// A chord changes between two beats.
        case offTheBeat
        /// A bar holds more than two chords.
        case moreThanTwoInABar
        /// The chords come round only after more than 64 bars.
        case tooLong

        /// The Chords page's line under the dimmed switch (D2).
        var words: String {
            switch self {
            case .offTheBeat:
                "This drill changes chord between beats, and the band changes only on a beat."
            case .moreThanTwoInABar:
                "This drill changes chord more than twice in a bar, and the band plays at most two."
            case .tooLong:
                "This drill's chords take more than \(ChordLoop.mostBars) bars to come round, more than the band holds."
            }
        }
    }

    /// The loop to follow, if there is one.
    var followed: ChordLoop? {
        if case .loop(let loop) = self { return loop }
        return nil
    }

    /// Whether the drill has chords of its own, followable or not.
    var hasChords: Bool { self != .none }

    // MARK: - Beats into bars

    /// One chord and the beats it holds.
    struct Held: Equatable, Sendable {
        var root: Int
        var quality: ChordGrip.Quality
        var beats: Int
    }

    /// The band's loop from chords held for whole beats, round and round until the chords and the bar
    /// line start together (a 6-beat progression in 4/4 is played twice, 3 bars). Named in `key`, as the
    /// band's key names its chords (ADR 0358 D5), and played by the keys.
    static func loop(_ held: [Held], beatsPerBar: Int, key: Int,
                     preference: NoteSpelling = .default) -> DrillHarmony {
        let chords = held.filter { $0.beats > 0 }
        guard !chords.isEmpty else { return .none }
        let perBeat = chords.flatMap { Array(repeating: $0, count: $0.beats) }
        return loop(perBeat: perBeat, beatsPerBar: beatsPerBar, key: key, preference: preference)
    }

    /// The same from a chord for every beat of one time round. A beat with no chord holds the one before
    /// it, so a run's rest keeps the harmony sounding.
    static func loop(perBeat: [Held?], beatsPerBar: Int, key: Int, preference: NoteSpelling = .default)
        -> DrillHarmony {
        let beatsPerBar = max(1, beatsPerBar)
        guard let firstChord = perBeat.first(where: { $0 != nil }) ?? nil else { return .none }
        var carried = firstChord
        let cycle: [Held] = perBeat.map { chord in
            if let chord { carried = chord }
            return carried
        }
        let length = lcm(cycle.count, beatsPerBar)
        let barCount = length / beatsPerBar
        guard barCount <= ChordLoop.mostBars else { return .cannotFollow(.tooLong) }
        let tonic = ChordLoop.pitchClass(key)
        let steps = cycle.map { ProgressionStep.from(rootPitchClass: $0.root, tonic: tonic, quality: $0.quality) }
        let progressionKey = ProgressionKey(tonic: tonic, isMinor: steps.readsAsMinor)
        let named = steps.map { step in
            LoopChord(rootName: progressionKey.rootName(of: step, preference: preference), quality: step.quality)
                ?? LoopChord(letter: 0, quality: step.quality)
        }
        var bars: [LoopBar] = []
        for bar in 0..<barCount {
            let beats = (0..<beatsPerBar).map { named[(bar * beatsPerBar + $0) % named.count] }
            let changes = (1..<max(1, beatsPerBar)).filter { beats[$0] != beats[$0 - 1] }
            guard changes.count <= 1 else { return .cannotFollow(.moreThanTwoInABar) }
            var loopBar = LoopBar(beats[0])
            if let beat = changes.first { loopBar.split = LoopSplit(beat: beat, chord: beats[beat]) }
            bars.append(loopBar)
        }
        return .loop(ChordLoop(bars: bars, key: tonic, rhythm: .default))
    }

    private static func lcm(_ lhs: Int, _ rhs: Int) -> Int {
        var (high, low) = (max(lhs, rhs), min(lhs, rhs))
        while low > 0 { (high, low) = (low, high % low) }
        return high == 0 ? 0 : lhs / high * rhs
    }
}

// MARK: - Reading a chord

extension DrillHarmony.Held {
    /// A voicing's chord: its root, the lowest note, and its quality read from its notes as the chord
    /// namer reads them (ADR 0093). `nil` for a voicing that sounds nothing.
    init?(_ voicing: ChordVoicing, beats: Int) {
        guard let root = voicing.rootPitchClass else { return nil }
        let intervals = Set(voicing.pitchClasses.map { (($0 - root) % 12 + 12) % 12 })
        let named = ChordQuality.catalog.filter { $0.intervals == intervals }.min { $0.rarity < $1.rarity }
        self.init(root: root, quality: Self.quality(suffix: named?.suffix, intervals: intervals), beats: beats)
    }

    /// The band's nearest quality to a chord's name: its own where it has one, an *add9* as major, a *6/9*
    /// as a sixth, and a name it doesn't know by its third.
    static func quality(suffix: String?, intervals: Set<Int> = []) -> ChordGrip.Quality {
        if let suffix, let own = ChordGrip.Quality.allCases.first(where: { $0.nameSuffix == suffix }) { return own }
        switch suffix {
        case "add9": return .major
        case "madd9": return .minor
        case "6/9": return .sixth
        default: return intervals.contains(3) && !intervals.contains(4) ? .minor : .major
        }
    }
}

extension ArpeggioQuality {
    /// The band's chord for an arpeggio: its own, or the nearest it voices.
    var bandQuality: ChordGrip.Quality {
        switch self {
        case .major: .major
        case .minor: .minor
        case .majorSeventh: .maj7
        case .minorSeventh: .min7
        case .dominantSeventh, .dominantSeventhFlatFive: .dom7
        case .minorMajorSeventh: .minMaj7
        case .halfDiminished: .min7flat5
        case .dominantSeventhSharpFive: .dom7sharp5
        case .diminishedSeventh: .dim7
        case .dominantSeventhFlatNine: .dom7flat9
        case .dominantSeventhSharpNine: .dom7sharp9
        }
    }
}
