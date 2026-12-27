import Foundation

/// **An exercise's band** (ADR 0368): the click's switch and level and every part's settings, kept in the
/// setup payload's `band` key as a preset keeps a band (D10, ADR 0364 D9). Read and written only here.
extension Exercise {

    /// The band it plays: as stored, or the band every exercise starts with, the click alone at full
    /// (D6). Read as an exercise keeps it (`BandSetup.forExercise`): the click on unless another part plays.
    var band: BandSetup { metronomeSetup?.band.map(asKept) ?? .exerciseStart }

    /// Store a band (D10), as an exercise keeps it: the click on unless another part plays (D5, ADR 0369
    /// D7). Left out while it's the band a new exercise starts with, so an exercise nobody gave a band
    /// stores nothing new; written over what's there, so keys this build doesn't know survive.
    ///
    /// Not written at all when it's the band already read: every Start writes the setup, and a band a
    /// later build kept, with parts this build doesn't play on an exercise, would otherwise lose them to
    /// a run that changed nothing.
    func setBand(_ band: BandSetup) {
        let kept = asKept(band)
        guard kept != self.band else { return }
        var setup = metronomeSetup ?? MetronomeSetup()
        setup.band = kept == .exerciseStart ? nil : kept
        metronomeSetupPayload = MetronomeSetup.payload(setup, over: metronomeSetupPayload)
    }

    private func asKept(_ band: BandSetup) -> BandSetup {
        band.forExercise(beatsPerBar: beatsPerBar, hasNotes: fretboardDrill.flatMap(DrillLine.init) != nil)
    }

    /// The key the drill marks, which its drone follows (D4): a scale or arpeggio run's root, a triad
    /// run's key, a drawn drill's root. `nil` for a drill that marks none, as a picking run, and for every
    /// exercise that isn't a fretboard drill. Read off the drill as the board draws it, so the drone and
    /// the board can't disagree; that expands the drill, so the run screen reads it when the drill changes,
    /// not on every draw.
    var drillKey: Int? { fretboardDrill?.rootPitchClass }

    /// Whether the drill is minor, which a loop of its own starts in (ADR 0369 D1): it marks a root and
    /// plays the minor third above it, not the major. Expands the drill, as `drillKey` does.
    var drillReadsAsMinor: Bool { fretboardDrill?.readsAsMinor ?? false }
}

extension FretboardDrill {

    /// It marks a root and plays the minor third above it and not the major: a minor scale, a minor
    /// pentatonic, the blues, a minor arpeggio. A scale with both thirds, or neither, isn't.
    var readsAsMinor: Bool {
        guard let root = rootPitchClass else { return false }
        let intervals = Set(notes.compactMap { $0 }.map { (((pitchClass(of: $0) - root) % 12) + 12) % 12 })
        return intervals.contains(3) && !intervals.contains(4)
    }
}

// MARK: - The drill's chords (ADR 0369)

extension Exercise {

    /// The drill's own chords as the band would follow them (D1, D2), in a bar of `beatsPerBar`: a chord
    /// drill's or Chords & Strum's progression, a triads run's chords, an arpeggio's one chord. `.none` for
    /// a drill that names no chords. Read off the drill each time and never stored, so *Edit shape*
    /// changes what the band plays; like `drillKey`, it expands the drill, so it's read when the drill
    /// or the meter changes.
    func drillHarmony(beatsPerBar: Int, preference: NoteSpelling = .default) -> DrillHarmony {
        switch kind {
        case .chords:
            chordProgression.map { DrillHarmony.of($0, beatsPerBar: beatsPerBar, preference: preference) } ?? .none
        case .strumChords:
            strumChordSheet.map {
                DrillHarmony.of($0.chordProgression, beatsPerBar: beatsPerBar, preference: preference)
            } ?? .none
        case .fretboard:
            fretboardHarmony(beatsPerBar: beatsPerBar, preference: preference)
        default:
            .none
        }
    }

    private func fretboardHarmony(beatsPerBar: Int, preference: NoteSpelling) -> DrillHarmony {
        switch fretboardContent {
        case .arpeggio(let run):
            let chord = DrillHarmony.Held(root: run.rootPitchClass, quality: run.quality.bandQuality,
                                          beats: max(1, beatsPerBar))
            return DrillHarmony.loop([chord], beatsPerBar: beatsPerBar, key: run.rootPitchClass,
                                     preference: preference)
        case .triads:
            guard let drill = fretboardDrill else { return .none }
            return DrillHarmony.of(drill, beatsPerBar: beatsPerBar, preference: preference)
        default:
            return .none
        }
    }
}

extension DrillHarmony {
    /// A chord drill's progression: each change for the beats it's held. A voicing that sounds nothing
    /// holds the chord before it.
    static func of(_ progression: ChordProgression, beatsPerBar: Int,
                   preference: NoteSpelling = .default) -> DrillHarmony {
        let perBeat: [Held?] = progression.changes.flatMap { change in
            Array(repeating: Held(change.voicing, beats: 1), count: max(1, change.beats))
        }
        return loop(perBeat: perBeat, beatsPerBar: beatsPerBar, key: progression.resolvedKeyRoot,
                    preference: preference)
    }

    /// A triads run's chords (ADR 0313), by the notes each plays: a chord must start on a beat, and the
    /// run must come round on one.
    static func of(_ drill: FretboardDrill, beatsPerBar: Int, preference: NoteSpelling = .default) -> DrillHarmony {
        guard let chords = drill.chords, !chords.isEmpty, drill.noteCount > 0 else { return .none }
        let perBeat = max(1, drill.notesPerBeat)
        guard drill.noteCount % perBeat == 0,
              chords.allSatisfy({ $0.slots.lowerBound % perBeat == 0 }) else { return .cannotFollow(.offTheBeat) }
        let beats: [Held?] = (0..<drill.noteCount / perBeat).map { beat in
            drill.chordIndex(at: beat * perBeat).map { index in
                let chord = chords[index]
                return Held(root: chord.root, quality: Held.quality(suffix: chord.suffix), beats: 1)
            }
        }
        return loop(perBeat: beats, beatsPerBar: beatsPerBar, key: drill.rootPitchClass ?? chords[0].root,
                    preference: drill.keySpelling ?? preference)
    }
}
