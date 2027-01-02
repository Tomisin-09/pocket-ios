import SwiftUI

/// The **arpeggio library editor** (ADR 0065 build 2, Slice 3) — the arpeggio sibling of
/// `ScaleRunEditor`. Arpeggios are *picked*, not placed: choose a **quality** (major, minor, maj7,
/// min7, dominant 7), a **root**, a **position** (one of the five CAGED boxes), and **octaves**, and
/// the generator lays the chord-tone box out and walks it. A live preview shows the run before it's
/// saved; "up and back" and the rhythm (Advanced, default quarters) round it out.
///
/// **Several Form rows, not one** (ADR 0293 D1), for the reason given on `ScaleRunEditor`: opening
/// **Advanced** inserts rows instead of resizing the one that holds the every-frame preview.
///
/// A thin skin over `ArpeggioRun` — each control rebuilds the bound recipe (whose init clamps the
/// position/octaves), and the preview reads `run.expanded()`; no timing logic here (T5). **T10** —
/// every colour is a semantic `PocketColor` role. Shared chrome lives in `FretboardEditorChrome`.
struct ArpeggioRunEditor: View {
    @Binding var run: ArpeggioRun
    /// The exercise's instrument (ADR 0116) — guitar (default) is byte-identical to before; bass renders a
    /// four-string 2-octave chord-tone box.
    var instrument: Instrument = .guitar
    /// The exercise's bar, which a run that rests rests up to (ADR 0367 D1): the preview plays the rest.
    var beatsPerBar: Int = 4
    var tint: Color = PocketColor.practice

    @State private var showsAdvanced = false
    /// Note captions are a global viewing preference shared with the scale editor and the live
    /// practice board; the Display menu that sets it lives in the shared options bar.
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }
    /// Rootless fallback for the root menu — the run's own key names each candidate root, and only
    /// where that key declines (C, F♯/G♭) does this preference decide (ADR 0123).
    @AppStorage(AppSettings.Key.accidentalPreference)
    private var accidentalRaw = NoteSpelling.default.rawValue

    private var accidentals: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    /// How a candidate root reads if it were chosen: spelled by the key it would make.
    private func rootName(pitchClass: Int) -> String {
        (NoteSpelling.forArpeggio(run.quality, root: pitchClass) ?? accidentals).name(pitchClass: pitchClass)
    }
    /// A one-shot "watch it" request (ADR 0065) — set by the options bar's Watch, read by the preview
    /// below.
    @State private var playOnceToken: Date?

    var body: some View {
        Group {
            previewRow
            Group {
                titleField
                LabeledMenuRow(label: "Arpeggio") { qualityPicker }
                LabeledMenuRow(label: "Root") {
                    RootNotePicker(pitchClass: rootBinding, tint: tint, accessibilityValue: run.rootName,
                                   name: { rootName(pitchClass: $0) })
                }
                if run.positionCount(for: instrument) > 1 { positionRow }
                EditorDisclosureHeader(title: "Advanced", isExpanded: $showsAdvanced,
                                       summaryParts: advancedSummary, tint: tint)
                if showsAdvanced { advancedRows }
            }
            .editorRowInsets()
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    /// Hear · Watch · Display over the walking board, as one row (see `ScaleRunEditor.previewRow`).
    private var previewRow: some View {
        let drill = run.expanded(instrument: instrument, beatsPerBar: beatsPerBar)
        return VStack(alignment: .leading, spacing: 18) {
            FretboardDisplayOptionsBar(playToken: $playOnceToken, tint: tint, heard: drill)
            FretboardDrillPreview(drill: drill, tint: tint, labelMode: labelMode, playOnceToken: playOnceToken)
        }
    }

    // MARK: - Advanced

    /// **Arpeggio · Root · Position stay above the fold**; everything that shapes how the box is *played*
    /// drops into one Advanced disclosure (2026-07-28) — Rhythm, Octaves, Sequence (ADR 0428), Up-and-back
    /// and the starting note. The collapsed summary carries the deviations. Each is a row of the editor's
    /// `Section`, under the header in `body`.
    @ViewBuilder private var advancedRows: some View {
        RhythmRow(notesPerBeat: subdivisionBinding, accessibilityLabel: "Arpeggio rhythm", tint: tint)
        // A bass arpeggio plays its two-octave box whatever Octaves says (ADR 0116), so it has none to choose
        // (ADR 0414 D5), nor which octave one plays (ADR 0338).
        if instrument == .guitar {
            RootToRootRow(isOn: rootToRootBinding, line: run.rootToRootLine(preference: accidentals), tint: tint)
            if run.hasOctavesToChoose {
                octavesRow
                if run.octaves == 1 { OneOctaveRow(octave: oneOctaveBinding) }
            }
        }
        SequenceRow(run: run, instrument: instrument, preference: accidentals, sequence: sequenceBinding, tint: tint)
        Toggle("Up and back", isOn: roundTripBinding)
            .font(.futura(.subheadline, weight: .semibold))
            .tint(tint)
        RepeatsRow(repeats: repeatsBinding,
                   line: run.repeatsLine(instrument: instrument, beatsPerBar: beatsPerBar), tint: tint)
        // Not under Upper, which is measured from the box's top (ADR 0338), or where the run starts there anyway.
        if choosesItsStart { lowestRootToggle }
    }

    /// As `ScaleRunEditor`'s: not root to root, nor on a bass, which both start there.
    private var choosesItsStart: Bool { instrument == .guitar && !run.playsUpperOctave && !run.playsRootToRoot }

    private var lowestRootToggle: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle("Start from the lowest root note", isOn: lowestRootBinding)
                .font(.futura(.subheadline, weight: .semibold))
                .tint(tint)
            Text("Begin on \(run.rootName) instead of the box's lowest chord tone.")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The rhythm, then only what differs from the defaults — see `ScaleRunEditor.advancedSummary`.
    private var advancedSummary: [String] {
        var parts = [FretboardSubdivisions.label(forPerBeat: run.notesPerBeat)]
        if instrument == .guitar {
            if let ends = run.rootToRootSummary { parts.append(ends) }
            if run.hasOctavesToChoose, run.octaves == 1 {
                parts.append(run.playsUpperOctave ? "Upper octave" : "1 octave")
            }
        }
        if let sequence = run.sequenceName(on: instrument) { parts.append(sequence) }
        if !run.roundTrip { parts.append("One way") }
        if let repeats = run.repeats.summaryPart { parts.append(repeats) }   // ADR 0367 D8
        if choosesItsStart, !run.startsFromLowestRoot { parts.append("From lowest note") }
        return parts
    }

    // MARK: - Title

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(run.title)
                .font(.futura(.headline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text(instrument == .guitar
                 ? "\(run.quality.boxSource.shapeCaption(position: run.position)) · from fret \(run.anchorFret)"
                 : "2 octaves · from fret \(run.anchorFret(for: instrument))")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    // MARK: - Menus

    private var qualityPicker: some View {
        EditorMenu(value: run.quality.displayName, tint: tint) {
            EditorMenuGroups(groups: ArpeggioQuality.pickerSections, choice: qualityBinding, name: \.displayName)
        }
        .accessibilityLabel("Arpeggio quality, \(run.quality.displayName)")
    }

    // MARK: - Position + octaves

    /// The box's **root anchor** as the primary label (ADR 0091), the flagship box (root on the low E)
    /// badged "Most common"; the CAGED letter is demoted to the subtitle caption above. The stepper
    /// spans the row so the longer anchor label has room.
    private var positionRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                EditorFieldLabel("Position")
                if run.isMostCommon(for: instrument) { MostCommonBadge(tint: tint) }
                Spacer()
            }
            EditorStepper(name: "Position", value: run.positionLabel(for: instrument), width: .expanding,
                          canGoDown: run.position > 1,
                          canGoUp: run.position < run.positionCount(for: instrument),
                          tint: tint,
                          stepDown: { run = rebuilt(position: run.position - 1) },
                          stepUp: { run = rebuilt(position: run.position + 1) })
        }
    }

    private var octavesRow: some View {
        LabeledMenuRow(label: "Octaves") {
            Picker("Octaves", selection: octavesBinding) {
                Text("1").tag(1)
                Text("2").tag(2)
            }
            .pickerStyle(.segmented)
            .frame(width: 120)
            .labelsHidden()
            .accessibilityIdentifier("editor.octaves")
        }
    }

    // MARK: - Edits (rebuild the recipe; its init clamps)

    private func rebuilt(quality: ArpeggioQuality? = nil, rootPitchClass: Int? = nil,
                         position: Int? = nil, octaves: Int? = nil,
                         roundTrip: Bool? = nil, notesPerBeat: Int? = nil, sequence: SequencePattern? = nil,
                         startsFromLowestRoot: Bool? = nil, oneOctave: BoxOctave? = nil) -> ArpeggioRun {
        ArpeggioRun(quality: quality ?? run.quality,
                    rootPitchClass: rootPitchClass ?? run.rootPitchClass,
                    position: position ?? run.position,
                    octaves: octaves ?? run.octaves,
                    roundTrip: roundTrip ?? run.roundTrip,
                    notesPerBeat: notesPerBeat ?? run.notesPerBeat,
                    // The one chosen, as in `ScaleRunEditor`, whether or not it can play it.
                    sequence: sequence ?? run.chosenSequence,
                    startsFromLowestRoot: startsFromLowestRoot ?? run.startsFromLowestRoot,
                    oneOctave: oneOctave ?? run.oneOctave,
                    // As in `ScaleRunEditor`: no edit here changes these two.
                    repeats: run.repeats,
                    rootToRoot: run.rootToRoot)
    }

    /// Another chord or root goes to its most common shape, as in `ScaleRunEditor` (ADR 0429).
    private func change(to changed: ArpeggioRun) {
        if changed != run { run = changed.onItsMostCommonShape }
        haptic(.light)
    }

    private var rootToRootBinding: Binding<Bool> {
        Binding(get: { run.playsRootToRoot }, set: { run.rootToRoot = $0 ? .always : .never; haptic(.light) })
    }

    private var lowestRootBinding: Binding<Bool> {
        Binding(get: { run.startsFromLowestRoot },
                set: { run = rebuilt(startsFromLowestRoot: $0); haptic(.light) })
    }

    private var qualityBinding: Binding<ArpeggioQuality> {
        Binding(get: { run.quality }, set: { change(to: rebuilt(quality: $0)) })
    }

    private var rootBinding: Binding<Int> {
        Binding(get: { run.rootPitchClass }, set: { change(to: rebuilt(rootPitchClass: $0)) })
    }

    private var octavesBinding: Binding<Int> {
        Binding(get: { run.octaves }, set: { run = rebuilt(octaves: $0) })
    }

    private var oneOctaveBinding: Binding<BoxOctave> {
        Binding(get: { run.oneOctave }, set: { run = rebuilt(oneOctave: $0) })
    }

    private var sequenceBinding: Binding<SequencePattern> {
        Binding(get: { run.playedSequence(on: instrument) }, set: { run = rebuilt(sequence: $0); haptic(.light) })
    }

    private var roundTripBinding: Binding<Bool> {
        Binding(get: { run.roundTrip }, set: { run = rebuilt(roundTrip: $0) })
    }

    private var repeatsBinding: Binding<RunRepeats> {
        Binding(get: { run.repeats }, set: { run.repeats = $0; haptic(.light) })
    }

    private var subdivisionBinding: Binding<Int> {
        Binding(get: { run.notesPerBeat }, set: { run = rebuilt(notesPerBeat: $0) })
    }
}

#Preview("Arpeggio run editor") {
    struct Harness: View {
        @State private var run = ArpeggioRun.aMinorSeventh
        var body: some View {
            // A Form, as in the app: the editor is a run of rows (ADR 0293).
            Form {
                Section { ArpeggioRunEditor(run: $run) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}
