import SwiftUI

/// A **self-driving preview** of a drill (ADR 0065 build 2, generative authoring): walks the board on
/// its own internal clock at a fixed preview pace (`bpm(for:)`), with no metronome engine — so an
/// authoring editor can show "watch it before you save" the moment the shape changes. A thin skin over
/// `FretboardGrid`, reading a continuous beat position measured from **this view's own appearance**, not
/// raw wall-clock time — reading `Date.timeIntervalSinceReferenceDate` directly would enter the
/// free-running walk at whichever phase the absolute clock happened to be at, sometimes mid-shape on the
/// high e instead of note 0, the low E root. Anchoring to appearance guarantees the walk always visibly
/// starts there, the same guarantee the one-shot `playOnceOrigin` path already gave.
struct FretboardDrillPreview: View {
    let drill: FretboardDrill
    /// A gentle **preview tempo** — slower than any real practice pace so the shape is easy to follow
    /// at a glance. The live practice board is engine-driven and plays at the actual exercise tempo.
    nonisolated static let previewBPM = 60
    /// **A broken triad walks at half that** (ADR 0313, *The preview's pace*). Its notes come three to a
    /// beat by default, so at 60 the board lights three a second, too quick to follow one shape into the
    /// next. Together holds each shape still, so it keeps 60.
    nonisolated static let brokenTriadPreviewBPM = 30
    /// A pace to preview at instead of the drill's own (`bpm(for:)`); `nil` takes the drill's.
    var bpm: Int?

    /// The pace `drill` previews at: a broken triad's, or everything else's. Only a Triads run carries
    /// `chords`, and Together is the one that sounds companions. `nonisolated` so a unit test reaches it
    /// under CI's Swift 6, as `FretboardPlayOnceButton.shouldShow` does.
    nonisolated static func bpm(for drill: FretboardDrill) -> Int {
        drill.chords != nil && !drill.playsTogether ? brokenTriadPreviewBPM : previewBPM
    }

    private var pace: Double { Double(max(1, bpm ?? Self.bpm(for: drill))) }

    /// The line under the board saying how fast it walks (ADR 0313, *The preview's pace*), so its pace isn't
    /// taken for the exercise's. True whether or not the two happen to match.
    nonisolated static func paceNote(bpm: Int) -> String {
        "Preview at \(bpm) BPM, whatever the exercise's tempo."
    }
    var tint: Color = PocketColor.practice
    var labelMode: FretLabelMode = .none
    /// Set by a `FretboardPlayOnceButton` (to a fresh `Date()`) or by Hear (to when its sound is heard) to
    /// request a single walk-through from that moment, independent of the global animate preference — a
    /// deliberate, user-requested pass rather than sustained motion, so it plays even under Reduce Motion
    /// (ADR 0065). `nil` requests nothing.
    var playOnceToken: Date?
    /// On by default (ADR 0157) and forced off under Reduce Motion; off shows a static,
    /// fully-plotted board unless a one-shot play is in progress.
    @AppStorage(AppSettings.Key.exerciseAnimates) private var animates = AppSettings.exerciseAnimatesDefault
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPlayingOnce = false
    @State private var playOnceOrigin: Date?
    /// The moment this preview appeared, or its last pass ended: the origin the free-running walk measures from (below).
    @State private var appearedAt: Date?
    /// For a board that plays chords (ADR 0313): where the chord under the hand goes. `nil` puts
    /// `DrillChordLine` over the board; a binding reports the chord instead, for an editor that names it in
    /// a row of its own, beside Display.
    var playingChord: Binding<Int?>?

    private var isAnimating: Bool { (animates && !reduceMotion) || isPlayingOnce }
    @Environment(\.runShapeSize) private var size

    /// Between the board and the line under it.
    static let paceSpacing: CGFloat = 8

    /// The line itself, a step larger in an iPad's card (`RunShapeCardFrame`, which keeps its place while a run
    /// plays).
    static func paceLine(bpm: Int, isInPanes: Bool) -> some View {
        Text(paceNote(bpm: bpm))
            .font(.futura(isInPanes ? .footnote : .caption))
            .foregroundStyle(PocketColor.textSecondary)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.paceSpacing) {
            Group {
                if isAnimating {
                    TimelineView(.animation) { context in
                        board(activeIndex: activeIndex(at: context.date), comesHome: comesHome(at: context.date))
                    }
                } else {
                    board(activeIndex: nil)
                }
            }
            // Outside the timeline, so it isn't redrawn every frame. Hidden, not removed, while the board
            // stands still, so a Play once doesn't push the rows under it down and back.
            Self.paceLine(bpm: Int(pace), isInPanes: size.isInPanes)
                .opacity(isAnimating ? 1 : 0)
                .accessibilityHidden(!isAnimating)
                .accessibilityIdentifier("fretboard.previewPace")
        }
        .onAppear { if appearedAt == nil { appearedAt = .now } }
        .task(id: playOnceToken) {
            guard let playOnceToken else { return endPass() }
            playOnceOrigin = playOnceToken
            isPlayingOnce = true
            // One pass from the walk's own start, which Hear dates to when its sound is heard: a moment after
            // the tap, longer the first time, while the notes load (ADR 0381).
            let seconds = drill.onePassInBeats * 60.0 / pace + playOnceToken.timeIntervalSinceNow
            try? await Task.sleep(for: .seconds(max(0.1, seconds)))
            guard !Task.isCancelled else { return }     // a newer pass, or a stop, has a task of its own
            endPass()
        }
    }

    /// The pass is over: a board that walks by itself goes on from its first note, rather than from wherever its
    /// walk would have got to by now (ADR 0414 D2).
    private func endPass() {
        guard isPlayingOnce else { return }
        isPlayingOnce = false
        appearedAt = .now
    }

    /// The grid, with the chord under the hand named over it or reported, when the drill plays chords.
    @ViewBuilder private func board(activeIndex: Int?, comesHome: Bool = false) -> some View {
        let grid = FretboardGrid(drill: drill, activeIndex: activeIndex, comesHome: comesHome, tint: tint,
                                 labelMode: labelMode)
        if drill.chords == nil {
            grid
        } else if let playingChord {
            grid.onChange(of: drill.chordIndex(at: activeIndex), initial: true) { _, now in
                playingChord.wrappedValue = now
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                DrillChordLine(drill: drill, chord: drill.chordIndex(at: activeIndex))
                grid
            }
        }
    }

    /// The active note at `now`. During a one-shot play it's measured from the play's own origin;
    /// otherwise it free-runs from this view's own appearance — both guarantee note 0 (the lowest
    /// note) at the start rather than an arbitrary wall-clock phase. Empty drills return `nil`.
    private func activeIndex(at now: Date) -> Int? {
        guard drill.noteCount > 0 else { return nil }
        if let beats = beatsIntoPass(at: now) { return drill.onePassSlot(atBeat: beats) }
        let origin = appearedAt ?? now
        let beats = now.timeIntervalSince(origin) * pace / 60.0
        return drill.activeNoteIndex(atBeat: beats)
    }

    /// How far into a one-shot play `now` is. `nil` while the board walks by itself.
    private func beatsIntoPass(at now: Date) -> Double? {
        guard isPlayingOnce, let playOnceOrigin else { return nil }
        return now.timeIntervalSince(playOnceOrigin) * pace / 60.0
    }

    private func comesHome(at now: Date) -> Bool {
        beatsIntoPass(at: now).map(drill.onePassComesHome(atBeat:)) ?? false
    }
}

#Preview("Fretboard drill preview") {
    FretboardDrillPreview(drill: .spiderWalk)
        .padding()
        .background(PocketColor.background)
        .preferredColorScheme(.dark)
}
