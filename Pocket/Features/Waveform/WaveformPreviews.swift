import SwiftData
import SwiftUI

// Component-level previews for the waveform practice screen. Each one isolates a
// single section so it can be iterated on its own (brief §5 wants each section's
// states designed, not just the happy-path screen). The phone's full-screen preview
// lives next to the screen in `WaveformPracticeView.swift`; the iPad's are at the end.
//
// Tip: in Xcode, "pin" any of these (the pin icon in the canvas) so it stays
// live while files are edited elsewhere.

#Preview("Song strip") {
    ZStack {
        PocketColor.background.ignoresSafeArea()
        SongStrip(song: Song.sample()).padding()
    }
}

#Preview("Speed bar") {
    @Previewable @State var speed = 0.90
    @Previewable @State var repeats = false
    ZStack {
        PocketColor.background.ignoresSafeArea()
        SpeedBar(speed: $speed, displayedBPM: Int((76 * speed).rounded()),
                 onSetBPM: {}, metronomeOn: true,
                 canUseMetronome: true, onToggleMetronome: {},
                 repeatsSong: repeats, onToggleRepeat: { repeats.toggle() }).padding()
    }
}

/// The fresh-import state (ADR 0124): no tempo, so no BPM readout, no click and no grid — the
/// metronome badges itself and takes a plain tap into the tempo editor.
#Preview("Speed bar — no BPM") {
    @Previewable @State var speed = 0.90
    ZStack {
        PocketColor.background.ignoresSafeArea()
        SpeedBar(speed: $speed, displayedBPM: nil, onSetBPM: {}).padding()
    }
}

/// Repeat is disabled while a loop is armed — that loop is already repeating its own region.
#Preview("Speed bar — loop armed") {
    @Previewable @State var speed = 1.0
    ZStack {
        PocketColor.background.ignoresSafeArea()
        SpeedBar(speed: $speed, displayedBPM: 76, onSetBPM: {},
                 canUseMetronome: true, canRepeat: false).padding()
    }
}

/// The row above the waveform: ⓘ Loop controls · **Follow** (what pinch-zoom anchors to, ADR 0098) ·
/// Grid. Tapping Follow writes the shared Settings key, so the canvas shows both states.
#Preview("Mode line — Follow + Grid") {
    @Previewable @State var gridOn = true
    ZStack {
        PocketColor.background.ignoresSafeArea()
        VStack(spacing: 24) {
            ModeDescriptionLine(gridAvailable: true, gridOn: gridOn,
                                onToggleGrid: { gridOn.toggle() })
            // Tempo set, the 1 not placed: the Grid slot offers the missing step.
            ModeDescriptionLine(needsDownbeat: true)
            ModeDescriptionLine()   // no tempo at all — neither control
        }
        .padding()
    }
}

private extension TempoEstimator.Reading {
    /// A 124 BPM estimate with the 1 at half a second, and no envelope behind it.
    static let preview = TempoEstimator.Reading(estimate: .init(bpm: 124, downbeatSeconds: 0.5),
                                                onsets: [], framesPerSecond: 100)
}

#Preview("Tempo sheet — no tempo yet (ADR 0284)") {
    BPMSheet(engine: PracticeAudioEngine(), currentBPM: nil, currentDownbeat: nil,
             onCommit: { _, _, _, _ in }, onSetOnWaveform: { _ in }, onEstimate: { .preview })
        .preferredColorScheme(.dark)
}

#Preview("Tempo sheet — a song with a tempo") {
    BPMSheet(engine: PracticeAudioEngine(), currentBPM: 128, currentDownbeat: 1.5,
             onCommit: { _, _, _, _ in }, onSetOnWaveform: { _ in }, onEstimate: { .preview })
        .preferredColorScheme(.dark)
}

#Preview("Waveform — Navigate") {
    // Overlapping + nested loops to show lane-stacking (ADR 0018): a wide loop
    // with a tight one nested inside, plus an overlapping third, and two markers.
    let loops = [
        Loop(name: "Whole solo", start: 0.18, end: 0.78, speed: 1.0, repeats: 2),
        Loop(name: "Hard lick", start: 0.40, end: 0.50, speed: 0.6, repeats: 6),
        Loop(name: "Outro", start: 0.70, end: 0.92, speed: 0.9, repeats: 2)
    ]
    return ZStack {
        PocketColor.background.ignoresSafeArea()
        WaveformView(amplitudes: Song.sample().amplitudes,
                     detailBars: nil,
                     playheadFraction: 0.35,
                     loop: loops.first,
                     loops: loops,
                     markers: [WaveformMarker(fraction: 0.27, label: "Intro"),
                               WaveformMarker(fraction: 0.6, label: "Chorus")],
                     beats: BeatGrid.beats(bpm: 76, duration: Song.sample().duration, downbeat: 0.3),
                     formingStart: nil,
                     tapSelection: nil,
                     playheadLabel: "0:10",
                     onSeek: { _, _ in },
                     onScrub: { _ in },
                     onSelectBegan: { _ in }, onSelectChanged: { _ in },
                     onSelectEnded: {}, onSelectCancelled: {},
                     viewport: (0, 1), onSetZoom: { _, _ in }).padding()
    }
}

#Preview("Waveform — beat grid (zoomed)") {
    // Beat grid (ADR 0022): faint per-beat lines with brighter bar-start downbeats,
    // zoomed in so individual beats and bars are clearly spaced. 96 BPM, downbeat at
    // 0.5 s; viewport on the first few bars.
    ZStack {
        PocketColor.background.ignoresSafeArea()
        WaveformView(amplitudes: Song.sample().amplitudes,
                     detailBars: nil,
                     playheadFraction: 0.12,
                     loop: nil,
                     loops: [],
                     markers: [],
                     beats: BeatGrid.beats(bpm: 96, duration: Song.sample().duration, downbeat: 0.5),
                     formingStart: nil,
                     tapSelection: nil,
                     playheadLabel: "0:04",
                     onSeek: { _, _ in },
                     onScrub: { _ in },
                     onSelectBegan: { _ in }, onSelectChanged: { _ in },
                     onSelectEnded: {}, onSelectCancelled: {},
                     viewport: (0.0, 0.25), onSetZoom: { _, _ in }).padding()
    }
}

#Preview("Waveform — A/B handles") {
    ZStack {
        PocketColor.background.ignoresSafeArea()
        WaveformView(amplitudes: Song.sample().amplitudes,
                     detailBars: nil,
                     playheadFraction: 0.35,
                     loop: nil,
                     loops: Song.sample().loops,
                     markers: [],
                     formingStart: nil,
                     tapSelection: (0.30, 0.62), abSelection: (0.30, 0.62),
                     playheadLabel: "0:10",
                     onSeek: { _, _ in },
                     onScrub: { _ in },
                     onSelectBegan: { _ in }, onSelectChanged: { _ in },
                     onSelectEnded: {}, onSelectCancelled: {},
                     viewport: (0.25, 0.65), onSetZoom: { _, _ in }).padding()
    }
}

#Preview("Waveform — zoomed + Fit reset") {
    // Page-mode (ADR 0010): a zoomed window with the playhead mid-sweep and the
    // Fit / 1× reset pill in the top-trailing corner.
    ZStack {
        PocketColor.background.ignoresSafeArea()
        WaveformView(amplitudes: Song.sample().amplitudes,
                     // Crisp re-downsample covering just the zoomed window (ADR 0020):
                     // the full envelope mapped into [0.30, 0.50] reads at full density.
                     detailBars: WaveformDetailBars(bars: Song.sample().amplitudes, start: 0.30, end: 0.50),
                     playheadFraction: 0.40,
                     loop: Song.sample().loops.first,
                     loops: Song.sample().loops,
                     markers: [WaveformMarker(fraction: 0.42, label: "Solo")],
                     formingStart: nil,
                     tapSelection: nil,
                     playheadLabel: "0:24",
                     onSeek: { _, _ in },
                     onScrub: { _ in },
                     onSelectBegan: { _ in }, onSelectChanged: { _ in },
                     onSelectEnded: {}, onSelectCancelled: {},
                     viewport: (0.30, 0.50), onSetZoom: { _, _ in })
            .overlay(alignment: .bottomTrailing) { ZoomResetButton(action: {}).padding(8) }
            .padding()
    }
}

#Preview("Minimap") {
    ZStack {
        PocketColor.background.ignoresSafeArea()
        Minimap(song: Song.sample(),
                activeLoop: Song.sample().loops.first,
                samples: (0..<160).map { abs(sin(Double($0) * 0.18)) * 0.55 + 0.15 },
                markers: Song.sample().markers,
                fineSelection: nil,
                playheadFraction: 0.35,
                viewport: (0.25, 0.65),
                onSeek: { _ in },
                onScrub: { _ in },
                onSeekEnded: { _ in }).padding()
    }
}

#Preview("Transport bar — loop active") {
    let song = Song.sample()
    ZStack {
        PocketColor.background.ignoresSafeArea()
        TransportBar(isPlaying: false, onPlayPause: {},
                     onSkip: { _ in },
                     loop: song.loops.first,
                     loopColor: song.loops.first.map { LoopColor.color(for: $0, among: song.loopsByStart) },
                     onClearLoop: {}, onDropMarker: {}, onPunch: {}, isPunchActive: false).padding()
    }
}

/// Idle: the centre glyphs are the timed skips (ADR 0124) — and so are the active preview's above,
/// which is the whole of ADR 0192. Holding either changes the increment.
#Preview("Transport bar — no loop") {
    ZStack {
        PocketColor.background.ignoresSafeArea()
        TransportBar(isPlaying: true, onPlayPause: {},
                     onSkip: { _ in },
                     loop: nil, loopColor: nil,
                     onClearLoop: {}, onDropMarker: {}, onPunch: {}, isPunchActive: false).padding()
    }
}

#Preview("Undo toast") {
    ZStack {
        PocketColor.background.ignoresSafeArea()
        UndoToastView(message: "Deleted Chorus bend", hint: UndoToastView.deletedHint, clock: UndoMessageClock(),
                      onClose: {}, onUndo: {}).padding()
    }
}

#Preview("Loops + Markers") {
    @Previewable @State var loopsExpanded = true
    @Previewable @State var markersExpanded = true
    let song = Song.sample()
    ZStack {
        PocketColor.background.ignoresSafeArea()
        VStack(spacing: 16) {
            LoopsPanel(loops: song.loops, expanded: $loopsExpanded,
                       activeLoopID: song.loops.first?.uid, isPlaying: false,
                       onActivate: { _ in }, onEdit: { _ in }, onDelete: { _ in },
                       onAdjustRange: { _ in }, onAutomator: { _ in })
            MarkersPanel(markers: song.markers, expanded: $markersExpanded,
                         onSeek: { _ in }, onEdit: { _ in }, onDelete: { _ in })
        }
        .padding()
    }
}

#Preview("Loops — empty") {
    @Previewable @State var expanded = true
    ZStack {
        PocketColor.background.ignoresSafeArea()
        LoopsPanel(loops: [], expanded: $expanded, activeLoopID: nil, isPlaying: false,
                   onActivate: { _ in }, onEdit: { _ in }, onDelete: { _ in },
                   onAdjustRange: { _ in }, onAutomator: { _ in }).padding()
    }
}

#Preview("Markers — empty") {
    @Previewable @State var expanded = true
    ZStack {
        PocketColor.background.ignoresSafeArea()
        MarkersPanel(markers: [], expanded: $expanded, onSeek: { _ in }, onEdit: { _ in }, onDelete: { _ in }).padding()
    }
}

#Preview("Edit loop sheet") {
    let song = Song.sample()
    LoopEditSheet(loop: song.loops[0],
                  autoColor: LoopColor.derivedColor(for: song.loops[0], among: song.loopsByStart),
                  onDelete: {}, onAdjustRange: {}, onSaved: { _ in })
}

// Idle only: the running states need an engine that is actually playing, which a preview has no file
// for. See them on the simulator (ADR 0260 D3).
#Preview("Automator sheet") {
    let song = Song.sample()
    return AutomatorSheet(loop: song.loops[0], song: song, engine: PracticeAudioEngine(),
                          onSet: {}, onStop: {}, onResume: {})
}

#Preview("Loading overlay") {
    let song = Song.sample()
    ZStack {
        PocketColor.background.ignoresSafeArea()
        // Faux practice surface underneath, so the dim + card read realistically.
        VStack(spacing: 16) {
            SongStrip(song: song)
            WaveformView(amplitudes: song.amplitudes,
                         detailBars: nil,
                         playheadFraction: 0.35,
                         loop: song.loops.first,
                         loops: song.loops,
                         markers: song.markers.map {
                            WaveformMarker(fraction: $0.seconds / song.duration, label: $0.label) },
                         formingStart: nil,
                         tapSelection: nil,
                         playheadLabel: "0:10",
                         onSeek: { _, _ in },
                         onScrub: { _ in },
                         onSelectBegan: { _ in }, onSelectChanged: { _ in },
                         onSelectEnded: {}, onSelectCancelled: {},
                         viewport: (0, 1), onSetZoom: { _, _ in })
            Spacer()
        }
        .padding()
        AudioLoadingOverlay()
    }
    .preferredColorScheme(.dark)
}

// An 11-inch iPad both ways up (ADR 0382 D4): two columns on its side, the phone's stack upright with the
// waveform in proportion. The player reads the size it's given, so a frame is enough.
#Preview("Song player — iPad on its side") {
    songPlayerPreview(width: 1194, height: 834)
}

#Preview("Song player — iPad upright") {
    songPlayerPreview(width: 834, height: 1194)
}

@MainActor private func songPlayerPreview(width: CGFloat, height: CGFloat) -> some View {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self, configurations: .init(isStoredInMemoryOnly: true))
    let song = Song.sample()
    container.mainContext.insert(song)
    return WaveformPracticeView(song: song, context: container.mainContext)
        .modelContainer(container)
        .frame(width: width, height: height)
}
