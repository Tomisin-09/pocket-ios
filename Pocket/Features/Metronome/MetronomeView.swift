import SwiftData
import SwiftUI
import QuartzCore
#if canImport(UIKit)
import UIKit
#endif

/// The standalone metronome screen (ADR 0043, slice 3): play/stop, a tempo control
/// (steppers, slider, and reused tap-tempo), a named **time-signature** picker, the
/// Italian tempo marking, a **beat-flash indicator** that
/// reads the same generated grid as the audio so the two stay in step, and the free-play
/// **tempo automator** for ad-hoc ramps.
///
/// A pure **free-play tool** (ADR 0046): exercises and command-anchored training routines now
/// live in the top-level **Practice** space, not here. The automator's role is *discovery* —
/// ramp until your hands break down — and the toolbar's **Save as exercise** (ADR 0260) hands
/// whatever tempo is on screen into Practice's create flow, as a drill that plays that tempo and
/// nothing else. The metronome feeds Practice; it never owns an exercise.
struct MetronomeView: View {
    @State var engine: StandaloneMetronomeEngine
    /// Wall-clock times of recent taps for tap-tempo (`TempoMath.bpm(fromTapTimes:)`).
    @State private var taps: [TimeInterval] = []
    @Environment(\.dismiss) private var dismiss
    /// Whether the Time & feel sheet is showing — everything that shapes how the bar is filled.
    @State private var showingSettings = false
    /// The drill being saved, **carrying the tempo and meter as they stood at the tap** (ADR 0260).
    /// During a ramp the live tempo *is* the discovery, and the click keeps running under the sheet,
    /// so the tempo can move while it is open.
    ///
    /// Held in `@State` and presented by item rather than read in the sheet's content closure: that
    /// closure re-runs on every body pass, and this body reads `engine.bpm`, so a tempo read there
    /// would be whichever one the last re-render saw — neither the moment the player reached for the
    /// bookmark nor the moment they saved. The same reasoning ADR 0160 §5 gave the metronome's note.
    @State private var saving: PendingDrill?
    /// The local profile (ADR 0113 S2), read for the same reason the exercise library reads it: a
    /// drill saved from here should open on the instrument you actually play.
    @Query private var profiles: [Profile]
    /// Whether the keyboard is up, for the tempo or an automator field. The pinned transport steps
    /// aside while it is: the field being typed into otherwise ends up squeezed against the Start
    /// button, half hidden, and the keyboard's checkmark floats over Start's trailing edge.
    @State private var keyboardUp = false
    @Environment(\.modelContext) var modelContext
    /// When the click started, so that ending it can log the time as practice (ADR 0242). See
    /// `endSession()`.
    @State var runLog = MetronomeRunLog()
    /// The take recorder (ADR 0287): armed beside Start, begun before the click sounds, ended with it.
    @State var recorder = RecordingController()
    /// The click as it stood when the rolling take began — what the take is saved with. See
    /// `RecordingOwner.metronome`.
    @State var takeSitting: MetronomeJournalContext?
    /// Whether the metronome's own Takes list is showing.
    @State var showingTakes = false

    /// A tap gap longer than this starts a fresh measurement — an old, stale tap shouldn't
    /// average against a new one.
    private let tapResetGap: TimeInterval = 2.0

    /// `initialBPM` opens the screen already on a tempo the player arrived with — the song player's
    /// tempo-carry gateway (ADR 0170). `nil` (the Home hub's route, and every preview) keeps the
    /// free-play default.
    ///
    /// Seeded here, before the first body pass, rather than in `onAppear`: the readout, the marking
    /// and the slider all read `engine.bpm` while the body runs, so a later write would show 90 for
    /// a frame and then jump. Through `setBPM` rather than a seeding initialiser so the carried
    /// tempo meets the **same clamp** every other way in meets — a song at 1.5× can read past 300.
    /// Its two side effects are both `transport`-guarded and this engine is `.stopped`: there is no
    /// phase to re-anchor and nothing to publish to Now Playing.
    init(initialBPM: Int? = nil) {
        let engine = StandaloneMetronomeEngine()
        if let initialBPM { engine.setBPM(initialBPM) }
        _engine = State(initialValue: engine)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // `BeatIndicator` is an isolated struct so the engine's ~50 Hz `currentBeat`
                // updates re-render only it — not this body, which would otherwise rebuild the
                // controls (and dismiss the time-signature menu) on every beat.
                ScrollView {
                    VStack(spacing: 20) {
                        // The dots and the meter read as one thing: how the bar is counted, and the
                        // control that sets it. The dots are the row's editor (ADR 0326).
                        VStack(spacing: 8) {
                            VStack(spacing: 2) {
                                BeatIndicator(engine: engine, editable: true)
                                Text("Tap a beat to change it")
                                    .font(.futura(.caption))
                                    .foregroundStyle(PocketColor.textSecondary)
                                    .accessibilityHidden(true)   // each beat's hint says it
                            }
                            meterChip
                        }
                        tempoReadout
                        tempoControls
                        MetronomeAutomatorPanel(engine: engine) { startClick(engine.startAutomatorRun) }
                    }
                    .padding(24)
                }
                .scrollDismissesKeyboard(.interactively)
                // Transport stays pinned below the scrollable controls — except while typing.
                if !keyboardUp {
                    transport
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                        .padding(.top, 12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Back arrow + title + bookmark — one control either side, so the title sits centred.
                // The meter used to be the second trailing control, and the pair was wide enough
                // that iOS moved the title off centre to fit it; it now sits under the beat dots.
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.backward")
                    }
                    .tint(PocketColor.metronome)
                    .accessibilityLabel("Back")
                }
                ToolbarItem(placement: .principal) {
                    Text("Metronome")
                        .font(.futura(.headline))
                        .foregroundStyle(PocketColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                // **Save as exercise** (ADR 0260) — the journal pencil's old slot. It used to sit in
                // the automator's header and showed only while the automator was armed, but a tempo
                // worth keeping is as often found with the slider or by tapping as by a ramp.
                ToolbarItem(placement: .topBarTrailing) {
                    saveAsExerciseButton
                }
            }
        }
        .keepAwakeDuringPractice()   // Settings V1 (ADR 0050)
        // The free-play metronome is the **only** host that offers click withdrawal (ADR 0132 §4, as
        // amended): opt in explicitly, so no screen inherits it by sharing the engine type.
        .onAppear { engine.allowsClickWithdrawal = true }
        .onChange(of: engine.transport) { old, new in runLog.transportChanged(from: old, to: new) }
        .onDisappear(perform: endSession)
        // The take ends when the player leaves the app; the click plays on, as it always has.
        .endsTakeOnInterruption(finishTake)
        .reportsUnsavedTake(recorder)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardUp = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardUp = false
        }
        .sheet(isPresented: $showingSettings) {
            TimeAndFeelSheet(engine: engine)
        }
        .sheet(isPresented: $showingTakes) {
            // The context is never read here: the sheet lists by query, and saves nothing.
            TakesSheet(owner: .metronome(engine.journalContext), onDelete: deleteTake)
        }
        .sheet(item: $saving) { pending in
            // The template picker runs (ADR 0261): a tempo found here can seed any kind of drill, as
            // one carried out of the song player can (ADR 0170). Behind the plan, like every way
            // into the create sheet: `NewExerciseSheet` gates itself (ADR 0256 D3).
            NewExerciseSheet(initialCommand: pending.command,
                             initialSignature: pending.signature,
                             defaultInstrument: defaultInstrument) { plan in
                // **Command only** (ADR 0260 D1): the tempo you found, with no warm-up, reach or
                // back-off around it. Through `finalise(in:)`, the one insert path (ADR 0046).
                var flat = plan
                flat.commandOnly = true
                // The beat row and grouping go with the meter they were set in (ADR 0326 D7). Pick
                // another meter in the sheet and the drill starts from that meter's own.
                if plan.signature == pending.signature {
                    flat.beats = pending.beats
                    flat.grouping = pending.grouping
                }
                flat.finalise(in: modelContext)
            }
        }
    }

    /// The instrument a drill saved from here picks up (ADR 0116) — the profile's preferred
    /// instrument when declared, else guitar. Mirrors `ExerciseLibraryView`, so a bass player's
    /// tempo isn't silently saved as a guitar drill.
    private var defaultInstrument: Instrument {
        profiles.first?.preferredInstrument ?? .guitar
    }

    /// The bookmark: "keep this tempo as a drill". The tempo goes in the **value**, not the label,
    /// so the label stays fixed for VoiceOver's rotor and for UI tests to find.
    private var saveAsExerciseButton: some View {
        Button {
            saving = PendingDrill(command: engine.bpm, signature: engine.timeSignature,
                                  beats: engine.beatStates, grouping: engine.grouping)
            haptic(.medium)
        } label: {
            Image(systemName: "bookmark")
        }
        .tint(PocketColor.metronome)
        .accessibilityLabel("Save as exercise")
        .accessibilityValue("\(engine.bpm) beats per minute")
    }

    // MARK: - Tempo readout

    /// The BPM number + marking, flanked by the − / + steppers (moved here so the slider row
    /// can hold the tap buttons instead of a separate full-width Tap row). The number itself is
    /// **typable** — see `TypableTempo`.
    private var tempoReadout: some View {
        HStack {
            tempoStepper(symbol: "minus", label: "Decrease tempo", delta: -1)
            Spacer()
            VStack(spacing: 2) {
                TypableTempo(engine: engine)
                // Free play is where the click withdrawal lands hardest (ADR 0132 §7a) — the eyes are
                // on the hands and the click is the only reference — so the caption carries its word
                // here too. Its own view, so the per-tick read doesn't rebuild these controls.
                RunTempoCaption(engine: engine, fallback: "BPM · \(engine.tempoMarking.name)",
                                tint: PocketColor.metronome)
            }
            Spacer()
            tempoStepper(symbol: "plus", label: "Increase tempo", delta: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(engine.bpm) beats per minute, \(engine.tempoMarking.name)")
    }

    // MARK: - Tempo controls

    /// The slider flanked by a **TAP** button on each side — tap to the beat with either
    /// thumb. The steppers live with the readout above. The slider rides a **perceptual
    /// (log) scale** (`TempoSliderScale`) so its midpoint is ~95 BPM and typical 60–120
    /// tempos fill the centre, rather than the linear midpoint of ~165 making 90 BPM look slow.
    private var tempoControls: some View {
        HStack(spacing: 12) {
            tapButton(spoken: true)
            Slider(
                value: Binding(
                    get: {
                        TempoSliderScale.position(forBPM: engine.bpm,
                                                  in: StandaloneMetronomeEngine.bpmRange)
                    },
                    set: {
                        engine.setBPM(TempoSliderScale.bpm(forPosition: $0,
                                                           in: StandaloneMetronomeEngine.bpmRange))
                    }
                ),
                in: 0...1
            )
            .tint(PocketColor.metronome)
            .accessibilityLabel("Tempo")
            tapButton(spoken: false)
        }
    }

    /// One of the two **TAP** buttons flanking the slider.
    ///
    /// - Parameter spoken: whether VoiceOver meets this one. **Exactly one of the pair says yes**
    ///   (ADR 0213). The two exist so either thumb can reach one — an ergonomic reason that does not
    ///   survive into VoiceOver, where the pair is one action announced twice with nothing to choose
    ///   between them. The audit found it as two buttons sharing a label; the fix is not to invent a
    ///   second name for the same thing, it is to stop offering the duplicate.
    private func tapButton(spoken: Bool) -> some View {
        Button { recordTap() } label: {
            Text("TAP")
                .font(.futura(.caption, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                // `minWidth`, not `width` — the width twin of D6, and found the same way D6's row
                // was: by looking. At an accessibility text size a hard 56pt truncated the word to
                // a bare "…", so the two controls either side of the tempo slider became a pair of
                // unreadable ellipses. A fixed height clips a row; a fixed width eats the label.
                .frame(minWidth: 56, minHeight: 44)
                .padding(.horizontal, 4)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tap to set tempo")
        .accessibilityHidden(!spoken)
    }

    /// The tempo −/+ steppers: a single tap nudges ±1 BPM; holding auto-repeats and accelerates
    /// (shared `StepperButton`, V1 feedback #3 follow-up). `adjustBPM` clamps to `bpmRange`, so the
    /// step closure stays pure and `StepperButton` owns the hold-repeat haptics.
    private func tempoStepper(symbol: String, label: String, delta: Int) -> some View {
        StepperButton(symbol: symbol, label: label, tint: PocketColor.metronome,
                      fill: PocketColor.metronomeCircleWash, diameter: 44,
                      glyphFont: .futura(.title3, weight: .semibold)) {
            engine.adjustBPM(by: delta)
        }
    }

    // MARK: - Tap tempo (reuses TempoMath, ADR 0024 / 0043)

    private func recordTap() {
        let now = CACurrentMediaTime()
        if let last = taps.last, now - last > tapResetGap { taps.removeAll() }
        taps.append(now)
        haptic(.light)
        if let bpm = TempoMath.bpm(fromTapTimes: taps) {
            engine.setBPM(Int(bpm.rounded()))
        }
    }
}

/// A save that has been started, holding the tempo and meter as they stood at the tap (ADR 0260).
///
/// The identity is the *presentation*, not the tempo — a fresh `UUID` per tap — so `.sheet(item:)`
/// presents once and never re-presents itself when the same tempo is saved twice.
private struct PendingDrill: Identifiable {
    let id = UUID()
    let command: Int
    let signature: TimeSignature
    /// The beat row and grouping as they stood at the tap (ADR 0326 D7).
    let beats: [BeatState]
    let grouping: [Int]
}

// MARK: - Time & feel (meter, beat row, subdivision, swing, click withdrawal)

extension MetronomeView {
    /// One control for everything that shapes **how the bar is filled**, opening *Time & feel*
    /// (ADR 0326, the sheet ADR 0043's meter menu became). The label is the meter's name and what's
    /// been changed from its own: "7/8 · 2+2+3 · ♫ · Swing light". In a same-file extension so it
    /// doesn't bloat the main view body (SwiftLint type_body_length).
    ///
    /// **Under the beat dots, not in the nav bar.** It sat at the bar's trailing edge beside what was
    /// then the journal pencil, and the pair was wider than the back button by enough that iOS could
    /// not centre the title between them. Under the dots it also sits with the thing it changes: pick
    /// 3/4 and the row above it becomes three dots.
    ///
    /// It **opens a sheet, not a menu.** As a menu this had reached fifteen rows across three groups,
    /// and it scrolled, clipped and wrapped; the sheet also has room for the footers, which is how click
    /// withdrawal got back its explanation.
    var meterChip: some View {
        Button { showingSettings = true } label: {
            HStack(spacing: 6) {
                Text(engine.timeSignature.name)
                    .font(.pocketMono(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                let parts = engine.feel.summaryParts
                if !parts.isEmpty {
                    Text("· " + parts.joined(separator: " · "))
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                }
                Image(systemName: "chevron.down")
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Capsule().fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Time and feel. \(engine.feel.spokenSummary)")
    }
}

#Preview("Metronome") {
    MetronomeView()
}
