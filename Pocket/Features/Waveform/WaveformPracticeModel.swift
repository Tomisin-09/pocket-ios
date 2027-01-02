import SwiftData
import SwiftUI

/// State + behaviour for the practice screen (design brief §4.1), extracted from
/// `WaveformPracticeView` so the view stays thin and the gesture/loop handlers have
/// a shared home. Bound to a persisted `Song`: `loops`/`markers` are its SwiftData
/// relationships, created/edited/deleted through `context`. The view observes this
/// model; handlers live in `WaveformPracticeModel+Actions.swift`. See ADRs 0007 & 0011.
@MainActor
@Observable
final class WaveformPracticeModel {

    /// The persisted song being practised, and the context its data lives in.
    let song: Song
    let context: ModelContext

    // UI state.
    /// Playback rate (× of original). The observer feeds the walkthrough, and only for
    /// player-driven changes — arming a loop writes this too (ADR 0089), and the app's own write is
    /// not the player trying the speed.
    var speed: Double = 1.0 {
        didSet {
            guard speedIsUserDriven, speed != oldValue else { return }
            recordWalkthrough(.speedChanged(to: speed))     // beat 2 (ADR 0149): the player's hand only
        }
    }

    /// How the observer above tells a player's drag from the app's own write.
    var speedIsUserDriven = false
    /// True while a finger is down on the waveform (scrub / handle drag). Drives the
    /// swipe-back guard so a scrub near the left edge can't pop the screen (ADR 0030).
    var isScrubbing = false
    /// What the drag in hand can feel, and where it last was (ADR 0441). Nothing while no finger is down or the switch is off.
    @ObservationIgnored var dragFelt: (detents: DragDetents, last: Double?)?
    var loopsExpanded = true
    var markersExpanded = false
    /// Snags start folded (ADR 0202 D2): the panel is a way to reach and remove marks, not a list
    /// anyone opens the screen to read, and an open one would push Loops and Markers down.
    var snagsExpanded = false
    /// Under an iPad's transport (`PracticeMarkersAndSnags`, ADR 0382 D4) markers and snags are open whenever
    /// they hold something, since side by side an open panel pushes nothing down; empty, they say *None*, as
    /// the list does. `nil` until the player folds or opens one there, which then stays, apart from the list's.
    var markersOpenUnderTransport: Bool?
    var snagsOpenUnderTransport: Bool?
    /// The song's tab under the loops on an iPad (ADR 0386): open once any loop has notes, until it's folded.
    var tabOpen = true
    /// *Tab · None*, opened to say where its notes come from.
    var tabHelpOpen = false

    /// Pinch-to-zoom: the fraction of the song the detail waveform shows (`1` =
    /// whole song). Paired with `viewportStart` to form the `viewport` window.
    var zoomSpan: Double = 1

    /// Page-mode (ADR 0010): the **anchored** left edge of the visible window (a song
    /// fraction). Owned state — not derived from the playhead — so the window holds
    /// still while the playhead sweeps across it, then pages forward (see
    /// `advancePageIfNeeded`). `0` with `zoomSpan == 1` is the whole song.
    var viewportStart: Double = 0

    // Audio engine + the waveform amplitudes it's showing.
    let engine = PracticeAudioEngine()
    var amplitudes: [Double]

    /// Lock-screen / Control Center bridge (ADR 0025). Owned here because Now
    /// Playing needs both the song's metadata and the engine's transport. Its
    /// command targets are removed in `endPlaybackSession` on screen exit.
    @ObservationIgnored let nowPlaying = NowPlayingController()
    /// Rate-limits throttled Now Playing pushes (playhead ticks): transport and
    /// rate changes force a push, the 30 Hz playhead does not.
    @ObservationIgnored var lastNowPlayingPush: Date = .distantPast

    /// Crisp deep-zoom (ADR 0020): a re-downsample of just the visible window, read
    /// from the source file at full detail, with the song range it covers. `nil` when
    /// zoomed out (the stored `amplitudes` already cover the whole song) or while a
    /// read is in flight — the view falls back to stretching `amplitudes`.
    var detailBars: WaveformDetailBars?

    /// The resolved source file (imported file or demo sample) crisp deep-zoom reads
    /// windowed slices from. Held for the model's lifetime alongside `fileAccess`.
    /// Internal (not `private(set)`) so the `+Audio` load split can set it.
    var sourceURL: URL?

    /// Debounced windowed-read task and a small insertion-ordered window cache so
    /// paging back and forth reuses prior reads instead of hitting the file again.
    @ObservationIgnored var detailRefreshTask: Task<Void, Never>?
    @ObservationIgnored var detailCache: [String: [Double]] = [:]
    @ObservationIgnored var detailCacheOrder: [String] = []

    /// True while the song's audio is being opened/prepared, so the view can show a
    /// loading overlay instead of an apparently-frozen surface (the file open and the
    /// demo-sample render both run off the main actor). Internal so the `+Audio`
    /// load split (its only writer) can set it.
    var isLoadingAudio = false

    /// True when the song's audio could not be opened — the bookmark no longer
    /// resolves (file moved/deleted, access revoked) or the file failed to read.
    /// The view shows an honest "couldn't load" notice instead of a silently dead
    /// transport (audit 2026-07-05). Set by the `+Audio` load split.
    var audioLoadFailed = false

    /// Holds the imported file's security scope open while it plays (the engine reads
    /// lazily); released automatically when this model — and so this property — is
    /// deallocated. `nil` for the generated demo sample. Internal so the `+Audio`
    /// load split can set it.
    var fileAccess: SecurityScopedAccess?

    /// The active loop, tracked by its stable `Loop.uid`. Starts `nil` on every
    /// screen entry — practice opens on the **full song**, not silently armed to a
    /// saved region (ADR 0029). A loop only arms when you tap its row, punch a new
    /// one, or run an automator.
    ///
    /// The `didSet` is the single choke point for **last-practiced speed** (ADR 0040/0044):
    /// whenever the active loop changes, the *outgoing* loop's `speed` is persisted into its
    /// `lastPracticedSpeed` (one place, on leave, not per tick), so re-arming resumes there. A
    /// just-deleted loop is skipped (no longer in `loops`). It also maintains the **song-level**
    /// resume-tempo invariant "no loop armed ⇒ `speed` is the song's tempo" (ADR 0044): bank the
    /// song's speed when the first loop arms, restore it when the last loop disarms — so a loop's
    /// speed never leaks into `song.lastPracticedSpeed`.
    var activeLoopID: UUID? {
        didSet {
            guard oldValue != activeLoopID else { return }
            if let previous = loops.first(where: { $0.uid == oldValue }) {
                previous.lastPracticedSpeed = speed
            }
            switch SongTempoTransition.forActiveLoopChange(wasArmed: oldValue != nil,
                                                           nowArmed: activeLoopID != nil) {
            case .bankSongTempo: song.lastPracticedSpeed = speed     // full song → loop: bank it
            case .restoreSongTempo: speed = song.resumeSpeed         // loop → full song: restore it
            case .none: break
            }
            syncPlayedTime()        // a different loop, or none, is now what sounds (ADR 0322)
        }
    }

    /// What the practice log will be told this visit sounded, and as what (ADR 0322). Brought up to
    /// date after every change that could move it, taken once as the screen closes: `+PracticeLog`.
    @ObservationIgnored var playedTime = SongPlayerTime()
    // Edit-sheet targets are held as `uid`-keyed `StableRef`s, not the raw @Model, so a SwiftData
    // autosave promoting a freshly-created loop/marker's temporary `persistentModelID` doesn't read as
    // an identity change and dismiss the open sheet mid-edit (see `StableModelRef`).
    var editingLoop: StableRef<Loop>?
    /// The "Auto" swatch colour for whatever `editingLoop` holds. Resolved once, when the sheet
    /// is opened, because `LoopColor.derivedColor` walks every loop on the song and the sheet's
    /// content closure is re-evaluated whenever its presenting body is.
    var editingLoopAutoColor: Color = PocketColor.loopPalette.first ?? .gray
    var editingMarker: StableRef<Marker>?
    /// The snag whose line is being written, from a hold on its *Snags* row (ADR 0238).
    var editingSnag: StableRef<Snag>?
    /// The loop *Active listening* is open on, from *Tab · None* (ADR 0386).
    var listeningTo: StableRef<Loop>?

    /// Open the loop edit sheet, resolving its auto colour up front (see `editingLoopAutoColor`).
    func editLoop(_ loop: Loop) {
        editingLoopAutoColor = LoopColor.derivedColor(for: loop, among: loops)
        editingLoop = StableRef(value: loop)
    }
    /// The loop being trained full-screen via "Practice now" from the edit sheet (ADR 0082). Set only
    /// after the edit sheet dismisses (see `pendingPracticeLoop`), so the run cover never races the
    /// sheet's dismissal; exiting the run returns to the waveform it launched from.
    var practiceLoop: Loop?
    /// Staged by the edit sheet's "Practice now" so the run launches from the sheet's `onDismiss`
    /// (`launchPendingPractice`), never mid-dismiss.
    var pendingPracticeLoop: Loop?
    /// The loop whose automator (speed ramp) is being set up (drives the sheet, ADR 0013).
    var editingAutomatorLoop: StableRef<Loop>?
    /// Drives the tap-tempo / manual BPM sheet (ADR 0024), opened from "Set BPM".
    var settingBPM = false
    /// Drives the read-first `SongDetailsSheet` (Edit → `SongEditSheet`), opened by holding the title.
    var showingSongDetails = false
    /// Edit song, straight from the song's shift chip (ADR 0305 D4). A `Bool`, as `SongDetailsSheet`'s
    /// nested edit is: `Song` has no stable `uid` to present by (docs/swiftdata-gotchas.md).
    var showingSongEdit = false
    /// Drives `SongPlayerSettingsSheet`, opened by holding *Loop controls* (ADR 0163). A plain
    /// `Bool` because what it presents is global `@AppStorage` — there's no model whose identity could
    /// change underneath it, so ADR 0090's stable-`uid` rule has nothing to apply to.
    var showingPlayerSettings = false
    /// The tempo the BPM callout was holding when it was held (ADR 0170) — drives the carry
    /// chooser. **A snapshot, not a live read.** The number is captured at the hold and carried on
    /// this value, for the reason `PendingDrill` captures the metronome's tempo at the tap
    /// (ADR 0260): a sheet's content closure re-runs on every body pass, so a tempo read *there*
    /// would be whatever the last re-render saw rather than what the player reached for. Nothing on
    /// the screen can move the speed while the chooser is up, which is exactly why an accident here
    /// would be silent.
    var carryingTempo: CarriedTempo?

    /// A tempo lifted off the callout, on its way somewhere else (ADR 0170). Its own identity, not
    /// the BPM, so holding the same tempo twice re-presents the chooser (ADR 0090's rule about
    /// `item:`-bound presentations, arrived at from the other direction: this identity is stable
    /// because it is minted here and never touches SwiftData).
    struct CarriedTempo: Identifiable, Hashable {
        let id = UUID()
        let bpm: Int
    }

    /// In-song metronome click (ADR 0026). The click rides `beatGrid` and follows
    /// playback speed; it never alters the song's stored BPM. Only available when the
    /// song has a grid (both tempo and downbeat set).
    var metronomeOn = false

    /// Whole-song repeat (ADR 0124): playback wraps to the top instead of stopping at the file's
    /// end. **Session state, not persisted** — it's a "keep going while I work this passage" mode,
    /// like the armed loop it complements, and ADR 0029 wipes the session knobs on exit.
    var repeatsSong = false

    init(song: Song, context: ModelContext) {
        self.song = song
        self.context = context
        self.amplitudes = song.amplitudes
        // Clean state on entry (ADR 0029): no loop armed — open on the full song, but at the
        // **speed you last practised it at** (ADR 0044), not always 1×. `loadAudio` pushes this
        // to the engine via `setRate(speed)`. Loops still open at 1× until armed.
        self.speed = song.resumeSpeed
    }

    /// The song's loops/markers in a stable display order (SwiftData relationships),
    /// **minus anything inside an open undo window**. A delete here is deferred — the row
    /// hides now, the object is destroyed when the window closes (ADR 0125) — so this one
    /// filter is what makes a pending delete disappear from the list, the waveform lanes
    /// and the minimap at once. Everything on this screen reads the loops through here.
    var loops: [Loop] {
        pendingDeletedLoopUIDs.isEmpty ? song.loopsByStart
            : song.loopsByStart.filter { !pendingDeletedLoopUIDs.contains($0.uid) }
    }
    var markers: [Marker] {
        pendingDeletedMarkerUIDs.isEmpty ? song.markersByTime
            : song.markersByTime.filter { !pendingDeletedMarkerUIDs.contains($0.uid) }
    }

    /// Rows hidden by a deferred delete, keyed by stable `uid` (ADR 0125). Cleared by Undo;
    /// drained by the commit that finalises the delete.
    var pendingDeletedLoopUIDs: Set<UUID> = []
    var pendingDeletedMarkerUIDs: Set<UUID> = []

    /// Multi-select state for the two reference panels (ADR 0125) — entered by holding a
    /// panel header, exited by Done. Session-only, like every other practice-screen mode.
    var loopSelection = PanelSelection()
    var markerSelection = PanelSelection()
    /// Drives the bulk practice-categories sheet. A `Bool`, not the selected loops: a
    /// just-created loop's `persistentModelID` flips on first autosave and would dismiss an
    /// `item:`-bound sheet mid-edit (ADR 0090). The sheet reads `selectedLoops` on demand.
    var showingLoopBulkEdit = false

    /// The ephemeral **A/B span** (ADR 0041) — the live, gate-free creation region set by
    /// playing along; `abEditingLoop` holds a *saved* loop lifted in for a range edit (Save
    /// writes back). Transient (ADR 0029); behaviour in `+ABSpan.swift`.
    var abSpan: ABSpan = .idle {
        didSet {
            guard abSpan != oldValue else { return }
            walkthroughSpanDidChange(from: oldValue)
            syncPlayedTime()        // a span open is making or changing a loop: Exploring (ADR 0322)
        }
    }
    var abEditingLoop: Loop?

    /// The first-song walkthrough (ADR 0149) — `nil` on every visit but the one that runs it, and on
    /// that one once it ends. The starter track's scripted first beat rides beside it (ADR 0220 D3),
    /// `nil` on any other song. Behaviour in `+Walkthrough.swift`.
    var walkthrough: SongWalkthrough?
    var starterScript: StarterTrackScript?
    /// The session's hints (ADR 0220 D4, ADR 0249 D3), beside the beats, on any song the walkthrough
    /// runs on. Outlives both the script and the last beat: a row hint arrives after the ceremony, when
    /// no beat is left.
    var starterHints: StarterTrackHints?
    /// The playhead on the previous frame, for the script's crossing test. Never observed.
    @ObservationIgnored var lastWalkthroughTick: TimeInterval = 0

    /// Hold-drag spatial set (ADR 0041, secondary to play-along): the anchor fraction
    /// (the playhead) where the hold fired; the drag extends A↔B from here.
    @ObservationIgnored var dragSelectAnchor: Double?
    /// True *while* a hold-drag is painting the span, before release — the green wash
    /// renders but the A/B strip + handles hold back until the drag commits.
    var isDragSelecting = false

    /// "Set the 1 on the waveform" (ADR 0024): the downbeat fraction being placed by
    /// dragging a handle, snapped to the nearest transient peak on release. Non-nil ⇒
    /// the downbeat-set overlay is active (its own confirm toolbar; the transport locks
    /// like a capture). Confirming writes `Song.downbeatSeconds`; cancelling discards.
    var downbeatDraft: Double?

    /// When the downbeat placement was launched from the BPM sheet ("Set the 1 on the
    /// waveform"), re-present that sheet once the 1 is confirmed/cancelled so the user
    /// lands back in the tempo editor rather than on a bare waveform.
    @ObservationIgnored var resumeBPMSheetAfterDownbeat = false

    /// A transient "Deleted X · Undo" toast after a destructive action (ADR 0019).
    /// Auto-dismisses after a few seconds; tapping Undo runs its closure.
    var undoToast: UndoToast?
    /// The pending auto-dismiss for `undoToast`, cancelled when it's replaced or acted
    /// on. Internal (not `private`) so the `+Actions` extension in its own file can
    /// manage it; `@ObservationIgnored` so the timer handle isn't observed.
    @ObservationIgnored var undoDismiss: Task<Void, Never>?
    let undoClock = UndoMessageClock()

    /// Read-only BPM display: round(songBPM × speed) — brief §4.1 speed bar.
    /// `nil` when the song has no known tempo (see ADR 0004); the speed
    /// multiplier still works regardless.
    var displayedBPM: Int? {
        song.bpm.map { Int((Double($0) * speed).rounded()) }
    }

    /// Live **song-time** position (seconds) — what the BPM sheet captures per tap and
    /// when marking the 1. Song-time (not wall-clock) so tapping inside a loop or at a
    /// reduced speed still reads the song's true tempo and phase (ADR 0024).
    var currentSongTime: TimeInterval { engine.currentTime }

    /// The loop currently loaded into the transport/waveform, if any.
    var activeLoop: Loop? { loops.first { $0.uid == activeLoopID } }

    /// Backing store for `beatGrid`'s memoisation — the grid and the inputs it was built from.
    /// Lives here because a stored property can't be declared in an extension; everything that
    /// reads it is in `+Grid.swift`, which is why it's `internal` rather than `private` (Swift
    /// has no cross-file-private for a single type).
    ///
    /// `@ObservationIgnored` so filling the cache during a `body` pass doesn't itself invalidate
    /// that body — the observation the caller wants is on the song's tempo fields, which the
    /// getter reads before consulting the cache.
    @ObservationIgnored var gridCache: (key: GridKey, beats: [BeatGrid.Beat])?

    // MARK: - Derived transport state
    // Automator (per-loop speed ramp, ADR 0013) lives in `+Automator.swift`.

    /// Live playhead as a fraction of the song (0...1), driven by the engine.
    var playheadFraction: Double {
        engine.duration > 0 ? engine.currentTime / engine.duration : 0
    }

    /// Effective song length — the engine's once loaded, else the mock's.
    var duration: TimeInterval {
        engine.duration > 0 ? engine.duration : song.duration
    }

    /// The visible window of the song (song fractions): the owned `viewportStart`
    /// plus `zoomSpan`, clamped inside `0...1`. Drives both the waveform render and
    /// the minimap box. Paged (not playhead-centred) — see `advancePageIfNeeded`.
    var viewport: (start: Double, end: Double) {
        let span = zoomSpan.clamped(to: 0...1)
        let start = viewportStart.clamped(to: 0...max(0, 1 - span))
        return (start, start + span)
    }

    /// True when zoomed in (showing less than the whole song) — drives the Fit/1×
    /// reset affordance.
    var isZoomed: Bool { zoomSpan < 0.999 }

    /// True while range-editing a saved loop via the A/B span (ADR 0041) — the reference
    /// area dims to focus the waveform.
    var isRangeEditing: Bool { abEditingLoop != nil }

    /// True while placing the downbeat on the waveform (ADR 0024) — drives the
    /// downbeat handle, its confirm toolbar, and the transport lock.
    var isSettingDownbeat: Bool { downbeatDraft != nil }

    /// The bars currently drawn on the waveform and the song range they cover: the
    /// crisp zoomed window when present (ADR 0020), else the whole-song envelope. The
    /// downbeat snap searches these, so zooming in sharpens the peaks it can catch.
    var displayedBars: WaveformDetailBars {
        detailBars ?? WaveformDetailBars(bars: amplitudes, start: 0, end: 1)
    }

    var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

}
