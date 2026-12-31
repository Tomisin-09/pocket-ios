import SwiftUI

// **Repeat** (ADR 0373 D1–D4): the loop-arrow switch in the strip's top row, and the cycle it runs. The phrase
// a chip tap plays, then a gap as long as it took, at least 1.4 s, to play it back in, then again, following
// the note being named. Its rules are `NamingRepeat`'s; this runs them. Split out for file length.
extension NameTheNotesSheet {

    /// The switch, drawn as the play button beside it is: a 30-point circle in a 44-point target, filled
    /// while on. Off, nothing about the sheet changes (D3).
    var repeatButton: some View {
        Button(action: toggleRepeat) {
            Image(systemName: "repeat.1")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(repeats ? PocketColor.background : PocketColor.practice)
                .frame(width: 30, height: 30)
                .background(Circle().fill(repeats ? PocketColor.practice : PocketColor.practice.opacity(0.14)))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .padding(.vertical, -7)
        .accessibilityLabel("Repeat")
        .accessibilityValue(repeats ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint("Plays the \(noun) you're naming again and again, with a gap to play it back in.")
        .accessibilityIdentifier("naming.repeat")
    }

    /// On, it plays at once, as a chip tap does, the loop stopped first (D1). Off, it falls silent at once,
    /// unless *Missed a note?* is what's playing.
    func toggleRepeat() {
        repeats.toggle()
        if repeats {
            if player.isPlaying { player.stop() }
            repeatCue.play(active)
        } else if player.isSlicePlaying, !addingNote {
            player.stopSlice()
        }
    }

    // MARK: - The cycle

    /// What the cycle's task is keyed on: it starts over whenever any of it changes, and runs only while
    /// `plays`.
    struct RepeatRun: Equatable {
        let cue: NamingRepeat
        let isOn: Bool
        let isPaused: Bool

        var plays: Bool { isOn && cue.isRunning && !isPaused }
    }

    var repeatRun: RepeatRun { RepeatRun(cue: repeatCue, isOn: repeats, isPaused: repeatPaused) }

    /// **One sound at a time** (D4): while the loop plays from the strip's ▶, or *Missed a note?* listens,
    /// Repeat is silent, and picks up on the note being named when they stop. So too while the instrument
    /// sheet is up, and while the app isn't in front, where no lock screen could stop it.
    var repeatPaused: Bool {
        player.isPlaying || addingNote || showingInstrument || scenePhase != .active || player.isUnavailable
    }

    /// The phrase, the gap, again, until a change cancels the task: a chip, a move, the switch, a pause.
    func runRepeat(_ run: RepeatRun) async {
        guard run.plays else { return }
        if run.cue.start == .afterAPause {
            guard await wait(NamingRepeat.pause) else { return }
        }
        while !Task.isCancelled {
            // Cut whatever sounds first, so the slice waited on below is this one.
            if player.isSlicePlaying { player.stopSlice() }
            let gap = NamingRepeat.gap(afterPlaying: phrasePlayedLength())
            hearSlice()
            guard await untilTheSliceEnds(), await wait(gap) else { return }
        }
    }

    /// How long the phrase ending on the note being named lasts at the tempo now, for its gap (D2).
    private func phrasePlayedLength() -> TimeInterval {
        let phrase = NamingStrip.phrase(endingAt: active, notes: phraseNotes)
        let duration = loop.song?.duration ?? 0
        return NamingRepeat.playedLength(from: taps[phrase.lowerBound].seconds, to: taps[active].seconds,
                                         duration: duration > 0 ? duration : .greatestFiniteMagnitude,
                                         rate: LoopRunModel.rate(forPercent: player.percent))
    }

    /// Wait out the slice just asked for: for it to start, since this visit's audio may still be loading,
    /// then for it to end. Read off the player, which ends a slice cut short too, rather than its `then`,
    /// which fires only for a slice that plays to its end. False once the task is cancelled.
    private func untilTheSliceEnds() async -> Bool {
        let step = 0.05
        var waited = 0.0
        while !player.isSlicePlaying, waited < 5 {
            guard await wait(step) else { return false }
            waited += step
        }
        while player.isSlicePlaying {
            guard await wait(step) else { return false }
        }
        return !Task.isCancelled
    }

    /// Sleep `seconds`, false if the task is cancelled meanwhile.
    private func wait(_ seconds: TimeInterval) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(seconds))
            return true
        } catch {
            return false
        }
    }

    // MARK: - Watching

    /// A leaf with nothing to draw, which runs the cycle and watches what moves it, and the moment the last
    /// note is named (`+AllNamed`). On a leaf of its own so the body stays the sheet's layout.
    var namingWatchers: some View {
        Color.clear
            .task(id: repeatRun) { await runRepeat(repeatRun) }
            // A move that isn't a chip tap: Repeat follows it, or wakes for it while a note is unnamed (D3, D5).
            .onChange(of: active) { _, now in
                repeatCue.moved(to: now, unnamedLeft: labels.contains(nil))
            }
            // Whatever plays after the loop or *Missed a note?* is a pickup, after the pause (D4).
            .onChange(of: repeatPaused) { _, paused in
                if paused { repeatCue.giveWay() }
            }
            .onChange(of: labels) { before, after in
                namesChanged(from: before, to: after)
            }
            .accessibilityHidden(true)
    }
}
