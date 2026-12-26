import Foundation

// MARK: - Bass generation + instrument-aware accessors (ADR 0116 Slice 3)

extension ScaleRun {
    /// The rendered drill for a given **instrument** — the single seam the run screen and previews call
    /// once bass exists (ADR 0116). Guitar routes to `expanded(beatsPerBar:)` in `ScaleRun.swift` (the
    /// golden path); bass lays a 2-octave `BassNeckLayout` box on the instrument's four strings. The stored
    /// recipe is unchanged — instrument comes from the owning `Exercise`, not the payload. Either way a run
    /// that rests ends in rest slots to the bar line of `beatsPerBar`, the exercise's bar (ADR 0367 D1).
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

    /// The bass 2-octave box for this run's scale + key on `openMidi`, box layout only (bass declares the
    /// diagonal / 3-notes-per-string layouts guitar-only). Blues/bebop passing tones need no special
    /// handling here: they already live in `scale.intervals`, so the tone ladder includes them.
    func bassBoxNotes(openMidi: [Int]) -> [FretNote] {
        BassNeckLayout.box(offsets: ScaleNeckLayout.toneOffsets(scale),
                           root: rootPitchClass, openMidi: openMidi)
    }

    /// One played cycle on bass — the box trimmed to `octaves` (the lower or upper octave for one, ADR 0338),
    /// reordered by the sequence pattern, then an up-and-back descent that omits the shared peak/start
    /// (mirrors the guitar `sequenceWithGroups`, minus the box-focus groups a bass box doesn't carry). A run
    /// that rests keeps the start, so it comes home before the rest (ADR 0367 D2).
    func bassSequence(openMidi: [Int]) -> [FretNote] {
        let box = BoxOctave.trimmed(bassBoxNotes(openMidi: openMidi), toOctaves: octaves, keeping: oneOctave,
                                    pitch: { BassNeckLayout.midi($0, openMidi: openMidi) })
        let (ascent, _) = sequencePattern.apply(to: box, groups: nil)
        guard roundTrip else { return ascent }
        return ascent + repeats.descentIndices(ascentCount: ascent.count).map { ascent[$0] }
    }

    /// How many neck positions the editor offers for `instrument` — the guitar layout's count, or bass's
    /// single canonical box (ADR 0116). Drives the position stepper's range.
    func positionCount(for instrument: Instrument) -> Int {
        instrument == .guitar ? positionCount : BassNeckLayout.positionCount
    }

    /// The player-facing position label for `instrument` — the guitar `positionLabel`, or the bass box's
    /// root anchor ("root: open E").
    func positionLabel(for instrument: Instrument) -> String {
        guard instrument != .guitar else { return positionLabel }
        let openMidi = instrument.engineOpenMidi
        return BassNeckLayout.rootAnchor(in: bassBoxNotes(openMidi: openMidi),
                                         root: rootPitchClass, openMidi: openMidi)
    }

    /// Whether the current position is the flagship "most-common" box for `instrument` — the single bass
    /// box always is.
    func isMostCommon(for instrument: Instrument) -> Bool {
        instrument == .guitar ? isMostCommon : true
    }

    /// The lowest fretted fret of the run for `instrument` — shown as "from fret N" in the subtitle.
    func anchorFret(for instrument: Instrument) -> Int {
        guard instrument != .guitar else { return anchorFret }
        return bassBoxNotes(openMidi: instrument.engineOpenMidi).map(\.fret).filter { $0 > 0 }.min() ?? 1
    }
}
