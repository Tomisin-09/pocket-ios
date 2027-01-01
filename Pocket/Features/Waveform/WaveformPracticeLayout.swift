import SwiftUI

// Every layout of the player — the phone upright and on its side (ADR 0042), and the iPad's stack and
// columns (ADR 0382 D4) — composes the same two pieces, the fixed practice cockpit and the loops/markers
// reference list, so they live here as shared views rather than duplicated inline in `WaveformPracticeView`.

/// The fixed practice cockpit (brief items 3–8): a header slot (the song strip in portrait,
/// a compact back/title/menu bar in landscape), speed bar, the mode/AB status line, the
/// waveform, ruler, minimap, and transport. On a phone on its side those rows are arranged for
/// width instead (`onItsSide`). At `.columns` the waveform keeps its proportions and
/// the transport sits straight under the overview: the spare height is `PracticeColumns`' (ADR 0382 D4).
/// In every layout the rows' text stops growing where they'd no longer fit (ADR 0437 D4, ADR 0438).
struct PracticeCockpit<Header: View>: View {
    @Bindable var model: WaveformPracticeModel
    var waveform: WaveformHeight = .fixed(SongPlayerLayout.phoneWaveformHeight)
    /// What there's room for on a phone on its side (`SongPlayerRail`), and `nil` in every other layout.
    var room: RailRoom?
    /// What there's room for in every other layout (`SongPlayerStack`, `PracticeColumns`).
    var rows = CockpitRoom(width: .infinity, height: .infinity, text: .large)
    @ViewBuilder var header: () -> Header
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let room {
            onItsSide(room)
        } else {
            stacked
        }
    }

    /// The waveform is the one row that gives up height, where there's any to give (`WaveformHeight`).
    private var stacked: some View {
        VStack(spacing: rows.spacing) {
            header()                                                                            // 1
            speedBar                                                                            // 3
                .dynamicTypeSize(...rows.largestText)
                // Or *Set 85% as command* gives way first: every iPhone drew it at three quarters of its size.
                .fixedSize(horizontal: false, vertical: true)
            PracticeStatusLine(model: model, saysLoopControls: rows.hasRoomForWords,
                               largestText: rows.largestText)                                   // 4
                .fixedSize(horizontal: false, vertical: true)   // or its sentence loses a line before the waveform does
            timeline                                                                            // 5–7
                .dynamicTypeSize(...rows.largestText)
            transport                                                                           // 8
        }
    }

    /// On its side a phone is short and wide (ADR 0437). The status line is in the header, beside the title, and the
    /// first song's guide stands beside the waveform, which takes the height that's left.
    ///
    /// **The header and the transport are outside what can run short**, so Back and Play are on the screen whatever else
    /// is. These rows were once all in one stack. It outgrew the screen a row at a time, and being centred lost both ends.
    private func onItsSide(_ room: RailRoom) -> some View {
        VStack(spacing: 8) {
            header()
            VStack(spacing: 8) {
                speedBar
                    .dynamicTypeSize(...room.largestText)
                if !room.statusIsInHeader {
                    PracticeStatusLine(model: model)
                        .dynamicTypeSize(...room.largestText)
                }
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 8) { timeline }
                        .dynamicTypeSize(...room.largestText)
                    if model.walkthrough != nil {
                        WalkthroughCard(model: model, oneStep: true, scrolls: true, largestText: .xxxLarge)
                            .frame(width: room.guideWidth)
                    }
                }
            }
            .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
            .clipped()
            transport
        }
    }

    private var speedBar: some View {
        SpeedBar(speed: $model.speed, displayedBPM: model.displayedBPM,
                 onSetBPM: model.setBPM, onCarryTempo: model.carryTempo,
                 onUserAdjust: model.userAdjustedSpeed,
                 metronomeOn: model.metronomeOn,
                 canUseMetronome: model.canUseMetronome,
                 onToggleMetronome: model.toggleMetronome,
                 hintsMetronome: model.walkthroughHintsMetronome,
                 repeatsSong: model.repeatsSong,
                 canRepeat: model.canRepeatSong,
                 onToggleRepeat: model.toggleRepeatsSong,
                 compact: room != nil,
                 isNarrow: room == nil && rows.isNarrow,
                 commandLine: model.commandLine,
                 onSetCommand: model.setCommandToPlayingSpeed)
    }

    private var timeline: some View {
        PracticeTimeline(model: model, waveform: waveform, hasRoomForMinimap: room?.hasMinimap ?? rows.hasMinimap,
                         rulerSpaces: rulerSpaces)
    }

    private var rulerSpaces: Int {
        guard let room else { return rows.rulerSpaces }
        return room.hasSixTimesBesideTheGuide || model.walkthrough == nil ? 5 : 1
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
                     compact: room != nil)
            .opacity(model.isSettingDownbeat ? 0.35 : 1)
            .disabled(model.isSettingDownbeat)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.isSettingDownbeat)
    }
}

/// The waveform, its ruler and the minimap: three rows of whatever stack they're put in (brief items 5–7).
private struct PracticeTimeline: View {
    let model: WaveformPracticeModel
    let waveform: WaveformHeight
    let hasRoomForMinimap: Bool
    let rulerSpaces: Int
    /// P1c — hide the full-song minimap strip when the user turns it off (default on).
    @AppStorage(AppSettings.Key.waveformMinimapVisible)
    private var minimapVisible = AppSettings.waveformMinimapVisibleDefault
    /// P2 — float a marker's label over the timeline as the playhead nears it (default on).
    @AppStorage(AppSettings.Key.waveformMarkerLabels)
    private var markerLabelsVisible = AppSettings.waveformMarkerLabelsDefault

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

        PlayheadWaveform(model: model,
                         loops: loops,
                         activeLoop: activeLoop,
                         markers: waveformMarkers,
                         snags: snagFractions,
                         beats: model.beatGrid,
                         height: waveform,
                         showsMarkerLabels: markerLabelsVisible)
            // Short of room, a proportional waveform gives up height before anything else is squeezed:
            // it is sized first, from its minimum up to its proportion, and the rest share what's left.
            .layoutPriority(waveform.isProportional ? 1 : 0)
        TimeRuler(start: model.viewport.start * model.duration,
                  end: model.viewport.end * model.duration, ticks: rulerSpaces)
        if minimapVisible, hasRoomForMinimap {
            PlayheadMinimap(model: model, activeLoop: activeLoop, markers: markers)
        }
    }
}

/// How the gestures work, with Follow and Grid beside it; or, while a loop or the 1 is being placed, the bar that does it
/// (brief item 4). It has a row of its own everywhere but on a phone on its side, where it's beside the title.
struct PracticeStatusLine: View {
    let model: WaveformPracticeModel
    /// In the header of a phone on its side (ADR 0437), where it's on one row, and no wider than what's on it.
    var room: RailRoom?
    var saysLoopControls = true
    /// In every other layout, the largest text it has room for.
    var largestText = DynamicTypeSize.accessibility5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var limit: DynamicTypeSize { room?.largestText ?? largestText }

    var body: some View {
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
                            onClearCorrections: model.clearDownbeatCorrections,
                            onOneRow: room != nil)
                    .dynamicTypeSize(...(room?.largestTextForTheOne ?? largestText))
                    .transition(.opacity)
            } else if model.abActive && !model.isDragSelecting {
                ABSpanBar(isPlaying: model.engine.isPlaying,
                          isSet: model.abSpan.isSet,
                          isEditing: model.isEditingSpan,
                          name: model.abEditingLoop?.name,
                          label: model.abSpanLabel,
                          onAudition: model.auditionABSpan,
                          onSave: model.saveABSpan,
                          onClear: model.clearABSpan,
                          fillsTheRow: room == nil)
                    .dynamicTypeSize(...limit)
                    .transition(.opacity)
            } else {
                ModeDescriptionLine(gridAvailable: model.gridAvailable,
                                    gridOn: model.song.showsGridlines,
                                    onToggleGrid: model.toggleGridlines,
                                    needsDownbeat: model.needsDownbeat,
                                    onSetDownbeat: { model.beginSetDownbeat() },
                                    onOpenPlayerSettings: { model.showingPlayerSettings = true },
                                    fillsTheRow: room == nil, saysLoopControls: saysLoopControls,
                                    largestText: limit)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: model.abActive)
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
    /// The loops alone: on an iPad's columns, with room under the transport, markers and snags are there
    /// (`PracticeMarkersAndSnags`, ADR 0382 D4).
    var loopsOnly: Bool = false
    /// The first song's guide over them. Above a phone's loops it's the stack's own (`SongPlayerStack`, ADR 0438), and on
    /// its side it's beside the waveform.
    var hasGuide: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            // The first-song walkthrough (ADR 0149), pinned outside the scroll view for the reason
            // the selection bar is: it is instructions for the controls just above, and must not
            // scroll away from them. Not in `compact`, which is the landscape drawer.
            if hasGuide, !compact, model.walkthrough != nil {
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
            } else if model.markerSelection.isActive, !loopsOnly {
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
                    if !loopsOnly {
                        PracticeMarkersPanel(model: model, expanded: $model.markersExpanded) // 11
                        // 12. Snags (ADR 0202) — last, and folded by default: the marks are made and
                        // read on the waveform, and this is where you reach one to remove it, or hold it
                        // to leave a line on it (ADR 0238).
                        PracticeSnagsPanel(model: model, expanded: $model.snagsExpanded)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            // A row's hold tip (ADR 0244) shows only while the row is inside what this shows.
            .gestureHintViewport()
        }
        .dimsWhileEndsMove(model)
    }
}

/// The song's markers panel, wired to the player: in the list under the loops, or under an iPad's transport
/// (`PracticeMarkersAndSnags`). Each place keeps its own fold.
struct PracticeMarkersPanel: View {
    let model: WaveformPracticeModel
    @Binding var expanded: Bool

    var body: some View {
        MarkersPanel(markers: model.markers, expanded: $expanded,
                     onSeek: model.seekToMarker, onEdit: { model.editingMarker = StableRef(value: $0) },
                     onDelete: model.deleteMarker,
                     selection: model.markerSelectionSeam)
    }
}

/// The song's snags panel, wired to the player, wherever it sits (see `PracticeMarkersPanel`).
struct PracticeSnagsPanel: View {
    let model: WaveformPracticeModel
    @Binding var expanded: Bool

    var body: some View {
        SnagsPanel(snags: model.snagsByTime, loopNames: model.loopNamesByUID,
                   lines: model.snagLinesByUID,
                   expanded: $expanded,
                   onSeek: model.seekToSnag, onEdit: model.editSnagLine, onDelete: model.deleteSnag)
    }
}

/// The player's header everywhere but the short window's rail: Back, the sidebar's button where there is one,
/// and the song strip. The navigation bar is hidden, so Back is drawn here, inline, letting the title sit
/// just under the status bar.
struct SongPlayerHeader: View {
    let model: WaveformPracticeModel
    var saysSemitones = true

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            SongPlayerBackButton()
            SidebarRoomButton()
            SongStrip(song: model.song, saysSemitones: saysSemitones, onHoldTitle: model.holdTitle,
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
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                .frame(width: 32, height: 32)
                .background(Circle().fill(PocketColor.surfaceStandard))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to library")
    }
}
