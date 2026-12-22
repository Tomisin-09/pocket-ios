import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The core practice screen (design brief §4.1): a fixed practice cockpit over a
/// scrollable reference area, driven (for now) by mock song data plus a generated
/// dev audio sample. Real playback runs through `PracticeAudioEngine`; the three
/// transport modes are live as a gesture engine (Scroll/Tap/Fine — ADRs 0003,
/// 0005). Loop capture is a keyboard-free confirm step then a naming sheet.
///
/// State + handlers live in `WaveformPracticeModel` (ADR 0007); this view is the
/// thin body that observes and binds to it. Sections live in
/// `WaveformSections.swift`; shared chrome in `WaveformChrome.swift`.
struct WaveformPracticeView: View {

    @State private var model: WaveformPracticeModel
    // The window's layout (ADR 0382 D2): `.short` is the side-rail layout (ADR 0042). On an iPhone
    // that is landscape, as `verticalSizeClass` said before; an iPad never reports a compact one,
    // so it reads the window's size instead. Measured on this screen, which fills the window.
    @State private var windowLayout: WindowLayout = .phone
    // The space this screen has, which is less than the window when the sidebar stands beside it: the
    // player picks its columns from its own width (ADR 0382 D2, D4).
    @State private var playerSize: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    // Landscape only: the loops/markers reference is a slide-in drawer (ADR 0042), closed by
    // default so the waveform owns the full width; the top-bar menu button toggles it.
    @State private var drawerOpen = false
    // Relink (ADR 0148 §6) — repairing a song whose audio can't be found, without leaving the
    // screen the player came here to use.
    @State private var relinking = false
    @State private var relinkAlert: RelinkAlert?

    init(song: Song, context: ModelContext) {
        _model = State(initialValue: WaveformPracticeModel(song: song, context: context))
    }

    private var playerLayout: SongPlayerLayout { SongPlayerLayout(window: windowLayout, width: playerSize.width) }
    private var isLandscape: Bool { playerLayout == .rail }

    /// A one-shot message about a relink — the failure, or the success that needs a caveat.
    struct RelinkAlert {
        let title: String
        let message: String
    }

    /// Bool-bound like `LibraryView`'s import error, so the alert clears itself on dismiss.
    private var relinkAlertBinding: Binding<Bool> {
        Binding(get: { relinkAlert != nil }, set: { if !$0 { relinkAlert = nil } })
    }

    /// Repair this song's audio from a file the player picks (ADR 0148 §6). On success the screen
    /// simply starts working — no confirmation for the ordinary case, because the waveform
    /// redrawing and the transport coming alive *is* the confirmation.
    private func handleRelink(_ result: Result<[URL], Error>) {
        // Belt to the overlay's braces: a second pick landing mid-relink would race two decodes
        // onto the same `sourceID`, and the loser would overwrite the winner's copy.
        guard !model.isLoadingAudio else { return }
        guard case .success(let urls) = result, let url = urls.first else {
            if case .failure(let error) = result {
                relinkAlert = RelinkAlert(title: "Couldn’t open that file",
                                          message: error.localizedDescription)
            }
            return
        }
        Task {
            do {
                let outcome = try await model.relinkAudio(to: url)
                // A different *length* means a different recording, not a re-encode — and the
                // loops were drawn against the old one. Say so rather than letting the player
                // discover it as loops that play the wrong bars, but never delete their work
                // on the strength of a guess.
                if outcome.durationChangedMaterially {
                    relinkAlert = RelinkAlert(
                        title: "Song relinked",
                        message: "That file is a different length from the original, so this "
                            + "song's loops and markers may no longer line up. Nothing was "
                            + "deleted — you can adjust or remove them yourself.")
                }
            } catch {
                relinkAlert = RelinkAlert(title: "Couldn’t use that file",
                                          message: error.localizedDescription)
            }
        }
    }

    var body: some View {
        @Bindable var model = model
        ZStack {
            PocketColor.background.ignoresSafeArea()

            let layout = playerLayout
            switch layout {
            case .rail:
                landscapeLayout(model: model)
            case .phone, .stacked:
                portraitLayout(model: model, layout: layout)
            case .columns:
                PracticeColumns(model: model,
                                listWidth: SongPlayerLayout.listWidth(playerWidth: playerSize.width),
                                waveform: layout.waveform(playerSize: playerSize))
            }

            // Dim + spinner while the audio opens, so a slow file read reads as
            // "loading" rather than "frozen" (and blocks taps on half-ready controls).
            if model.isLoadingAudio {
                AudioLoadingOverlay()
                    .transition(.opacity)
            }

            // Honest failure state: the bookmark no longer resolves or the file
            // won't read — say so instead of presenting a dead transport, and hand
            // back a way off the screen rather than leaving the back chevron as the
            // only exit.
            if model.audioLoadFailed {
                AudioUnavailableNotice(cause: MissingAudioCause(audioFileName: model.song.audioFileName,
                                                                hasBookmark: model.song.bookmark != nil),
                                       onRelink: { relinking = true }, onLeave: { dismiss() })
                    .transition(.opacity)
            }
        }
        // Inside the window's reader, which frames this to exactly the offer: the player's own size.
        .onGeometryChange(for: CGSize.self) { $0.size } action: { playerSize = $0 }
        // The window's layout (ADR 0382 D2), from the space this screen is offered, not its content.
        .onWindowLayoutChange { windowLayout = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.isLoadingAudio)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.audioLoadFailed)
        .gestureHintLayer { model.gestureHintsCanShow }   // hold tips (ADR 0244)
        // Single selection: relink repairs *this* song, unlike the library's multi-select import.
        .fileImporter(isPresented: $relinking, allowedContentTypes: [.audio],
                      allowsMultipleSelection: false, onCompletion: handleRelink)
        .alert(relinkAlert?.title ?? "", isPresented: relinkAlertBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(relinkAlert?.message ?? "")
        }
        // Both orientations draw their own compact back button (portrait: inline with the
        // song strip; landscape: the back · title · menu bar), so the system nav bar is
        // hidden throughout — in portrait it otherwise reserved a tall empty band above the
        // song strip (no title set → wasted space). Hiding it lets the header rise to just
        // under the status bar (P1a; ADR 0042).
        .toolbar(.hidden, for: .navigationBar)
        .takesSidebarRoom(inBar: false)     // its header has the button (ADR 0382 D3)
        // Practice is the one screen that rotates (ADR 0042): more width = sharper
        // waveform + more precise A/B drag. Reverts to portrait-only on exit.
        .landscapeEnabled()
        .keepAwakeDuringPractice()   // Settings V1 (ADR 0050)
        // Don't carry an open drawer across a rotation back to portrait.
        .onChange(of: isLandscape) { _, landscape in if !landscape { drawerOpen = false } }
        // Stop a playhead scrub near the left edge from popping back to the library
        // (ADR 0030): suppress the interactive swipe-back while a finger is on the waveform.
        .background(SwipeBackGuard(disabled: model.isScrubbing))
        .overlay(alignment: .bottom) {
            if let toast = model.undoToast {
                UndoToastView(message: toast.message, detail: toast.detail, onUndo: model.performUndo)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(item: $model.editingLoop, onDismiss: {
            model.launchPendingPractice()
            model.walkthroughLoopEditClosed()   // a row hint, taken (ADR 0220 D4, ADR 0249 D3)
        }, content: { ref in
            loopEditSheet(ref.value)
        })
        .fullScreenCover(item: $model.practiceLoop) { loop in
            // "Practice now" from the edit sheet (ADR 0082): the loop trainer full-screen. The back
            // control returns to the waveform it launched from (a cover has no back button of its own;
            // standalone `LoopRunView` leaves the leading slot empty, so there's no conflict).
            NavigationStack {
                LoopRunView(loop: loop)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button { model.practiceLoop = nil } label: {
                                Image(systemName: "chevron.backward")
                            }
                            .accessibilityLabel("Back to waveform")
                        }
                    }
            }
        }
        .modifier(PanelRowSheets(model: model))     // a marker's edit sheet, a snag's line (ADR 0238)
        .sheet(item: $model.editingAutomatorLoop) { ref in
            let loop = ref.value
            // The ramp runs with the sheet up (ADR 0260 D3), so the sheet reads the engine's pass
            // count and transport directly; the speed itself still moves through `automatorAdvance`.
            AutomatorSheet(loop: loop, song: model.song, engine: model.engine,
                           onSet: { model.startAutomator(for: loop) },
                           onStop: { model.stopAutomator(for: loop) },
                           onResume: { model.engine.play() },
                           onSetCommand: { model.setCommand(of: loop, toPercent: $0) })
        }
        .sheet(isPresented: $model.showingSongDetails) {
            // Routed through the model rather than `SongRelinker` directly (ADR 0152): the engine
            // has this song's file open, and `SongFileStore.adopt` replaces those bytes in place.
            // `relinkAudio` stops the engine and reloads around the swap; the plain path would
            // leave a live `AVAudioFile` reading a file that no longer exists.
            SongDetailsSheet(song: model.song, replaceAudio: { try await model.relinkAudio(to: $0) },
                             onOpenNestedAudio: model.pauseForNestedAudio,
                             // The waveform is underneath: closing the sheet is the whole trip (ADR 0232 D7).
                             onShowWaveform: { model.showingSongDetails = false },
                             heldLoop: model.activeLoopID)
        }
        .sheet(isPresented: $model.showingSongEdit) { SongEditSheet(song: model.song) }
        // The player's own settings, from holding *Loop controls* on the status line (ADR 0163) — the
        // same screen Settings ▸ Song player opens, so the two can't drift.
        .sheet(isPresented: $model.showingPlayerSettings) {
            SongPlayerSettingsSheet()
        }
        // Bulk practice categories across the selected loops (ADR 0125), from the selection
        // header's slider button — the chevron's old slot.
        // Holding the BPM callout carries that tempo out of the song (ADR 0170) — to the metronome
        // or into a new drill. Bound to the snapshot taken at the hold, not to a Bool, so what the
        // chooser offers can't be re-read from a moved slider.
        .carryTempoSheet(model)
        .sheet(isPresented: $model.showingLoopBulkEdit) {
            LoopBulkEditSheet(loops: model.selectedLoops, onApply: model.applyBulkEdit)
        }
        .bpmSheet(model)
        .task {
            await model.loadAudio()
            model.beginPlaybackSession()
            model.beginWalkthroughIfArmed()     // ADR 0149: only once there is audio to walk through
        }
        // Stop-on-exit (ADR 0025): halt playback and remove the lock-screen command
        // targets when leaving the screen, so audio stops and nothing keeps the
        // engine alive via the global command center.
        .onDisappear { model.endPlaybackSession() }
        // Page-mode + the lock-screen clock ride the playhead, which moves once per display
        // frame. Reading it *here* would make this body — and with it all **ten** presentations
        // declared above (two in `PanelRowSheets`; the snag line, ADR 0238, is the tenth) — re-evaluate at 120 Hz,
        // which is what made opening song or loop settings mid-playback feel heavy. `PlayheadWatcher` owns that dependency instead.
        .background { PlayheadWatcher(model: model) }
        // Crisp deep-zoom (ADR 0020): re-downsample the visible window when the
        // viewport changes. `viewport` is derived purely from these two, both Equatable.
        .onChange(of: model.zoomSpan) { _, _ in model.scheduleDetailRefresh() }
        .onChange(of: model.viewportStart) { _, _ in model.scheduleDetailRefresh() }
        .onChange(of: model.speed) { _, newValue in
            model.engine.setRate(newValue)
            model.refreshNowPlaying(force: true)   // rate change re-anchors the lock-screen clock
        }
        // Raised or lowered in Edit song over this screen (ADR 0305 D4): heard at once.
        .onChange(of: model.song.pitchShift) { _, _ in model.applySongShift() }
        // Per-loop automator: step the speed as the active loop wraps, and snap to the
        // ramp's current step when playback (re)starts (ADR 0013).
        .onChange(of: model.engine.loopIteration) { _, iteration in
            model.automatorAdvance(toLoopIteration: iteration)
        }
        .onChange(of: model.engine.isPlaying) { _, playing in
            if playing { model.automatorAdvance(toLoopIteration: model.engine.loopIteration) }
            model.refreshNowPlaying(force: true)   // play/pause flips the lock-screen control + clock
        }
    }

    // MARK: - Layouts (ADR 0042, ADR 0382 D4; the iPad's columns are `PracticeColumns`)

    /// Portrait, and an iPad too narrow for columns: the cockpit (headed by the song strip) stacked over the
    /// loops/markers reference list, split by a hairline. At `.stacked` the waveform keeps its proportions,
    /// and the cockpit is sized before the list, which takes what's left.
    private func portraitLayout(model: WaveformPracticeModel, layout: SongPlayerLayout) -> some View {
        VStack(spacing: 0) {
            PracticeCockpit(model: model, layout: layout, waveform: layout.waveform(playerSize: playerSize)) {
                SongPlayerHeader(model: model)
            }
            .padding(.horizontal, SongPlayerLayout.cockpitPadding)
            .padding(.top, 4)
            .padding(.bottom, 12)
            .layoutPriority(layout == .stacked ? 1 : 0)
            Rectangle()
                .fill(PocketColor.surfaceSubtle)
                .frame(height: 1)
            PracticeReference(model: model)
        }
    }

    /// Landscape: the waveform cockpit owns the full width (headed by a compact back · title ·
    /// menu bar); the loops/markers reference slides in as a right-edge drawer, toggled by the
    /// menu button and closed by default so the waveform keeps the width until you need it.
    private func landscapeLayout(model: WaveformPracticeModel) -> some View {
        ZStack(alignment: .topTrailing) {
            PracticeCockpit(model: model, layout: .rail, waveform: .fills) {
                landscapeTopBar(model: model)
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 8)

            if drawerOpen {
                // Scrim — tap outside the drawer to dismiss it.
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { drawerOpen = false }
                    .transition(.opacity)
                PracticeReference(model: model, compact: true)
                    .frame(width: 320)
                    .frame(maxHeight: .infinity)
                    .background(PocketColor.background)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(PocketColor.surfaceSubtle).frame(width: 1)
                    }
                    .transition(.move(edge: .trailing))
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: drawerOpen)
    }

    /// Landscape top bar: a compact back chevron, the song title/artist (hold for details,
    /// like the portrait strip), and the menu button that toggles the loops/markers drawer.
    private func landscapeTopBar(model: WaveformPracticeModel) -> some View {
        HStack(spacing: 14) {
            SongPlayerBackButton()
            SidebarRoomButton()

            VStack(alignment: .leading, spacing: 1) {
                Text(model.song.title)
                    .font(.futura(.headline))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(1)
                Text(model.song.artist)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.4) {
                haptic(.medium)
                model.holdTitle()
            }
            .gestureHintTarget(.songTitle)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Hold to view song details")
            .accessibilityAction(named: "Song details") { model.holdTitle() }

            Spacer(minLength: 8)

            if model.song.heardShift != 0 {
                SongShiftChip(shift: model.song.heardShift) { model.showingSongEdit = true }
            }

            Button { drawerOpen.toggle() } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.futura(size: 17, weight: .semibold))
                    .foregroundStyle(drawerOpen ? PocketColor.background : PocketColor.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(drawerOpen ? PocketColor.textPrimary : PocketColor.surfaceStandard))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Loops and markers")
            .accessibilityValue(drawerOpen ? "Open" : "Closed")
        }
        .clearOfWindowControls()
    }
}

#Preview {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    let song = Song.sample()
    container.mainContext.insert(song)
    return WaveformPracticeView(song: song, context: container.mainContext)
        .modelContainer(container)
}

// The loop editor's construction, in an extension rather than the struct body — see the comment
// on the method. Adding ADR 0201's `onWiden` inline broke the type-checker, and lifting it into a
// named method pushed the struct past SwiftLint's body-length cap, so it lives out here.
private extension WaveformPracticeView {
    /// The loop editor, extracted from the `.sheet` closure.
    ///
    /// **Not tidiness — a compile error.** Adding ADR 0201's `onWiden` to the inline construction
    /// tipped this body past the Swift type-checker's time limit ("unable to type-check this
    /// expression in reasonable time"), and explicitly typing the closure's parameters was not
    /// enough. A named function gives the checker a boundary, and the next callback added here
    /// will not re-cross it.
    @ViewBuilder
    private func loopEditSheet(_ loop: Loop) -> some View {
        LoopEditSheet(loop: loop,
                      autoColor: model.editingLoopAutoColor,
                      onDelete: { model.deleteLoop(loop) },
                      onAdjustRange: { model.startRangeEdit(loop) },
                      onWiden: { start, end in model.startWidenEdit(loop, toStart: start, end: end) },
                      onSaved: { restore in model.presentUndo("Saved changes", undo: restore) },
                      onPracticeNow: { model.pendingPracticeLoop = loop },
                      onOpenNestedAudio: model.pauseForNestedAudio,
                      pointsAtBackingTrack: loop.uid == model.walkthroughBackingTrackLoopID)
    }
}
