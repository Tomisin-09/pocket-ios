import SwiftUI

// Every layout of the player — the phone upright and on its side (ADR 0042), and the iPad's stack and
// columns (ADR 0382 D4) — composes the same two pieces, the fixed practice cockpit and the loops/markers
// reference list, so they live here as shared views rather than duplicated inline in `WaveformPracticeView`.

/// The fixed practice cockpit (brief items 3–8): a header slot (the song strip in portrait,
/// a compact back/title/menu bar in landscape), speed bar, the mode/AB status line, the
/// waveform, ruler, minimap, and transport. The short window's `.rail` tightens the rhythm, slims the
/// speed + transport bars, and lets the waveform flex to fill the leftover height so the
/// transport always pins to the bottom (ADR 0042). At `.columns` the waveform keeps its proportions and
/// the spare height goes above the transport instead, which pins to the bottom too (ADR 0382 D4).
struct PracticeCockpit<Header: View>: View {
    @Bindable var model: WaveformPracticeModel
    var layout: SongPlayerLayout = .phone
    var waveform: WaveformHeight = .fixed(SongPlayerLayout.phoneWaveformHeight)
    @ViewBuilder var header: () -> Header
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// P1c — hide the full-song minimap strip when the user turns it off (default on).
    @AppStorage(AppSettings.Key.waveformMinimapVisible)
    private var minimapVisible = AppSettings.waveformMinimapVisibleDefault
    /// P2 — float a marker's label over the timeline as the playhead nears it (default on).
    @AppStorage(AppSettings.Key.waveformMarkerLabels)
    private var markerLabelsVisible = AppSettings.waveformMarkerLabelsDefault

    private var landscape: Bool { layout == .rail }

    var body: some View {
        // Derived once per *real* change, not once per display frame. `loops` and `markers`
        // each sort a SwiftData relationship (`Song.loopsByStart` / `markersByTime`); the
        // marker map allocates. None of that may sit on the playhead's path, so the playhead
        // is read only inside `PlayheadWaveform` / `PlayheadMinimap` and these are handed down.
        let loops = model.loops
        let activeLoop = model.activeLoop
        let markers = model.markers
        let waveformMarkers = markers.map {
            WaveformMarker(fraction: $0.seconds / model.duration, label: $0.label)
        }
        // Derived here with the markers, for the same reason (ADR 0200): reading `song.snags` walks
        // a SwiftData relationship, which must not sit on the playhead's 120 Hz path.
        let snagFractions = model.snagFractions

        return VStack(spacing: landscape ? 8 : 16) {
            header()                                                    // 1
            SpeedBar(speed: $model.speed, displayedBPM: model.displayedBPM, // 3
                     onSetBPM: model.setBPM, onCarryTempo: model.carryTempo,
                     onUserAdjust: model.userAdjustedSpeed,
                     metronomeOn: model.metronomeOn,
                     canUseMetronome: model.canUseMetronome,
                     onToggleMetronome: model.toggleMetronome,
                     hintsMetronome: model.walkthroughHintsMetronome,
                     repeatsSong: model.repeatsSong,
                     canRepeat: model.canRepeatSong,
                     onToggleRepeat: model.toggleRepeatsSong,
                     compact: landscape,
                     commandLine: model.commandLine,
                     onSetCommand: model.setCommandToPlayingSpeed)
            // 4. Mode instructions — replaced by the AB / downbeat bar while active.
            statusLine
            // The first-song walkthrough, landscape only (ADR 0149): portrait pins it above the
            // reference list, which landscape folds into a closed drawer.
            if landscape, model.walkthrough != nil {
                WalkthroughCard(model: model, compact: true)
            }
            PlayheadWaveform(model: model,                               // 5
                             loops: loops,
                             activeLoop: activeLoop,
                             markers: waveformMarkers,
                             snags: snagFractions,
                             beats: model.beatGrid,
                             height: waveform,
                             showsMarkerLabels: markerLabelsVisible)
                // Short of room, a proportional waveform gives up height before anything else is squeezed:
                // it is sized first, from 140 pt up to its proportion, and the rest share what's left.
                .layoutPriority(waveform.isProportional ? 1 : 0)
            TimeRuler(start: model.viewport.start * model.duration,      // 6
                      end: model.viewport.end * model.duration)
            if minimapVisible {
                PlayheadMinimap(model: model,                            // 7
                                activeLoop: activeLoop,
                                markers: markers)
            }
            if layout == .columns {
                Spacer(minLength: 0)    // the spare height, above the transport (ADR 0382 D4)
            }
            transport                                                   // 8
        }
    }

    private var statusLine: some View {
        ZStack {
            if model.isSettingDownbeat {
                DownbeatBar(isPlaying: model.engine.isPlaying,
                            onTogglePlay: model.engine.togglePlay,
                            onCapture: model.captureDownbeatAtPlayhead,
                            onConfirm: model.confirmDownbeat,
                            onCancel: model.cancelSetDownbeat,
                            hasAnchor: model.song.downbeatSeconds != nil,
                            correctionCount: model.song.extraDownbeatSeconds.count,
                            onMove: model.moveDownbeat,
                            onClearCorrections: model.clearDownbeatCorrections)
                    .transition(.opacity)
            } else if model.abActive && !model.isDragSelecting {
                ABSpanBar(isPlaying: model.engine.isPlaying,
                          isSet: model.abSpan.isSet,
                          isEditing: model.isEditingSpan,
                          label: model.abSpanLabel,
                          onAudition: model.auditionABSpan,
                          onSave: model.saveABSpan,
                          onClear: model.clearABSpan)
                    .transition(.opacity)
            } else {
                ModeDescriptionLine(gridAvailable: model.gridAvailable,
                                    gridOn: model.song.showsGridlines,
                                    onToggleGrid: model.toggleGridlines,
                                    needsDownbeat: model.needsDownbeat,
                                    onSetDownbeat: { model.beginSetDownbeat() },
                                    onOpenPlayerSettings: { model.showingPlayerSettings = true })
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.abActive)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.isSettingDownbeat)
    }

    private var transport: some View {
        // Greyed + locked only while placing the downbeat (ADR 0024); A/B creation keeps
        // the transport live (ADR 0041).
        TransportBar(isPlaying: model.engine.isPlaying,
                     onPlayPause: model.engine.togglePlay,
                     onSkip: model.transportSkip(bySeconds:),
                     loop: model.activeLoop,
                     loopColor: model.activeLoopColor,
                     onClearLoop: model.clearActiveLoop,
                     onDropMarker: model.dropMarkerAtPlayhead,
                     onDropSnag: model.dropSnag,
                     onPunch: model.tapAB,
                     isPunchActive: model.abActive,
                     hintsLoop: model.walkthroughHintsLoop,
                     compact: landscape)
            .opacity(model.isSettingDownbeat ? 0.35 : 1)
            .disabled(model.isSettingDownbeat)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.isSettingDownbeat)
    }
}

/// The scrollable reference list — loops then markers. Song info was removed here (it lives
/// in the song-details sheet, reached by holding the title) when landscape landed (ADR 0042).
/// Dimmed + disabled while adjusting a loop's range, to focus the waveform.
struct PracticeReference: View {
    @Bindable var model: WaveformPracticeModel
    /// Landscape drawer: render the loop rows in their tighter form (ADR 0042).
    var compact: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // The first-song walkthrough (ADR 0149), pinned outside the scroll view for the reason
            // the selection bar is: it is instructions for the controls just above, and must not
            // scroll away from them. Portrait only — `compact` is the landscape drawer.
            if !compact, model.walkthrough != nil {
                WalkthroughCard(model: model)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .transition(.opacity)
            }
            // The selection bar is pinned **outside** the scroll view (ADR 0125): select a
            // row near the bottom of a long list and Delete must still be where it was, not
            // a scroll away back at the top.
            if model.loopSelection.isActive {
                LoopSelectionBar(model: model)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if model.markerSelection.isActive {
                MarkerSelectionBar(model: model)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            ScrollView {
                VStack(spacing: 16) {
                    LoopsPanel(loops: model.loops, expanded: $model.loopsExpanded,     // 10
                               activeLoopID: model.activeLoopID, isPlaying: model.engine.isPlaying,
                               snagCounts: model.snagCountsByLoop,                 // ADR 0206 D1
                               onActivate: model.activate, onEdit: model.editLoop,
                               onDelete: model.deleteLoop,
                               onAdjustRange: { model.startRangeEdit($0) },
                               onAutomator: { model.editingAutomatorLoop = StableRef(value: $0) },
                               selection: model.loopSelectionSeam,               // ADR 0125
                               hintedLoopID: model.walkthroughHintedLoopID,      // ADR 0220 D4
                               compact: compact)
                    MarkersPanel(markers: model.markers, expanded: $model.markersExpanded, // 11
                                 onSeek: model.seekToMarker, onEdit: { model.editingMarker = StableRef(value: $0) },
                                 onDelete: model.deleteMarker,
                                 selection: model.markerSelectionSeam)
                    // 12. Snags (ADR 0202) — last, and folded by default: the marks are made and
                    // read on the waveform, and this is where you reach one to remove it, or hold it
                    // to leave a line on it (ADR 0238).
                    SnagsPanel(snags: model.snagsByTime, loopNames: model.loopNamesByUID,
                               lines: model.snagLinesByUID,
                               expanded: $model.snagsExpanded,
                               onSeek: model.seekToSnag, onEdit: model.editSnagLine, onDelete: model.deleteSnag)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            // A row's hold tip (ADR 0244) shows only while the row is inside what this shows.
            .gestureHintViewport()
        }
        .opacity(model.isRangeEditing ? 0.25 : 1)
        .disabled(model.isRangeEditing)
        .animation(.easeOut(duration: 0.2), value: model.isRangeEditing)
    }
}

/// The iPad's two columns (ADR 0382 D4), from `SongPlayerLayout.columnsFromWidth` of the player's own width:
/// the header across the top, the cockpit on the left, and the loops, markers and snags on the right at
/// `SongPlayerLayout.listWidth`. The waveform is what widens; the list stays about a phone's width.
struct PracticeColumns: View {
    @Bindable var model: WaveformPracticeModel
    let listWidth: CGFloat
    let waveform: WaveformHeight

    var body: some View {
        VStack(spacing: 0) {
            SongPlayerHeader(model: model)
                .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                .padding(.top, 4)
                .padding(.bottom, 12)
            HStack(spacing: 0) {
                PracticeCockpit(model: model, layout: .columns, waveform: waveform) { EmptyView() }
                    .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                    .padding(.bottom, 12)
                Rectangle()
                    .fill(PocketColor.surfaceSubtle)
                    .frame(width: 1)
                PracticeReference(model: model)
                    .frame(width: listWidth)
            }
        }
    }
}

/// The player's header everywhere but the short window's rail: Back, the sidebar's button where there is one,
/// and the song strip. The navigation bar is hidden, so Back is drawn here, inline, letting the title sit
/// just under the status bar.
struct SongPlayerHeader: View {
    let model: WaveformPracticeModel

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            SongPlayerBackButton()
            SidebarRoomButton()
            SongStrip(song: model.song, onHoldTitle: model.holdTitle,
                      onTapShift: { model.showingSongEdit = true })
        }
        .clearOfWindowControls()    // in an iPad's window, its buttons sit where Back is
    }
}

/// The compact circular back chevron every layout draws, now that the system nav bar is hidden.
struct SongPlayerBackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.futura(size: 16, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .frame(width: 32, height: 32)
                .background(Circle().fill(PocketColor.surfaceStandard))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to library")
    }
}
