import SwiftData
import SwiftUI

// The `Form` sections shared by the loop's two **ramp-less** modes — ear training (ADR 0104) and
// improvising over a backing track (ADR 0135). Both are the same shape: *this is your material*, a
// play control with one live tempo, and a note that lands in the loop's Journal. What differs is the
// copy and the `EntryKind` the note is tagged with, so those are parameters and nothing else is.
//
// Extracted when the second mode arrived rather than copied, because the alternative is two
// identity headers and two tempo adjusters that drift apart one small fix at a time — and the
// tempo adjuster in particular is the control whose bounds have to keep matching
// `ContinuousLoopPlayer`'s.

/// **This is your material** — the loop's name, the song it came from, and a quiet meta line. Always
/// shown: neither mode is an abstract exercise, and knowing which passage is sounding is the point.
struct LoopModeIdentityHeader: View {
    let loop: Loop

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(loop.name.isEmpty ? "Untitled loop" : loop.name)
                .font(.futura(.title2)).bold()
                .foregroundStyle(PocketColor.textPrimary)
            if let song = songLine {
                Text(song)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            if let meta = metaLine {
                Text(meta)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }

    /// "from {song} · {artist}" — the song this loop was captured from, shown prominently.
    private var songLine: String? {
        guard let song = loop.song else { return nil }
        let artist = song.artist.isEmpty ? "" : " · \(song.artist)"
        return "from \(song.title)\(artist)"
    }

    /// The secondary detail (type · command tempo · time range) as one caption — present but quiet.
    /// An unmeasured loop simply omits the tempo rather than rendering a zero, since neither mode
    /// requires one (ADR 0138 / 0135 B2).
    private var metaLine: String? {
        var parts: [String] = []
        if loop.loopType != .unset { parts.append(loop.loopType.label) }
        if let tempo = loop.commandTempo { parts.append(LoopProgressFormat.percentLabel(tempo)) }
        parts.append("\(timecode(loop.startSeconds))–\(timecode(loop.endSeconds))")
        return parts.isEmpty ? nil : parts.joined(separator: "  ·  ")
    }
}

/// The **play control** for a continuously-cycling loop: a big toggle, a state line that is never a
/// score, and the −/+ percent-of-original adjuster that takes effect live while sounding.
struct ContinuousLoopControls: View {
    let player: ContinuousLoopPlayer
    /// What the state line says while audio is cycling — the one line that differs between modes
    /// ("hum or sing along" vs "play over it"). Everything else is the same control.
    let playingStatus: String
    /// What it says before the first tap.
    var idleStatus = "Tap to loop the audio"
    /// Practice takes over this bed (ADR 0069), when the host supports them. Non-nil puts the **arm
    /// toggle** beside the play button and begins the take as playback starts, which is the ordinary
    /// arm-then-Start grammar: this button *is* a Start.
    ///
    /// **Both modes now pass one** (2026-08-06). Ear training was excluded on the reasoning that
    /// nothing is played over an ear block — you're hearing, not performing — which mistook *what is
    /// captured* for *whether capture is useful*. Humming a line back is exactly the thing you can't
    /// judge while doing it, and a take is the only way to hear it as the room heard it. The app still
    /// forms no opinion of it (ADR 0070): it records, the player listens.
    var recorder: RecordingController?
    /// Called after the transport stops, so the host can finalize a take against its own owner —
    /// keeping these controls owner-agnostic like `RecordControls`.
    var onStopped: () -> Void = {}
    /// How many takes the owner already holds, for the resting line. A count, not a model, so these
    /// controls still know nothing about who owns the take.
    var takeCount = 0
    /// What *this* mode calls the audio it cycles — "backing track" on improvise, plain "loop" on ear
    /// training, where nothing is being backed. One noun rather than two ready-made sentences: every
    /// line that names the bed builds from it, so they can't drift apart.
    var bedNoun = "backing track"
    /// Open the owner's takes. The host presents the sheet, since it knows the owner; these controls
    /// only offer the way in. `nil` leaves the count as plain text.
    var onOpenTakes: (() -> Void)?
    /// **Another key** (ADR 0305 D3): the recording's key, to offer the key stepper beside the tempo.
    /// Active listening passes one (`.unknown` for a song with no key); improvise passes nothing, since a
    /// key to practise a lick in is an Active listening setting.
    var recordingKey: MusicalKey?

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                playButton
                if let recorder {
                    // Disabled while the bed plays and nothing is recording: re-arming would need a
                    // Start, and the only Start here is already running — flipping the audio category
                    // mid-playback is the glitch the arm grammar exists to avoid. The caption below
                    // says so, which is the difference between disabled and broken.
                    RecordArmToggle(recorder: recorder,
                                    disabled: player.isUnavailable
                                              || (player.isPlaying && !recorder.isRecording),
                                    onStopTake: onStopped)
                }
            }
            Text(statusLine)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
            if let recorder {
                RecordSetupHint(recorder: recorder, startPhrase: "when the \(bedNoun) starts")
                RecordingStatusView(recorder: recorder)
                recordRestingLine(recorder)
            }
            Group {
                if let recordingKey {
                    LoopTempoAndKeyControls(player: player, recordingKey: recordingKey)
                } else {
                    LoopTempoControl(player: player)
                }
            }
            .padding(.top, 4)
        }
        .animation(.easeInOut(duration: 0.2), value: recorder?.state)
        // A take that ends while the loop plays on brings it back up (ADR 0414 D1). Starting one turns it down in
        // `LoopTransport`, before the loop sounds.
        .onChange(of: recorder?.backingGain ?? 1) { _, gain in player.setSongDuck(gain) }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .listRowBackground(Color.clear)
    }

    private var playButton: some View {
        Button {
            // A take finishes before the bed stops and begins before it starts (`LoopTransport`): a take
            // finalised after the stop reads a duration of zero and is discarded as an accidental tap, and
            // the `.playAndRecord` flip is inaudible only while nothing is sounding.
            LoopTransport.toggle(player, recorder: recorder, onStopped: onStopped)
        } label: {
            ZStack {
                Circle()
                    .fill(player.isPlaying ? PocketColor.practice : PocketColor.practiceCTA)
                    .frame(width: 108, height: 108)
                if player.isLoading {
                    ProgressView().tint(PocketColor.background)
                } else {
                    Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(PocketColor.background)
                        .offset(x: player.isPlaying ? 0 : 3)   // optical-centre the play triangle
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(player.isUnavailable)
        .accessibilityLabel(player.isPlaying ? "Stop the loop" : "Play the loop")
    }

    /// The line under the take controls. While the bed plays and nothing is recording, the arm ring is
    /// disabled — say **why** in the slot the hint already occupies, rather than leaving a dimmed
    /// control with no explanation. Otherwise it is the ordinary saved-confirmation-then-count.
    @ViewBuilder private func recordRestingLine(_ recorder: RecordingController) -> some View {
        if player.isPlaying, !recorder.isRecording, recorder.lastSaved == nil {
            Text("Stop the \(bedNoun) to record another take.")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .multilineTextAlignment(.center)
        } else {
            TakeSavedNote(recorder: recorder, takeCount: takeCount, place: "on this loop",
                          onOpenTakes: onOpenTakes)
        }
    }

    /// The state line under the button — never a score, just what the audio is doing.
    private var statusLine: String {
        if player.isUnavailable { return "Audio unavailable — the song file moved or was deleted." }
        if player.isLoading { return "Loading…" }
        return player.isPlaying ? playingStatus : idleStatus
    }
}

/// The **−/+ tempo adjuster** (ADR 0104 / 0135 B3): slow the audio down, or nudge it back up. Takes effect
/// live while sounding. Percent-of-original, matching the loop's tempo vocabulary. Its bounds are
/// `ContinuousLoopPlayer`'s, which is why there is one of these: the big loop controls draw it under their
/// button, and *Watch it on the neck* draws it smaller, in a row beside its play button (ADR 0254).
struct LoopTempoControl: View {
    let player: ContinuousLoopPlayer
    /// The − and + glyphs' size.
    var buttonSize: CGFloat = 32
    var spacing: CGFloat = 20
    /// The room the percentage keeps, so the buttons don't move as it changes.
    var valueWidth: CGFloat = 72

    var body: some View {
        HStack(spacing: spacing) {
            tempoButton(symbol: "minus.circle.fill", delta: -ContinuousLoopPlayer.step,
                        enabled: player.canSlowDown, label: "Slow down")
            VStack(spacing: 0) {
                Text("\(player.percent)%")
                    .font(.pocketMono(.title3))
                    .foregroundStyle(PocketColor.textPrimary)
                    .monospacedDigit()
                Text("tempo")
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .frame(minWidth: valueWidth)
            tempoButton(symbol: "plus.circle.fill", delta: ContinuousLoopPlayer.step,
                        enabled: player.canSpeedUp, label: "Speed up")
        }
        .disabled(player.isUnavailable)
    }

    private func tempoButton(symbol: String, delta: Int, enabled: Bool, label: String) -> some View {
        Button {
            haptic(.light)
            player.adjustTempo(by: delta)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: buttonSize))
                .foregroundStyle(enabled ? PocketColor.practice : PocketColor.surfaceBorder)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

// Note capture used to live here as `LoopModeNoteSection`. It is `JournalNoteComposer` now
// (ADR 0142): the same field belongs on any surface with room for it, so it takes a `JournalOwner`
// rather than a `Loop` and renders as either a Form section or a standalone card.
