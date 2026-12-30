import Foundation

/// One bar's chord as the player wrote it (ADR 0358 D1): its letter, its accidental and its type. Kept
/// as written, so B♭ stays B♭ until the player picks A♯.
struct LoopChord: Equatable, Hashable, Sendable {
    /// 0 = C … 6 = B.
    var letter: Int
    /// −1 flat, 0 natural, +1 sharp.
    var accidental: Int
    var quality: ChordGrip.Quality

    static let letters = ["C", "D", "E", "F", "G", "A", "B"]
    private static let naturals = [0, 2, 4, 5, 7, 9, 11]

    init(letter: Int, accidental: Int = 0, quality: ChordGrip.Quality = .major) {
        self.letter = min(6, max(0, letter))
        self.accidental = min(1, max(-1, accidental))
        self.quality = quality
    }

    /// A chord from a root's name as the app spells it ("B♭", "F♯"), or `nil` for text that isn't one.
    init?(rootName: String, quality: ChordGrip.Quality) {
        guard let first = rootName.first, let letter = Self.letters.firstIndex(of: String(first)) else {
            return nil
        }
        let rest = rootName.dropFirst()
        let accidental = rest == "♯" ? 1 : rest == "♭" ? -1 : rest.isEmpty ? 0 : nil
        guard let accidental else { return nil }
        self.init(letter: letter, accidental: accidental, quality: quality)
    }

    var pitchClass: Int { ((Self.naturals[letter] + accidental) % 12 + 12) % 12 }

    var rootName: String { Self.letters[letter] + (accidental < 0 ? "♭" : accidental > 0 ? "♯" : "") }

    /// "B♭m7", "F♯", "E7".
    var name: String { rootName + quality.nameSuffix }
}

/// The chords the metronome plays (ADR 0358 D1, D5): a loop of bars, one chord a bar or two (ADR 0372 D1),
/// with the band's key, what plays them and how (ADR 0362 D1, D2, ADR 0431). A chord can be empty: the chords rest.
/// The metronome's own: *Start from* copies a progression into it, and nothing here writes one back.
/// Pure, so every control on the Chords page is tested without a screen.
struct ChordLoop: Equatable, Sendable {

    /// The ceiling the redesign proposed: a 32-bar tune twice over.
    static let mostBars = 64

    /// Each bar: its chord, and a second from a later beat when it's split (ADR 0372).
    var bars: [LoopBar]
    /// The band's key, 0 = C: the key the chords are in, the note the drone holds and the key *Start
    /// from* writes a built-in in. Changing it moves every chord with it (`setKey`).
    var key: Int
    /// The keys' rhythm. The guitar keeps its own, so switching back finds each as it was left.
    var rhythm: ChordRhythm
    /// What plays the chords (ADR 0362 D1).
    var sound: ChordSound = .keys
    /// The guitar's rhythm, kept while the keys play (ADR 0362 D2).
    var guitarRhythm = ChordRhythm.guitarDefault
    /// **Yours**, the player's own eighths, the same whichever sound plays them (ADR 0431 D3).
    var own = OwnRhythm()

    /// The rhythm picked for the sound playing.
    var picked: ChordRhythm {
        get { sound == .keys ? rhythm : guitarRhythm }
        set { if sound == .keys { rhythm = newValue } else { guitarRhythm = newValue } }
    }

    /// Pick a rhythm for the sound playing. **Yours** starts as the strum it's picked over, in a meter it hasn't been set in.
    mutating func pick(_ choice: ChordRhythm, beatsPerBar beats: Int) {
        if choice == .own, !own.isSet(beatsPerBar: beats), let strum = picked.heard(beatsPerBar: beats).strum {
            own.set(OwnRhythm.slots(of: strum), beatsPerBar: beats)
        }
        picked = choice
    }

    /// The bar the rhythm playing writes, in a meter of `beats`: a strum, a pattern, or the player's own (ADR 0431 D1). `nil`
    /// for one played by a figure (`ChordFigure`), as every rhythm is in a meter it has no bar for. `bar` counts from where the
    /// chords came in.
    func strikes(beatsPerBar beats: Int, bar: Int = 0) -> [ChordStrike]? {
        let written = switch picked {
        case .own: own.strikes(beatsPerBar: beats)
        default: picked.pattern?.strikes(beatsPerBar: beats, bar: bar)
            ?? picked.heard(beatsPerBar: beats).strum?.strikes
        }
        guard var written else { return nil }
        let gain = level(of: written, eighths: OwnRhythm.slotCount(beatsPerBar: beats))
        for index in written.indices { written[index].gain = gain }
        return written
    }

    /// What a bar is turned up or down by, for every rhythm to play about as loud (ADR 0362 D2, ADR 0431 D7).
    private func level(of bar: [ChordStrike], eighths: Int) -> Float {
        switch sound {
        // Up-strums alone, which Reggae is, are across three strings and each 6 dB under a down-strum's.
        case .guitar: bar.allSatisfy { $0.stroke == .strumUp } ? GuitarStrumming.upsAloneGain : 1
        case .keys: KeysHands.isBusy(bar, eighths: eighths) ? KeysHands.busyGain : 1
        }
    }

    /// The first bars: I–V–vi–IV, in `key`.
    static func standard(key: Int, preference: NoteSpelling = .default) -> ChordLoop {
        var loop = ChordLoop(bars: [], key: key, rhythm: .default)
        _ = loop.fill(from: standardSteps, tonic: nil, preference: preference)
        return loop
    }

    static let standardSteps = [ProgressionStep(0), ProgressionStep(7), ProgressionStep(9, .minor),
                                ProgressionStep(5)]

    /// A minor drill's first bars (ADR 0369 D1): i–iv–i–v, so A minor's are Am–Dm–Am–Em.
    static let minorStartSteps = [ProgressionStep(0, .minor), ProgressionStep(5, .minor),
                                  ProgressionStep(0, .minor), ProgressionStep(7, .minor)]

    /// These bars as a minor drill starts them: i–iv–i–v in the same key, with the same sound and rhythm.
    func startingInMinor(preference: NoteSpelling = .default) -> ChordLoop {
        var minor = self
        _ = minor.fill(from: Self.minorStartSteps, tonic: nil, preference: preference)
        return minor
    }

    // MARK: - Bars

    /// Set how many bars the loop has, 1 to 64. A new bar repeats the last one, empty, split or not; taking
    /// bars away takes them from the end.
    mutating func setBarCount(_ count: Int) {
        let count = min(Self.mostBars, max(1, count))
        guard let last = bars.last else { return }
        if count < bars.count {
            bars.removeLast(bars.count - count)
        } else {
            bars += Array(repeating: last, count: count - bars.count)
        }
    }

    /// Give a bar its chord, or empty it with `nil`: the first chord (`part` 0), or a split bar's second
    /// (`part` 1, ADR 0372 D3).
    mutating func setChord(_ chord: LoopChord?, atBar index: Int, part: Int = 0) {
        guard bars.indices.contains(index) else { return }
        if part == 0 {
            bars[index].chord = chord
        } else if bars[index].split != nil {
            bars[index].split?.chord = chord
        }
    }

    /// **Split this bar** (ADR 0372 D3): a second chord from halfway, rounded up (D2), starting as a copy of
    /// the first. Nothing happens to a bar already split.
    mutating func split(bar index: Int, beatsPerBar: Int) {
        guard bars.indices.contains(index), bars[index].split == nil else { return }
        bars[index].split = LoopSplit(beat: LoopBar.splitBeat(beatsPerBar: beatsPerBar), chord: bars[index].chord)
    }

    /// **Join** (ADR 0372 D3): the bar is one chord again, its first.
    mutating func join(bar index: Int) {
        guard bars.indices.contains(index) else { return }
        bars[index].split = nil
    }

    /// Move a split bar's second chord to `beat` (from 0), between beat 2 and the bar's last (D2).
    mutating func setSplitBeat(_ beat: Int, atBar index: Int, beatsPerBar: Int) {
        guard bars.indices.contains(index), bars[index].split != nil else { return }
        bars[index].split?.beat = min(max(1, beatsPerBar - 1), max(1, beat))
    }

    /// **Clear:** every bar empty and whole, as many as there were, so the player fills in only the ones
    /// they want.
    mutating func clear() {
        bars = Array(repeating: LoopBar(), count: bars.count)
    }

    /// Whether any bar has a chord.
    var hasChords: Bool { bars.contains { $0.hasChord } }

    // MARK: - Start from

    /// Fill every bar from a progression: each step for as many bars as it holds, named in its key. A
    /// saved progression brings its own key (`tonic`); a built-in is written in the current one. Returns
    /// whether the progression was longer than 64 bars and only its start fitted.
    @discardableResult
    mutating func fill(from steps: [ProgressionStep], tonic: Int?, preference: NoteSpelling = .default) -> Bool {
        guard !steps.isEmpty else { return false }
        if let tonic { key = Self.pitchClass(tonic) }
        let progressionKey = ProgressionKey(tonic: key, isMinor: steps.readsAsMinor)
        var filled: [LoopBar] = []
        for step in steps {
            let chord = LoopChord(rootName: progressionKey.rootName(of: step, preference: preference),
                                  quality: step.quality)
                ?? LoopChord(letter: 0, quality: step.quality)
            filled += Array(repeating: LoopBar(chord), count: max(1, step.bars))
        }
        let cut = filled.count > Self.mostBars
        bars = Array(filled.prefix(Self.mostBars))
        return cut
    }

    // MARK: - Key

    /// **Key** (ADR 0358 D5): the band's key, and every chord moved into it, named for it, so the chords
    /// always read in the key the drone holds, a split bar's two. An empty bar stays empty. Which way round doesn't matter:
    /// the voicing picks each chord's register (D3), so only the names move.
    mutating func setKey(_ pitchClass: Int, preference: NoteSpelling = .default) {
        let target = Self.pitchClass(pitchClass)
        guard target != key else { return }
        transpose(by: target - key, preference: preference)
    }

    /// Move every chord, and the key with them, by `semitones`, and name the chords for the new key.
    private mutating func transpose(by semitones: Int, preference: NoteSpelling) {
        let oldKey = key
        let newKey = ProgressionKey(tonic: key + semitones, isMinor: steps.readsAsMinor)
        bars = bars.map { bar in
            bar.mapChords { chord in
                let step = ProgressionStep.from(rootPitchClass: chord.pitchClass, tonic: oldKey, quality: chord.quality)
                return LoopChord(rootName: newKey.rootName(of: step, preference: preference), quality: chord.quality)
                    ?? chord
            }
        }
        key = newKey.tonic
    }

    /// Each chord as a step from the key, a split bar's two in order and empty ones left out: how the
    /// chords read in it.
    var steps: [ProgressionStep] {
        bars.flatMap(\.chords).compactMap { chord in
            chord.map { ProgressionStep.from(rootPitchClass: $0.pitchClass, tonic: key, quality: $0.quality) }
        }
    }

    // MARK: - What the tile says

    /// The chords in order, a chord held across bars named once and empty bars left out, at most four:
    /// "A–E–F♯m–D", "A7–D7–A7–E7…"; "No chords" once every bar is empty.
    var chordsSummary: String {
        var names: [String] = []
        var previous: LoopChord?
        for chord in bars.flatMap(\.chords).compactMap({ $0 }) where chord != previous {
            names.append(chord.name)
            previous = chord
        }
        guard !names.isEmpty else { return "No chords" }
        let shown = names.prefix(Self.namedOnTile).joined(separator: "–")
        return names.count > Self.namedOnTile ? shown + "…" : shown
    }

    static let namedOnTile = 4

    /// What the Chords tile says in a meter of `beats`: "A–E–F♯m–D · Two-feel", or with the guitar strumming
    /// "A–E–F♯m–D · Folk".
    func summary(beatsPerBar beats: Int) -> String {
        chordsSummary + " · " + picked.heard(beatsPerBar: beats).label
    }

    static func pitchClass(_ value: Int) -> Int { ((value % 12) + 12) % 12 }
}

// MARK: - Kept as an app setting

extension LoopChord: Codable {
    private enum CodingKeys: String, CodingKey { case letter, accidental, quality }

    /// Tolerant, as a saved progression's steps are: a type this build doesn't know reads as major.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let quality = (try? container.decode(String.self, forKey: .quality))
            .flatMap(ChordGrip.Quality.init(rawValue:)) ?? .major
        self.init(letter: try container.decode(Int.self, forKey: .letter),
                  accidental: (try? container.decode(Int.self, forKey: .accidental)) ?? 0, quality: quality)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(letter, forKey: .letter)
        try container.encode(accidental, forKey: .accidental)
        try container.encode(quality.rawValue, forKey: .quality)
    }
}

extension ChordLoop: Codable {
    private enum CodingKeys: String, CodingKey { case bars, key, rhythm, sound, guitarRhythm, own }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // A bar saved before ADR 0372 is a chord or null; one since, `{chord, split}` (D8).
        let bars = try container.decode([LoopBar?].self, forKey: .bars).map { $0 ?? LoopBar() }
        guard !bars.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .bars, in: container, debugDescription: "No bars")
        }
        self.bars = Array(bars.prefix(Self.mostBars))
        key = Self.pitchClass(try container.decode(Int.self, forKey: .key))
        sound = (try? container.decode(ChordSound.self, forKey: .sound)) ?? .keys
        // A rhythm this build hasn't got, or that this sound isn't offered, reads as the one it starts on.
        let kept = { (key: CodingKeys, sound: ChordSound) in
            (try? container.decode(ChordRhythm.self, forKey: key)).flatMap { $0.isOffered(by: sound) ? $0 : nil }
        }
        rhythm = kept(.rhythm, .keys) ?? .default
        guitarRhythm = kept(.guitarRhythm, .guitar) ?? .guitarDefault
        own = (try? container.decode(OwnRhythm.self, forKey: .own)) ?? OwnRhythm()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bars, forKey: .bars)
        try container.encode(key, forKey: .key)
        try container.encode(rhythm, forKey: .rhythm)
        try container.encode(sound, forKey: .sound)
        try container.encode(guitarRhythm, forKey: .guitarRhythm)
        if !own.bars.isEmpty { try container.encode(own, forKey: .own) }
    }
}

// MARK: - Bars kept elsewhere (ADR 0364 D5)

extension ChordLoop {

    /// The same chords bar for bar, by what sounds (a root and a type, however it's spelled), as written
    /// or moved to another key, and each split on the same beat (ADR 0372 D7). Key moves a loop back in one
    /// tap, so a moved copy holds the same work; a copy whose key field differs but whose chords don't is the
    /// same too.
    func holdsTheSameBars(as other: ChordLoop) -> Bool {
        guard bars.count == other.bars.count else { return false }
        let moved = Self.pitchClass(other.key - key)
        return [0, moved].contains { shift in
            zip(bars, other.bars).allSatisfy { mine, theirs in
                mine.split?.beat == theirs.split?.beat && mine.chords.count == theirs.chords.count
                    && zip(mine.chords, theirs.chords).allSatisfy { Self.sounds($0, $1, shifted: shift) }
            }
        }
    }

    /// Two chords sound the same, `shift` semitones apart, or are both empty.
    private static func sounds(_ mine: LoopChord?, _ theirs: LoopChord?, shifted shift: Int) -> Bool {
        switch (mine, theirs) {
        case (nil, nil): true
        case let (mine?, theirs?):
            mine.quality == theirs.quality && pitchClass(mine.pitchClass + shift) == theirs.pitchClass
        default: false
        }
    }

    /// Whether loading `incoming` over these bars would throw away chords kept nowhere else, so loading
    /// asks first (ADR 0364 D5). Not when nothing replaces them (a preset with no band leaves the bars as
    /// they are, D4), when they are empty or the starting I–V–vi–IV in their key, when `incoming` holds
    /// them already, or when one of `kept` (every preset's bars) does.
    func wouldBeLost(loading incoming: ChordLoop?, keptIn kept: [ChordLoop]) -> Bool {
        guard let incoming, hasChords else { return false }
        if holdsTheSameBars(as: incoming) || holdsTheSameBars(as: .standard(key: key)) { return false }
        return !kept.contains { holdsTheSameBars(as: $0) }
    }
}
