import SwiftUI

/// **The band** (ADR 0353 D5): one sheet with a page per part. Mix, Click, Drone, Chords (ADR 0358) and
/// Groove (ADR 0361) on the metronome. On an exercise it is **Backing** (ADR 0368 D2, D3), the sheet of
/// the screen's one Backing row: the same pages (ADR 0369 D3), tinted for Practice and opening on Click,
/// whose page there is the click's Time & feel rather than its sound, and last the drill's own Notes
/// (ADR 0416), where the recorded guitar can play them.
///
/// Full height (ADR 0358 D8, after the phone): the Chords page needs the room. On the metronome the click
/// plays on underneath while a part is changed; Done brings the screen back.
struct MetronomeBandSheet: View {

    enum Page: String, CaseIterable, Identifiable {
        case mix, click, drone, chords, groove, notes

        var id: String { rawValue }

        var title: String {
            switch self {
            case .mix: "Mix"
            case .click: "Click"
            case .drone: "Drone"
            case .chords: "Chords"
            case .groove: "Groove"
            case .notes: "Notes"
            }
        }
    }

    let engine: StandaloneMetronomeEngine
    let drone: MetronomeDrone
    /// The band's chords: the metronome's, or an exercise's (ADR 0369). `nil` leaves the Chords page out.
    let chords: MetronomeChords?
    let groove: MetronomeGroove
    /// On an exercise, a strum drill whose click plays its pattern: its Click page sets only the meter
    /// (ADR 0365 D4).
    let playsStrumPattern: Bool
    /// What an exercise's chords are heard at before Start: its tempo, which its engine takes only as a run begins.
    let exerciseBPM: Int?
    @State private var page: Page
    /// What a tap on the Groove and Chords pages plays before Start (ADR 0430 D4).
    @MadeOnce private var previews = BandPreviewPlayer()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    init(engine: StandaloneMetronomeEngine, drone: MetronomeDrone, chords: MetronomeChords?,
         groove: MetronomeGroove, page: Page, playsStrumPattern: Bool = false, exerciseBPM: Int? = nil) {
        self.engine = engine
        self.drone = drone
        self.chords = chords
        self.groove = groove
        self.playsStrumPattern = playsStrumPattern
        self.exerciseBPM = exerciseBPM
        _page = State(initialValue: page)
    }

    private var onExercise: Bool { engine.bandHost == .exercise }

    /// The pages this band has: every part's, on the metronome and on an exercise (ADR 0368 D3, 0369 D3), and the
    /// drill's notes where there are some to play (ADR 0416 D1).
    private var pages: [Page] {
        Page.allCases.filter { page in
            switch page {
            case .mix, .click, .drone, .groove: true
            case .chords: chords != nil
            case .notes: engine.notes?.line != nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Part", selection: $page) {
                    ForEach(pages) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                // A routine's block has no Backing row (ADR 0365 D2), so the sheet says where it's set.
                if onExercise {
                    Text("In a routine this plays as saved. Change it here.")
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                        // Above the page, so it doesn't scroll away: at the largest sizes it took three lines,
                        // a sixth of the sheet, on every page.
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                }
                switch page {
                case .mix: BandMixPage(engine: engine, drone: drone, chords: chords, groove: groove)
                case .click:
                    if onExercise {
                        TimeAndFeelForm(engine: engine, host: .exercise(playsStrumPattern: playsStrumPattern))
                    } else {
                        BandClickPage(engine: engine)
                    }
                case .drone: BandDronePage(engine: engine, drone: drone)
                case .chords:
                    if let chords {
                        BandChordsPage(engine: engine, chords: chords, previews: previews,
                                       bpm: exerciseBPM ?? engine.bpm)
                    }
                case .groove: BandGroovePage(engine: engine, groove: groove, previews: previews)
                case .notes: if let notes = engine.notes { BandNotesPage(engine: engine, notes: notes) }
                }
            }
            .environment(\.bandTint, engine.bandHost.tint)
            .environment(\.bandCardWash, engine.bandHost.cardWash)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(onExercise ? "Backing" : "The band")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(engine.bandHost.tint)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear(perform: getReady)
        .onChange(of: page) { _, _ in
            previews.stop()
            getReady()
        }
        // Resumed from the lock screen, the metronome takes over.
        .onChange(of: engine.isPlaying) { _, isPlaying in
            if isPlaying { previews.stop() } else { getReady() }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .background { previews.stop() } }
        .onDisappear { $previews?.stop() }
    }

    /// The recordings the page's taps play, loaded as it opens. With the metronome playing they're heard there.
    private func getReady() {
        guard !engine.isPlaying else { return }
        switch page {
        case .groove: previews.getReady(.drums)
        case .chords: if let chords { previews.getReady(.chords(chords.settings.loop.sound)) }
        case .mix, .click, .drone, .notes: break
        }
    }
}

extension StandaloneMetronomeEngine.BandHost {
    /// The band sheet's colour: the metronome's, or Practice's on an exercise, as its Time & feel is
    /// (ADR 0365 D3, 0368 D3).
    var tint: Color { self == .exercise ? PocketColor.practice : PocketColor.metronome }

    /// What an unpicked key or a part's card sits on, in the same colour.
    var cardWash: Color { self == .exercise ? PocketColor.practiceCardWash : PocketColor.metronomeCardWash }
}

// MARK: - Click

/// The click's sound: the same setting as Settings ▸ Sound & feel, a second door to it. Playing, a new
/// sound is heard from the next click; stopped, a tap plays two bars of it. The metronome's alone.
private struct BandClickPage: View {
    let engine: StandaloneMetronomeEngine

    var body: some View {
        List {
            MetronomeSoundSection(liveClick: engine)
            Section {
            } footer: {
                Text("Accents, subdivision and swing stay in Time & feel: they change the bar, not the sound.")
            }
        }
        .scrollContentBackground(.hidden)
    }
}
