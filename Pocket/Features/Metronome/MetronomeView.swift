import SwiftData
import SwiftUI
import QuartzCore
#if canImport(UIKit)
import UIKit
#endif

/// The standalone metronome screen (ADR 0043, slice 3; laid out as ADR 0353's A since 1.7): the beat
/// row and Time & feel up top, the tempo large with − / + either side and the **tempo tape** under it,
/// then **the band** as tiles (Ramp and Drone), and at the bottom, in reach of a thumb, TAP · Start ·
/// the take arm. The beat row reads the same generated grid as the audio so the two stay in step.
///
/// **While the click plays it is the stage view** (ADR 0363, `+Stage`): the chord card, the beat row and
/// the tempo larger, and the band's switches above the buttons. Pause goes back to A.
///
/// **On an iPad it is one screen**, stopped and playing alike (ADR 0382 D4, `+Wide`), picked by the room it has
/// (`MetronomeLayout`).
///
/// A pure **free-play tool** (ADR 0046): exercises and command-anchored training routines now
/// live in the top-level **Practice** space, not here. The automator's role is *discovery* —
/// ramp until your hands break down — and the toolbar's bookmark opens **Presets** (ADR 0346): saved
/// tempos and bars to load back, and the two ways of saving the one on screen. The metronome feeds
/// Practice; it never owns an exercise.
struct MetronomeView: View {
    /// Full screen over what opened it, with a bar and a Back of its own: a phone's, and the song player's tempo
    /// carried here (ADR 0170). `false` where it's one of Home's places, beside the sidebar.
    let isCover: Bool
    @MadeOnce var engine: StandaloneMetronomeEngine
    /// Wall-clock times of recent taps for tap-tempo (`TempoMath.bpm(fromTapTimes:)`).
    @State private var taps: [TimeInterval] = []
    @Environment(\.dismiss) private var dismiss
    /// Whether the Time & feel sheet is showing — everything that shapes how the bar is filled.
    @State private var showingSettings = false
    /// The Presets sheet, **carrying the tempo and bar as they stood at the tap** (ADR 0260). During
    /// a ramp the live tempo *is* the discovery, and the click keeps running under the sheet, so the
    /// tempo can move while it is open.
    ///
    /// Held in `@State` and presented by item rather than read in the sheet's content closure: that
    /// closure re-runs on every body pass, and this body reads `engine.bpm`, so a tempo read there
    /// would be whichever one the last re-render saw.
    @State private var browsing: MetronomeSnapshot?
    /// The preset on the click, or `nil` (ADR 0346).
    @State var loadedPreset: MetronomePreset?
    /// Whether an *Update* failed to save (ADR 0318).
    @State var updateFailed = false
    /// An *Update* tapped without the plan: the wall is up, and this is what it would write (ADR 0415 D1).
    @State var updateWaiting: PresetUpdate?
    /// A preset somebody sent, waiting on *Replace your chords?* (ADR 0415 D5).
    @State var sentWaiting: MetronomePresetSetting?
    /// Counts the sent presets put on the click and the ones begun, so each starts once (`startOnceReady`).
    @State var sentPlays = (asked: 0, begun: 0)
    @Environment(PlanStore.self) var plan: PlanStore?
    /// The local profile (ADR 0113 S2), read for the same reason the exercise library reads it: a
    /// drill saved from here should open on the instrument you actually play.
    @Query private var profiles: [Profile]
    /// Whether the keyboard is up, for the tempo or an automator field. The pinned transport steps
    /// aside while it is: the field being typed into otherwise ends up squeezed against the Start
    /// button, half hidden, and the keyboard's checkmark floats over Start's trailing edge.
    @State var keyboardUp = false
    @Environment(\.dynamicTypeSize) var typeSize
    @Environment(\.modelContext) var modelContext
    @Environment(\.scenePhase) private var phase
    @Environment(RootNavigation.self) var root: RootNavigation?
    /// When the click started, so that ending it can log the time as practice (ADR 0242). See
    /// `endSession()`.
    @State var runLog = MetronomeRunLog()
    /// The band sheet, open at a page (ADR 0353 D5), or `nil`.
    @State var bandPage: MetronomeBandSheet.Page?
    /// The ramp's own sheet (ADR 0353 D4).
    @State var showingRamp = false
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
    /// tempo-carry gateway (ADR 0170). `nil` (the Home hub's route, and every preview) opens it as it was
    /// last played (ADR 0415 D2).
    ///
    /// Seeded here, before the first body pass, rather than in `onAppear`: the readout, the marking
    /// and the tape all read `engine.bpm` while the body runs, so a later write would show 90 for
    /// a frame and then jump. Through `setBPM` rather than a seeding initialiser so the carried
    /// tempo meets the **same clamp** every other way in meets — a song at 1.5× can read past 300.
    /// Its two side effects are both `transport`-guarded and this engine is `.stopped`: there is no
    /// phase to re-anchor and nothing to publish to Now Playing.
    init(initialBPM: Int? = nil, isCover: Bool = true) {
        self.isCover = isCover
        _engine = MadeOnce(wrappedValue: Self.engine(at: initialBPM))
    }

    static func engine(at bpm: Int?, lastPlayed defaults: UserDefaults = .standard) -> StandaloneMetronomeEngine {
        // A click started outside Red Moon, going with no screen: this is its screen now, and it never stops (ADR 0405 D5).
        guard let bpm else { return LoneClick.shared.handOver() ?? .asLastPlayed(in: defaults) }
        let engine = StandaloneMetronomeEngine(band: .metronome)
        engine.setBPM(bpm)
        return engine
    }

    var body: some View {
        Group {
            if isCover { NavigationStack { screen } } else { screen.navigationTitle("Metronome") }
        }
        .keepAwakeDuringPractice()   // Settings V1 (ADR 0050)
        // The free-play metronome is the **only** host that offers click withdrawal (ADR 0132 §4, as
        // amended): opt in explicitly, so no screen inherits it by sharing the engine type.
        .onAppear { engine.allowsClickWithdrawal = true }
        .onAppear(perform: takeTheClick)
        .onChange(of: engine.transport) { old, new in
            runLog.transportChanged(from: old, to: new, at: engine.startedAt ?? .now)
            if old == .playing { keepAsLastPlayed() }
        }
        // Closed from the app switcher with the click going, nothing below runs, and the widget would say the time before.
        .onChange(of: phase) { if phase != .active, engine.transport == .playing { keepAsLastPlayed() } }
        // A widget or a Control Center button that opened this, or found it open (ADR 0396 D4).
        .onAppear(perform: startOnArrival)
        .onChange(of: root?.clickRequest) { startOnArrival() }
        .task(id: sentPlays.asked) { await startOnceReady() }
        .onChange(of: bandDuck) { _, duck in engine.setBandDuck(duck) }
        .onDisappear { endSession(); LoneClick.shared.closed(engine) }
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
        .sheet(item: $bandPage) { page in
            if let drone = engine.drone, let groove = engine.groove {
                MetronomeBandSheet(engine: engine, drone: drone, chords: engine.chords, groove: groove, page: page)
            }
        }
        .sheet(isPresented: $showingRamp) {
            MetronomeRampSheet(engine: engine) { startClick(engine.startAutomatorRun) }
        }
        .sheet(item: $browsing) { snapshot in
            MetronomePresetSheet(snapshot: snapshot, defaultInstrument: defaultInstrument,
                                 loadedUID: loadedPreset?.uid, onLoad: load,
                                 onDelete: unloadIfLoaded)
        }
        .planWall(.presets, for: $updateWaiting, then: write)
        .replaceChordsAlert(for: $sentWaiting, then: play)
        .saveFailedAlert(isPresented: $updateFailed) { updateFailed = !modelContext.saveOrLog() }
    }

    /// The screen in its bar, laid out for the room it's offered (`MetronomeLayout`).
    private var screen: some View {
        GeometryReader { space in
            let layout = MetronomeLayout(size: space.size, bottomInset: space.safeAreaInsets.bottom,
                                         largeText: typeSize.isAccessibilitySize)
            Group {
                if layout == .phone { phone } else { wide(layout, in: space.size) }
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .background(PocketColor.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Back arrow + title + bookmark — one control either side, so the title sits centred.
            // The meter used to be the second trailing control, and the pair was wide enough
            // that iOS moved the title off centre to fit it; it now sits under the beat dots.
            if isCover {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.backward")
                    }
                    .tint(PocketColor.metronome)
                    .accessibilityLabel("Back")
                }
            }
            ToolbarItem(placement: .principal) {
                MetronomeTitle(engine: engine)
            }
            // **Presets** (ADR 0346 D5) — the journal pencil's old slot, then *Save as exercise*'s
            // (ADR 0260), which is now a row in the sheet.
            ToolbarItem(placement: .topBarTrailing) {
                presetsButton
            }
        }
    }

    /// A phone's: playing is the stage view; stopped and paused are A, where Pause reaches the setup
    /// (ADR 0363 D1). `BeatIndicator` is an isolated struct so the engine's ~50 Hz `currentBeat` updates
    /// re-render only it — not this body, which would otherwise rebuild the controls (and dismiss the
    /// time-signature menu) on every beat.
    private var phone: some View {
        VStack(spacing: 0) {
            if engine.transport == .playing {
                stage
            } else {
                controls
            }
            // The buttons stay pinned below — except while typing. Playing, the band row sits above
            // them, so the chord card coming or going moves neither (ADR 0363 D5).
            if !keyboardUp {
                VStack(spacing: 14) {
                    if engine.transport == .playing {
                        StageBandRow(engine: engine) { bandPage = .mix }
                    }
                    transport
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                .padding(.top, 12)
            }
        }
    }

    /// Layout A (ADR 0353 D1): the beat row and Time & feel, the tempo and its tape, and the band's tiles.
    /// Stopped and paused (ADR 0363 D1).
    private var controls: some View {
        ScrollView {
            VStack(spacing: 20) {
                // The dots and the meter read as one thing: how the bar is counted, and the
                // control that sets it. The dots are the row's editor (ADR 0326).
                VStack(spacing: 8) {
                    VStack(spacing: 2) {
                        BeatIndicator(engine: engine, editable: true)
                        beatHint
                    }
                    meterChip
                    loadedPresetControls
                }
                VStack(spacing: 4) {
                    tempoReadout
                    TempoTape(engine: engine)
                }
                bandSection
            }
            .padding(24)
        }
        .scrollsPastItsButtons()       // it's in a sheet when the song player's tempo brings you here
        .scrollDismissesKeyboard(.interactively)
    }

    var beatHint: some View {
        Text("Tap a beat to change it")
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityHidden(true)   // each beat's hint says it
    }

    /// The instrument a drill saved from here picks up (ADR 0116) — the profile's preferred
    /// instrument when declared, else guitar. Mirrors `ExerciseLibraryView`, so a bass player's
    /// tempo isn't silently saved as a guitar drill.
    private var defaultInstrument: Instrument {
        profiles.first?.preferredInstrument ?? .guitar
    }

    /// The bookmark. The tempo goes in the **value**, not the label, so the label stays fixed for
    /// VoiceOver's rotor and for UI tests to find (ADR 0260 D1).
    private var presetsButton: some View {
        Button {
            browsing = MetronomeSnapshot(setting: screenSetting)
            haptic(.medium)
        } label: {
            Image(systemName: "bookmark")
        }
        .tint(PocketColor.metronome)
        .accessibilityLabel("Presets")
        .accessibilityValue("\(engine.bpm) beats per minute")
    }

    // MARK: - Tempo readout

    /// The tempo, large, with − and + hugging a box sized for three digits, so the buttons never move
    /// as the tempo crosses 99 (ADR 0353 D1). The number is **typable** (`TypableTempo`).
    private var tempoReadout: some View {
        VStack(spacing: 2) {
            HStack(spacing: 10) {
                tempoStepper(symbol: "minus", label: "Decrease tempo", delta: -1)
                TypableTempo(engine: engine, readout: .stopped)
                tempoStepper(symbol: "plus", label: "Increase tempo", delta: 1)
            }
            // Free play is where the click withdrawal lands hardest (ADR 0132 §7a) — the eyes are on the
            // hands and the click is the only reference — so the caption carries its word here too. Its
            // own view, so the per-tick read doesn't rebuild these controls.
            RunTempoCaption(engine: engine, fallback: "BPM · \(engine.tempoMarking.name)",
                            tint: PocketColor.metronome)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(engine.bpm) beats per minute, \(engine.tempoMarking.name)")
    }

    // MARK: - Tap tempo

    /// **TAP**, beside Start (ADR 0353 D2): one button, in reach of the thumb that starts the click. It
    /// replaced the pair either side of the slider, one of which VoiceOver never met (ADR 0213).
    var tapButton: some View {
        Button { recordTap() } label: {
            Text("TAP")
                .font(.futura(.headline, weight: .bold))
                .tracking(1)
                .foregroundStyle(PocketColor.textPrimary)
                // `minWidth`, not `width`: at an accessibility text size a hard width truncated the word
                // to a bare "…".
                .frame(minWidth: 76, minHeight: 56)
                .padding(.horizontal, 4)
                .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Tap to set tempo")
    }

    /// The tempo −/+ steppers: a single tap nudges ±1 BPM; holding auto-repeats and accelerates
    /// (shared `StepperButton`, V1 feedback #3 follow-up). `adjustBPM` clamps to `bpmRange`, so the
    /// step closure stays pure and `StepperButton` owns the hold-repeat haptics.
    func tempoStepper(symbol: String, label: String, delta: Int, diameter: CGFloat = 56) -> some View {
        StepperButton(symbol: symbol, label: label, tint: PocketColor.metronome,
                      fill: PocketColor.metronomeCircleWash, diameter: diameter,
                      glyphFont: .futura(.title3, weight: .semibold)) {
            engine.adjustBPM(by: delta)
        }
    }

    /// Reuses TempoMath (ADR 0024 / 0043).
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
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Time and feel. \(engine.feel.spokenSummary)")
    }
}

#Preview("Metronome") {
    MetronomeView()
}
