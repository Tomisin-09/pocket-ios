import SwiftUI

/// The **scale library editor** (ADR 0065 build 2, Slice 2). Scales are *picked*, not placed: choose
/// a **scale**, a **root note**, a **position** up the neck, and how many **octaves**, and a
/// notes-per-string generator lays the box out and walks it. A live preview shows the run before it's
/// saved; "up and back" and the rhythm (Advanced, default quarters) round it out.
///
/// **It is several Form rows, not one** (ADR 0293 D1, the same move as `FretboardRunEditor`). The body is
/// a `Group`, so the `Section` it sits in gets a row per control, and opening **Advanced** inserts rows
/// rather than resizing one tall row that also holds the preview, whose `TimelineView` redraws every
/// frame. As one row it stuttered on device when Advanced opened (1.5, item 2d).
///
/// A thin skin over `ScaleRun` — each control rebuilds the bound recipe (whose init clamps the
/// position/octaves), and the preview reads `run.expanded()`; no timing logic here (T5). **T10** —
/// every colour is a semantic `PocketColor` role. Shared chrome (Hear/Watch/Display bar, field labels,
/// stepper, root picker, badge, subdivision row) lives in `FretboardEditorChrome`.
struct ScaleRunEditor: View {
    @Binding var run: ScaleRun
    /// The exercise's instrument (ADR 0116) — fixes which neck the preview draws and how the box is
    /// generated. Guitar (the default) is byte-identical to before; bass renders a four-string 2-octave box.
    var instrument: Instrument = .guitar
    /// The exercise's bar, which a run that rests rests up to (ADR 0367 D1): the preview plays the rest.
    var beatsPerBar: Int = 4
    var tint: Color = PocketColor.practice

    @State private var showsAdvanced = false
    /// Note captions are a global viewing preference (ADR 0065) so the board reads the same here and
    /// in the live practice run; the Display menu that sets it lives in the shared options bar.
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }
    /// Rootless fallback for the root menu — the run's own key names each candidate root, and only
    /// where that key declines (C, F♯/G♭) does this preference decide (ADR 0123).
    @AppStorage(AppSettings.Key.accidentalPreference)
    private var accidentalRaw = NoteSpelling.default.rawValue

    private var accidentals: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    /// How a candidate root reads if it were chosen: spelled by the key it would make.
    private func rootName(pitchClass: Int) -> String {
        (NoteSpelling.forScale(run.scale, root: pitchClass) ?? accidentals).name(pitchClass: pitchClass)
    }
    /// A one-shot "watch it" request (ADR 0065) — set by the options bar's Watch, read by the preview
    /// below.
    @State private var playOnceToken: Date?

    var body: some View {
        Group {
            previewRow
            Group {
                titleField
                LabeledMenuRow(label: "Scale") { scalePicker }
                LabeledMenuRow(label: "Root") {
                    RootNotePicker(pitchClass: rootBinding, tint: tint, accessibilityValue: run.rootName,
                                   name: { rootName(pitchClass: $0) })
                }
                // Bass is box-only (the diagonal / 3-notes-per-string layouts are guitar techniques, ADR 0116).
                if instrument == .guitar, run.scale.supportedLayouts.count > 1 { layoutRow }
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

    /// Hear · Watch · Display over the walking board: one row, so the rows under it coming and going never
    /// re-measure the board that redraws every frame.
    private var previewRow: some View {
        let drill = run.expanded(instrument: instrument, beatsPerBar: beatsPerBar)
        return VStack(alignment: .leading, spacing: 18) {
            FretboardDisplayOptionsBar(playToken: $playOnceToken, tint: tint, heard: drill)
            FretboardDrillPreview(drill: drill, tint: tint, labelMode: labelMode, playOnceToken: playOnceToken)
        }
    }

    // MARK: - Advanced

    /// **Scale · Root · Layout · Position stay above the fold**; everything that shapes how the box is
    /// *played* rather than which box it is drops into one Advanced disclosure (2026-07-28) — Rhythm,
    /// Octaves, Sequence, Up-and-back and the starting note. The collapsed summary carries whatever
    /// deviates from the defaults, so a run stays legible without opening it. Each is a row of the
    /// editor's `Section`, under the header in `body`.
    @ViewBuilder private var advancedRows: some View {
        RhythmRow(notesPerBeat: subdivisionBinding, accessibilityLabel: "Scale rhythm", tint: tint)
        // From the shape's lowest root to its highest (ADR 0421), as a bass box already goes.
        if instrument == .guitar, run.layout == .box {
            RootToRootRow(isOn: rootToRootBinding, line: run.rootToRootLine(preference: accidentals), tint: tint)
        }
        if hasOctaves { octavesRow }
        // Which octave of the box one octave plays (ADR 0338).
        if hasOctaves, run.octaves == 1 { OneOctaveRow(octave: oneOctaveBinding) }
        sequenceRow
        Toggle("Up and back", isOn: roundTripBinding)
            .font(.futura(.subheadline, weight: .semibold))
            .tint(tint)
        RepeatsRow(repeats: repeatsBinding,
                   line: run.repeatsLine(instrument: instrument, beatsPerBar: beatsPerBar), tint: tint)
        // Box-only: the diagonal and 3-notes-per-string patterns are defined by their string-by-string
        // fingering, so starting one part-way through would break the pattern being taught. Nor under
        // Upper, which is measured from the box's top (ADR 0338), or where the run starts there anyway.
        if choosesItsStart { lowestRootToggle }
    }

    /// Guitar only: a bass box is generated its own way, and has its two octaves whatever this is (ADR 0116).
    private var hasOctaves: Bool { instrument == .guitar ? run.hasOctavesToChoose : run.layout.usesOctaves }

    /// Whether *Start from the lowest root note* changes anything. Root to root starts there, and so does a bass box.
    private var choosesItsStart: Bool {
        instrument == .guitar && run.layout == .box && !run.playsUpperOctave && !run.playsRootToRoot
    }

    private var lowestRootToggle: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle("Start from the lowest root note", isOn: lowestRootBinding)
                .font(.futura(.subheadline, weight: .semibold))
                .tint(tint)
            Text("Begin on \(run.rootName) instead of the box's lowest note.")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A terse read of what's inside the closed disclosure: the rhythm always, then only what *differs*
    /// from the defaults — showing "Up and back" when it's on (the default) would be pure noise.
    /// `EditorDisclosureHeader` spells out the first couple and counts the rest, so this can grow safely.
    private var advancedSummary: [String] {
        var parts = [FretboardSubdivisions.label(forPerBeat: run.notesPerBeat)]
        if instrument == .guitar, let ends = run.rootToRootSummary { parts.append(ends) }
        if hasOctaves, run.octaves == 1 {
            parts.append(run.oneOctave == .upper ? "Upper octave" : "1 octave")
        }
        if run.sequencePattern != .straight { parts.append(run.sequencePattern.displayName) }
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
            Text(subtitle)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    /// The box's primary label is now its root anchor (in the position row); the subtitle carries the
    /// demoted CAGED letter and the fret span (ADR 0091). The neck-spanning layouts name themselves.
    private var subtitle: String {
        // Bass has no CAGED letter — just the 2-octave box's start (ADR 0116).
        guard instrument == .guitar else {
            return "2 octaves · from fret \(run.anchorFret(for: instrument))"
        }
        switch run.layout {
        case .box:
            return "\(run.scale.boxSource.shapeCaption(position: run.position)) · from fret \(run.anchorFret)"
        case .extended, .threePerString:
            return "\(run.layout.displayName) · from fret \(run.anchorFret)"
        }
    }

    // MARK: - Menus

    private var layoutRow: some View {
        LabeledMenuRow(label: "Layout") {
            EditorMenu(value: run.layout.displayName, tint: tint) {
                Picker("Layout", selection: layoutBinding) {
                    ForEach(run.scale.supportedLayouts) { layout in Text(layout.displayName).tag(layout) }
                }
            }
            .accessibilityLabel("Layout, \(run.layout.displayName)")
        }
    }

    private var scalePicker: some View {
        EditorMenu(value: run.scale.displayName, tint: tint) {
            // Grouped (ADR 0328 D8): nineteen scales is too long for one flat menu.
            EditorMenuGroups(groups: GuitarScale.pickerSections, choice: scaleBinding, name: \.displayName)
        }
        .accessibilityLabel("Scale, \(run.scale.displayName)")
    }

    /// The **sequence** picker (ADR 0108) — straight, or the run reordered into thirds / fourths /
    /// rolling groups. Orthogonal to scale/root/box, so it's offered for every layout.
    private var sequenceRow: some View {
        LabeledMenuRow(label: "Sequence") {
            EditorMenu(value: run.sequencePattern.displayName, tint: tint) {
                Picker("Sequence", selection: sequenceBinding) {
                    ForEach(SequencePattern.allCases) { pattern in
                        Text(pattern.displayName).tag(pattern)
                    }
                }
            }
            .accessibilityLabel("Sequence, \(run.sequencePattern.displayName)")
        }
    }

    // MARK: - Position + octaves

    /// The neck position selector — the box's **root anchor** as the primary label ("root on low E ·
    /// fret 5", ADR 0091), the two extended fingerings for the diagonal, or a pattern number for
    /// 3-notes-per-string. The flagship box (root on the low E) carries a "Most common" badge, and the
    /// stepper spans the row so the longer anchor label has room.
    private var positionRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                EditorFieldLabel(run.layout == .extended ? "Shape" : "Position")
                if run.isMostCommon(for: instrument) { MostCommonBadge(tint: tint) }
                Spacer()
            }
            EditorStepper(value: run.positionLabel(for: instrument), width: .expanding,
                          canGoDown: run.position > 1,
                          canGoUp: run.position < run.positionCount(for: instrument),
                          tint: tint,
                          stepDown: { setPosition(run.position - 1) },
                          stepUp: { setPosition(run.position + 1) })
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

    private func setPosition(_ value: Int) {
        run = rebuilt(position: value)
    }

    private func rebuilt(scale: GuitarScale? = nil, rootPitchClass: Int? = nil,
                         position: Int? = nil, octaves: Int? = nil,
                         roundTrip: Bool? = nil, notesPerBeat: Int? = nil,
                         layout: ScaleLayout? = nil, sequence: SequencePattern? = nil,
                         startsFromLowestRoot: Bool? = nil, oneOctave: BoxOctave? = nil) -> ScaleRun {
        ScaleRun(scale: scale ?? run.scale,
                 rootPitchClass: rootPitchClass ?? run.rootPitchClass,
                 position: position ?? run.position,
                 octaves: octaves ?? run.octaves,
                 roundTrip: roundTrip ?? run.roundTrip,
                 notesPerBeat: notesPerBeat ?? run.notesPerBeat,
                 layout: layout ?? run.layout,
                 sequence: sequence ?? run.sequencePattern,
                 startsFromLowestRoot: startsFromLowestRoot ?? run.startsFromLowestRoot,
                 oneOctave: oneOctave ?? run.oneOctave,
                 // No edit here changes how the run comes round (ADR 0367), or whether it goes root to root (0421).
                 repeats: run.repeats,
                 rootToRoot: run.rootToRoot)
    }

    private var rootToRootBinding: Binding<Bool> {
        Binding(get: { run.playsRootToRoot }, set: { run.rootToRoot = $0 ? .always : .never; haptic(.light) })
    }

    private var lowestRootBinding: Binding<Bool> {
        Binding(get: { run.startsFromLowestRoot },
                set: { run = rebuilt(startsFromLowestRoot: $0); haptic(.light) })
    }

    private var layoutBinding: Binding<ScaleLayout> {
        Binding(get: { run.layout }, set: { run = rebuilt(layout: $0); haptic(.light) })
    }

    private var sequenceBinding: Binding<SequencePattern> {
        Binding(get: { run.sequencePattern }, set: { run = rebuilt(sequence: $0); haptic(.light) })
    }

    private var scaleBinding: Binding<GuitarScale> {
        Binding(get: { run.scale }, set: { run = rebuilt(scale: $0); haptic(.light) })
    }

    private var rootBinding: Binding<Int> {
        Binding(get: { run.rootPitchClass }, set: { run = rebuilt(rootPitchClass: $0); haptic(.light) })
    }

    private var octavesBinding: Binding<Int> {
        Binding(get: { run.octaves }, set: { run = rebuilt(octaves: $0) })
    }

    private var oneOctaveBinding: Binding<BoxOctave> {
        Binding(get: { run.oneOctave }, set: { run = rebuilt(oneOctave: $0) })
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

#Preview("Scale run editor") {
    struct Harness: View {
        @State private var run = ScaleRun.aMinorPentatonic
        var body: some View {
            // A Form, as in the app: the editor is a run of rows (ADR 0293), and outside a List its
            // `Group` would just stack them with each row's modifiers doing nothing.
            Form {
                Section { ScaleRunEditor(run: $run) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}

#Preview("Extended pentatonic (diagonal)") {
    struct Harness: View {
        @State private var run = ScaleRun.aMinorPentatonicExtended
        var body: some View {
            // A Form, as in the app: the editor is a run of rows (ADR 0293), and outside a List its
            // `Group` would just stack them with each row's modifiers doing nothing.
            Form {
                Section { ScaleRunEditor(run: $run) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}

#Preview("3 notes per string") {
    struct Harness: View {
        @State private var run = ScaleRun.gMajorThreePerString
        var body: some View {
            // A Form, as in the app: the editor is a run of rows (ADR 0293), and outside a List its
            // `Group` would just stack them with each row's modifiers doing nothing.
            Form {
                Section { ScaleRunEditor(run: $run) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}
