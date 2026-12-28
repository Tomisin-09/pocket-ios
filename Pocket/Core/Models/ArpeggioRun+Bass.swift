import Foundation

// MARK: - Bass generation + instrument-aware accessors (ADR 0116 Slice 3)

extension ArpeggioRun {
    /// The rendered drill for a given **instrument** (ADR 0116) — guitar routes to `expanded(beatsPerBar:)`
    /// above; bass lays a 2-octave `BassNeckLayout` box of the chord tones on the four strings. The stored
    /// recipe is unchanged — instrument comes from the owning `Exercise`. Either way a run that rests ends
    /// in rest slots to the bar line of `beatsPerBar`, the exercise's bar (ADR 0367 D1).
    func expanded(instrument: Instrument, beatsPerBar: Int) -> FretboardDrill {
        guard instrument != .guitar else { return expanded(beatsPerBar: beatsPerBar) }
        return FretboardDrill(notesPerBeat: notesPerBeat,
                              notes: bassSequence(openMidi: instrument.engineOpenMidi).map { Optional($0) },
                              stringCount: instrument.stringCount,
                              rootPitchClass: rootPitchClass,
                              openMidi: instrument.engineOpenMidi,
                              keySpelling: keySpelling)
            .comingHome(resting: homing.bassSequence(openMidi: instrument.engineOpenMidi).count)
            .resting(repeats, beatsPerBar: beatsPerBar)
    }

    /// The line under the editor's Repeats row (ADR 0367 D8): what the rest comes to on `instrument` in a
    /// bar of `beatsPerBar`. `nil` going straight on.
    func repeatsLine(instrument: Instrument, beatsPerBar: Int) -> String? {
        let slots = instrument == .guitar ? sequence.count : bassSequence(openMidi: instrument.engineOpenMidi).count
        return repeats.line(afterSlots: slots, notesPerBeat: notesPerBeat, beatsPerBar: beatsPerBar)
    }

    /// The bass 2-octave chord-tone box for this run's quality + key on `openMidi` — the same
    /// `BassNeckLayout.box` the scales use, filtered to the chord tones instead of a scale (an arpeggio is
    /// just a smaller tone set).
    func bassBoxNotes(openMidi: [Int]) -> [FretNote] {
        BassNeckLayout.box(offsets: quality.degrees.sorted(),
                           root: rootPitchClass, openMidi: openMidi)
    }

    /// One played cycle on bass — the box, then (when `roundTrip`) an up-and-back descent omitting the
    /// shared peak/start (mirrors the guitar `sequence`), keeping the start when the run rests (ADR 0367
    /// D2). Bass arpeggios are box-only; `octaves` is folded into the box's two-octave span.
    func bassSequence(openMidi: [Int]) -> [FretNote] {
        let ascent = bassBoxNotes(openMidi: openMidi)
        guard roundTrip else { return ascent }
        return ascent + repeats.descentIndices(ascentCount: ascent.count).map { ascent[$0] }
    }

    /// How many neck positions the editor offers for `instrument` — the five CAGED boxes, or bass's single
    /// canonical box (ADR 0116).
    func positionCount(for instrument: Instrument) -> Int {
        instrument == .guitar ? positionCount : BassNeckLayout.positionCount
    }

    /// The position label for `instrument` — the guitar box's root anchor, or the bass box's.
    func positionLabel(for instrument: Instrument) -> String {
        guard instrument != .guitar else { return positionLabel }
        let openMidi = instrument.engineOpenMidi
        return BassNeckLayout.rootAnchor(in: bassBoxNotes(openMidi: openMidi),
                                         root: rootPitchClass, openMidi: openMidi)
    }

    /// Whether the current position is the flagship box for `instrument` — the single bass box always is.
    func isMostCommon(for instrument: Instrument) -> Bool {
        instrument == .guitar ? isMostCommon : true
    }

    /// The lowest fretted fret of the run for `instrument` — shown as "from fret N".
    func anchorFret(for instrument: Instrument) -> Int {
        guard instrument != .guitar else { return anchorFret }
        return bassBoxNotes(openMidi: instrument.engineOpenMidi).map(\.fret).filter { $0 > 0 }.min() ?? 1
    }
}
