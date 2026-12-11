import Foundation

// The strum, chord and beat-row content of a drill, held to its editors' ranges (ADR 0356 D7). The
// rules and why they are applied where content is read are on `DrillContentLimits`.

extension StrumPattern {
    /// A strum pattern with its rate and its length held.
    var held: StrumPattern {
        var pattern = self
        pattern.slotsPerBeat = slotsPerBeat.clamped(to: DrillContentLimits.notesPerBeat)
        pattern.slots = Array(slots.prefix(DrillContentLimits.mostSlots))
        return pattern
    }
}

extension ChordVoicing {
    /// One fret a string, on the neck or muted (`nil`); a finger 1 to 4 or none. A finger no hand has
    /// reads as no finger shown, rather than as a different finger.
    var held: ChordVoicing {
        typealias Limits = DrillContentLimits
        var voicing = self
        voicing.frets = frets.prefix(Limits.mostStrings).map { $0.map { $0.clamped(to: Limits.frets) } }
        voicing.fingers = fingers.map { fingers in
            fingers.prefix(Limits.mostStrings).map { $0.flatMap { Limits.fingers.contains($0) ? $0 : nil } }
        }
        return voicing
    }
}

extension ChordProgression {
    /// A progression with its chords, each chord's beats and its key held.
    var held: ChordProgression {
        typealias Limits = DrillContentLimits
        var progression = self
        progression.changes = changes.prefix(Limits.mostChords).map { change in
            var held = change
            held.voicing = change.voicing.held
            held.beats = change.beats.clamped(to: Limits.beatsPerChord)
            return held
        }
        progression.keyRoot = keyRoot.map(Limits.pitchClass)
        return progression
    }
}

extension StrumChordSheet {
    /// Its strum pattern and its progression, each held.
    var held: StrumChordSheet {
        var sheet = self
        sheet.strumPattern = strumPattern.held
        sheet.chordProgression = chordProgression.held
        return sheet
    }
}

extension MetronomeSetup {
    /// A beat row and a grouping each kept whole or not at all: a row longer than any bar, or a group
    /// of a size no bar has, is dropped, and the meter plays its own (as `beatStates(for:)` and
    /// `grouping(for:)` already do for a row that doesn't fit). Cut or clamped, either could come to
    /// fit a meter it was never written for. Whether a kept one fits is still the meter's call; this
    /// only keeps that check from adding numbers it can't.
    var held: MetronomeSetup {
        let bar = DrillContentLimits.beatsInABar
        var setup = self
        setup.beats = beats.flatMap { $0.count <= bar.upperBound ? $0 : nil }
        setup.grouping = grouping.flatMap { groups in
            groups.count <= bar.upperBound && groups.allSatisfy(bar.contains) ? groups : nil
        }
        return setup
    }
}
