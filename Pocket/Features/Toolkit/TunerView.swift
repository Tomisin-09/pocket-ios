import SwiftUI

/// The **Tuner** screen (ADR 0115) — a free, live-mic tuner in the Toolkit. Drives `TunerEngine`
/// (the app's first live input tap) and shows the detected note, an arc-needle cents gauge, the
/// nearest string in standard tuning, and a **Hear** reference tone. It reports pitch; it never
/// grades playing (ADR 0070).
///
/// Slice 3 defaults to guitar standard tuning (guided by nearest string). Instrument / tuning /
/// chromatic mode / reference-pitch calibration arrive with the Tune Settings sheet in Slice 4.
///
/// **Mic hygiene:** the engine starts on appear (after permission) and stops on disappear *and* when
/// the scene leaves `.active`, so the mic is never held open in the background. An iPad's sidebar can open the
/// Metronome over it, and it stops for that too.
struct TunerView: View {
    @MadeOnce private var engine = TunerEngine()
    @State private var permission = MicPermission.status
    @State private var hearTask: Task<Void, Never>?
    /// Which string's reference tone is currently sounding (its circle lights up), or `nil` when none —
    /// also `nil` for the chromatic Hear button, which has no circle. Drives the "playing" UI signal.
    @State private var soundingString: Int?
    @State private var showingSettings = false
    @Environment(\.scenePhase) private var scenePhase

    /// How long a tapped reference tone sustains, and how long detection is frozen around it.
    private static let referenceSustain: TimeInterval = 1.8

    // Tuner preferences (ADR 0115 Slice 4), shared with `TuneSettingsSheet` via `@AppStorage`.
    @AppStorage(AppSettings.Key.tunerInstrument) private var instrumentRaw = Instrument.default.rawValue
    @AppStorage(AppSettings.Key.tunerMode) private var modeRaw = TunerMode.default.rawValue
    @AppStorage(AppSettings.Key.tunerTuning) private var tuningName = Instrument.default.standardTuning.name
    @AppStorage(AppSettings.Key.tunerReferenceA) private var referenceA = AppSettings.tunerReferenceDefault
    @AppStorage(AppSettings.Key.tunerChimeEnabled) private var chimeEnabled = true
    /// The rootless-surface accidental preference (ADR 0123) — observed here so the big note and the chromatic
    /// target caption redraw the moment it changes, with ♯ | ♭ in the bar or in Settings.
    @AppStorage(AppSettings.Key.accidentalPreference)
    private var accidentalRaw = NoteSpelling.default.rawValue

    private var accidentalPreference: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }
    private var instrument: Instrument { Instrument(rawValue: instrumentRaw) ?? .default }
    private var mode: TunerMode { TunerMode(rawValue: modeRaw) ?? .default }
    private var isGuided: Bool { mode == .guided }

    /// The tuning guided mode tunes against, resolved from the selected instrument + stored name.
    private var tuning: Tuning { instrument.tuning(named: tuningName) }

    var body: some View {
        Group {
            if permission == .denied {
                TunerMicOff()
            } else {
                TunerFace(reading: engine.reading, isConfirmed: engine.isConfirmed, mode: mode, tuning: tuning,
                          referenceA: referenceA, spelling: mode.spelling(preference: accidentalPreference),
                          isSounding: hearTask != nil, soundingString: soundingString, hear: playReference)
                    .onChange(of: engine.confirmationID) { _, _ in confirmFeedback() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Tuner")
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.toolkit)
        .toolbar {
            // Guided names every note by the tuning, so there's nothing for it to change there (ADR 0433 D2).
            if !isGuided, permission != .denied { AccidentalToolbarItem() }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    haptic(.light)
                    showingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Tune settings")
            }
        }
        .sheet(isPresented: $showingSettings) { TuneSettingsSheet() }
        .onAppear(perform: begin)
        .onDisappear {
            engine.stop()
            stopReference()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { begin() } else { engine.stop() }
        }
        // Reference pitch is read live by the engine at map time, so pushing it on change re-names
        // pitches immediately — no need to re-install the tap (ADR 0115).
        .onChange(of: referenceA) { _, newHz in engine.referenceA = Double(newHz) }
    }
}

// MARK: - Actions

private extension TunerView {

    private func begin() {
        // A UI test opens the screen without the microphone: the system's prompt would outlive the test.
        guard !isPreview, !UITestRuntime.isActive else { return }
        engine.referenceA = Double(referenceA)   // apply the saved calibration before we start mapping
        switch MicPermission.status {
        case .granted:
            permission = .granted
            engine.start()
        case .undetermined:
            Task {
                let granted = await MicPermission.request()
                permission = MicPermission.status
                if granted { engine.start() }
            }
        case .denied:
            permission = .denied
        }
    }

    /// Fired once when a string locks in tune: a success haptic + a short, bright confirmation chime
    /// through the shared `ToneEngine` (which plays out over the tuner's record session without
    /// stealing it). The engine freezes detection for the chime's length so it can't feed back.
    private func confirmFeedback() {
        haptic(.success)
        guard chimeEnabled else { return }   // the success-sound toggle silences the chime, not the haptic
        ToneEngine.shared.sequence([84, 88], noteDuration: 0.12, gap: 0.02)   // C6→E6, a bright "ding"
    }

    /// Sound a reference pitch and **freeze detection** while it plays, so the tone (loud and close to
    /// the mic) isn't read back as a played string. `stringIndex` lights the matching circle (guided) or
    /// is `nil` for the chromatic button. Tapping the source that's already sounding stops it.
    private func playReference(_ midi: Int, stringIndex: Int?) {
        haptic(.light)
        if hearTask != nil, soundingString == stringIndex { stopReference(); return }
        hearTask?.cancel()
        engine.suppressDetection(for: Self.referenceSustain + 0.35)   // + a tail for the note's ring-out
        ToneEngine.shared.sound([midi], sustain: Self.referenceSustain)
        soundingString = stringIndex
        hearTask = Task {
            try? await Task.sleep(for: .seconds(Self.referenceSustain))
            if !Task.isCancelled { stopReference() }
        }
    }

    private func stopReference() {
        hearTask?.cancel()
        hearTask = nil
        soundingString = nil
        ToneEngine.shared.stop()
    }

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}

#Preview("Tuner") {
    NavigationStack { TunerView() }
        .preferredColorScheme(.dark)
}
