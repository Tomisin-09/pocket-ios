import Foundation

/// The name the New exercise form fills in from the options (ADR 0334). The field holds it as real
/// text, follows the options while the player leaves it alone, and stops the moment they type over it.
///
/// **Short style (D1):** what the exercise is and where it sits, joined by `·`. A part is added only
/// when it isn't the default (a sequence, a layout, a string span, a climb). Rhythm and up-and-back
/// stay out: the run screen shows those. **Where it sits (D2)** is the fret the editor already shows
/// beside the root (*Root on low E · Fret 5* → `fret 5`), never a box number (ADR 0091).
///
/// A template with nothing to describe (Basic, Rhythm, Ear training, Theory, Your own practice, and
/// any drill drawn by hand) gets no suggestion, so its field stays empty and required (D3). Pure and
/// SwiftUI-free, so every rule here is unit-tested.
enum SuggestedExerciseName {
    /// What joins the parts of a name.
    static let separator = " · "

    /// The most chord names a name lists before it trails off with `…`.
    static let maxChordsNamed = 4

    // MARK: - Following (D4)

    /// What the field holds after the suggestion moves from `old` to `new`. It follows while it still
    /// reads the old suggestion, or is empty, since clearing a name brings the suggestion back (as a
    /// cleared take name brings its number back, ADR 0307). Anything else the player typed is kept.
    static func follow(_ current: String, from old: String?, to new: String?) -> String {
        let isEmpty = current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return isEmpty || current == old ? (new ?? "") : current
    }

    // MARK: - One payload

    /// The one payload a template authors on the form, which is what its name is read from.
    enum Source: Equatable {
        case fretboard(FretboardContent)
        case strum(StrumPattern)
        case chords(ChordProgression)
        case strumChords(StrumChordSheet)
    }

    /// The suggestion for the payload the form will create, or `nil` when there's nothing to read (D3).
    static func suggestion(for source: Source?, instrument: Instrument, preference: NoteSpelling) -> String? {
        switch source {
        case .fretboard(let content)?: return name(for: content, instrument: instrument, preference: preference)
        case .strum(let pattern)?: return name(for: pattern)
        case .chords(let progression)?: return name(for: progression)
        case .strumChords(let sheet)?: return name(for: sheet)
        case nil: return nil
        }
    }

    static func name(for content: FretboardContent, instrument: Instrument, preference: NoteSpelling) -> String? {
        switch content {
        case .scale(let run): return name(for: run, instrument: instrument)
        case .arpeggio(let run): return name(for: run, instrument: instrument)
        case .triads(let run): return name(for: run, preference: preference)
        case .run(let run): return name(for: run, instrument: instrument)
        // A drill drawn by hand has no options to read (D3).
        case .custom: return nil
        }
    }

    // MARK: - Scales and arpeggios

    /// `A minor pentatonic · fret 5`, `… · skip one`, `D Dorian · 3 per string · pattern 2`. Bass has one
    /// box per key and no other layout (ADR 0116), so a bass scale always reads as a box.
    static func name(for run: ScaleRun, instrument: Instrument) -> String {
        var parts = ["\(run.rootName) \(sentenceCase(run.scale.displayName))"]
        if instrument != .guitar {
            parts.append(neckPlace(notes: run.bassBoxNotes(openMidi: instrument.engineOpenMidi),
                                   root: run.rootPitchClass, instrument: instrument))
        } else {
            switch run.layout {
            case .box: parts.append(neckPlace(notes: run.positionNotes, root: run.rootPitchClass,
                                              instrument: instrument))
            case .extended: parts += ["extended", "\(run.extendedShape.shapeLetter) shape"]
            case .threePerString: parts += ["3 per string", "pattern \(run.position)"]
            }
        }
        if let sequence = run.sequenceName(on: instrument) { parts.append(lowercasedFirst(sequence)) }
        return parts.joined(separator: separator)
    }

    /// `A minor 7 arpeggio · fret 5`, `… · groups of 3`.
    static func name(for run: ArpeggioRun, instrument: Instrument) -> String {
        let notes = instrument == .guitar ? run.boxNotes : run.bassBoxNotes(openMidi: instrument.engineOpenMidi)
        var parts = ["\(run.rootName) \(run.quality.displayName.lowercased()) arpeggio",
                     neckPlace(notes: notes, root: run.rootPitchClass, instrument: instrument)]
        if let sequence = run.sequenceName(on: instrument) { parts.append(lowercasedFirst(sequence)) }
        return parts.joined(separator: separator)
    }

    /// Where a box sits, as the editor's position label says it: the fret of its lowest root, `open`
    /// when that root is an open string, or the lowest fretted note when the box holds no root (a
    /// one-octave trim can drop it), as `rootAnchor` falls back.
    static func neckPlace(notes: [FretNote], root: Int, instrument: Instrument) -> String {
        let anchor = instrument == .guitar
            ? CAGEDShape.rootAnchorNote(in: notes, root: root)
            : BassNeckLayout.rootAnchorNote(in: notes, root: root, openMidi: instrument.engineOpenMidi)
        guard let anchor else {
            return "fret \(notes.map(\.fret).filter { $0 > 0 }.min() ?? notes.map(\.fret).min() ?? 1)"
        }
        return anchor.fret == 0 ? "open" : "fret \(anchor.fret)"
    }

    // MARK: - Triads

    /// The editor's own title, then the strings and, when the run keeps to a range, the frets:
    /// `Triads in C major · G-B-e`, `C triads · D-G-B · frets 5–8`, `I–V–vi–IV in G major · G-B-e`.
    static func name(for run: TriadRun, preference: NoteSpelling) -> String {
        let title: String
        if run.playedProgression == nil, run.source == .oneChord {
            // The editor's "C on three strings" repeats what the strings part says; the chord's triads
            // name the same thing.
            title = "\(TriadRun.Chord.keysOwnName(of: run, preference: preference)) triads"
        } else {
            title = run.title(preference: preference)
        }
        var parts = [title, run.strings.label]
        if run.placement == .stayInFrets { parts.append("frets \(run.lowFret)–\(run.highFret)") }
        return parts.joined(separator: separator)
    }

    // MARK: - Runs (warm-up, picking, legato, fingerstyle)

    /// `1-3-2-4 · fret 5`, with the strings when the run doesn't cross the neck low to high, and
    /// `climbing` or `diagonal` when the shape moves. `nil` for an empty finger pattern, which Create
    /// refuses anyway.
    static func name(for run: FretboardRun, instrument: Instrument) -> String? {
        guard !run.fingers.isEmpty else { return nil }
        let strings = instrument.stringCount
        let placed = run.stringClamped(to: strings)
        var parts = [placed.fingers.map(String.init).joined(separator: "-"), "fret \(placed.baseFret)"]
        if placed.fromString != strings - 1 || placed.toString != 0 {
            parts.append("\(stringName(placed.fromString, of: strings)) to \(stringName(placed.toString, of: strings))")
        }
        if placed.fretShiftPerPass != 0, placed.passCount > 1 { parts.append("climbing") }
        if placed.fretShiftPerString != 0 { parts.append("diagonal") }
        return parts.joined(separator: separator)
    }

    static func stringName(_ string: Int, of count: Int) -> String {
        count == 6 ? CAGEDShape.stringName(string) : BassNeckLayout.stringName(string, of: count)
    }

    // MARK: - Chords and strumming

    /// `G–C–D changes`; five or more chords trail off: `G–C–D–Em… changes`. `nil` with no chord placed.
    static func name(for progression: ChordProgression) -> String? {
        chordList(progression).map { "\($0) changes" }
    }

    /// `Folk strum` for a groove from the presets, else the strokes beat by beat: `D DU U DU strum`.
    /// `nil` for a groove with no stroke in it.
    static func name(for pattern: StrumPattern) -> String? {
        if let preset = presetName(of: pattern) { return preset }
        return strokes(of: pattern).map { "\($0) strum" }
    }

    /// `G–C–D · Folk strum` with a preset groove, `G–C–D strum` with the player's own. `nil` until a
    /// chord is placed, which Create needs anyway.
    static func name(for sheet: StrumChordSheet) -> String? {
        guard let chords = chordList(sheet.chordProgression) else { return nil }
        if let preset = presetName(of: sheet.strumPattern) { return chords + separator + preset }
        return "\(chords) strum"
    }

    /// The chords in order, a chord held over twice named once, with a voicing's note in brackets left
    /// off (`Fmaj7 (no barre)` → `Fmaj7`).
    static func chordList(_ progression: ChordProgression) -> String? {
        var names: [String] = []
        for change in progression.changes {
            let name = chordSymbol(change.voicing.name)
            if !name.isEmpty, names.last != name { names.append(name) }
        }
        guard !names.isEmpty else { return nil }
        let listed = names.prefix(maxChordsNamed).joined(separator: "–")
        return names.count > maxChordsNamed ? listed + "…" : listed
    }

    static func chordSymbol(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasSuffix(")"), let open = trimmed.range(of: " (", options: .backwards) else { return trimmed }
        return String(trimmed[..<open.lowerBound])
    }

    /// The name each built-in groove (`StrumPattern.presets`) goes by in an exercise name. A test holds
    /// this to the preset list, so a new preset can't arrive without one.
    static let presetNames: [(pattern: StrumPattern, name: String)] = [
        (.folk, "Folk strum"),
        (.downUpEighths, "Down-up eighths"),
        (.offbeatUps, "Reggae offbeat"),
        (.boomChick, "Boom-chick"),
        (.syncopatedMute, "Syncopated mute")
    ]

    /// A preset's name when `pattern` is that preset as the editor drops it in: resized to the bar.
    static func presetName(of pattern: StrumPattern) -> String? {
        let beats = pattern.slotCount / max(1, pattern.slotsPerBeat)
        return presetNames.first { preset in
            preset.pattern.resized(slotsPerBeat: preset.pattern.slotsPerBeat, beatsPerBar: beats) == pattern
        }?.name
    }

    /// The strokes beat by beat, `D` down, `U` up, `x` a mute; a rest leaves its beat shorter, and a beat
    /// of rests is skipped. `nil` when nothing is struck.
    static func strokes(of pattern: StrumPattern) -> String? {
        let perBeat = max(1, pattern.slotsPerBeat)
        let beats = stride(from: 0, to: pattern.slots.count, by: perBeat).map { start in
            pattern.slots[start..<min(start + perBeat, pattern.slots.count)].compactMap { slot -> String? in
                switch slot.direction {
                case .down: return "D"
                case .up: return "U"
                case .mute: return "x"
                case .rest: return nil
                }
            }.joined()
        }.filter { !$0.isEmpty }
        return beats.isEmpty ? nil : beats.joined(separator: " ")
    }

    // MARK: - Casing

    /// The modes keep their capital, being named after places; every other word of a scale's name goes
    /// lower case, as names are written in sentence case (`Phrygian Dominant` → `Phrygian dominant`).
    static let properNouns: Set<String> = ["dorian", "phrygian", "lydian", "mixolydian", "locrian"]

    static func sentenceCase(_ name: String) -> String {
        name.split(separator: " ", omittingEmptySubsequences: false).map { word in
            let lower = word.lowercased()
            return properNouns.contains(lower) ? lower.prefix(1).uppercased() + lower.dropFirst() : lower
        }.joined(separator: " ")
    }

    static func lowercasedFirst(_ text: String) -> String {
        text.prefix(1).lowercased() + text.dropFirst()
    }
}
