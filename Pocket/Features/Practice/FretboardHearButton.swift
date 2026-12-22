import SwiftUI

/// The exercise editors' **Hear** (ADR 0381): one pass of the drill on the recorded guitar, the board walking
/// with it. It sits beside Watch in the bar every fretboard editor carries (`FretboardDisplayOptionsBar`),
/// which owns the player, so the bar's two layouts share one. It came out once, while the app had only the
/// built-in tone (ADR 0253).
///
/// **Tap to play, tap to stop.** It reads Stop while the run plays and Hear again once the run ends. It plays
/// at the pace the board walks, the preview's, never the exercise's tempo. Left out on the bass neck, which
/// has no recordings yet, and dimmed while a drawn drill has no notes.
struct FretboardHearButton: View {
    let player: HearPlayer
    let drill: FretboardDrill
    var tint: Color = PocketColor.practice

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 4) {
                Image(systemName: player.isPlaying ? "stop.fill" : "speaker.wave.2.fill")
                Text(player.isPlaying ? "Stop" : "Hear")
            }
            .font(.futura(.caption, weight: .semibold))
            .foregroundStyle(tint)
        }
        .buttonStyle(.borderless)
        .disabled(!drill.notes.contains { $0 != nil })
        .accessibilityLabel(player.isPlaying ? "Stop" : "Hear the run")
        .accessibilityHint(player.isPlaying ? "Stops the run" : "Plays the notes on a guitar, with the board")
        .accessibilityIdentifier("fretboard.hear")
    }

    /// Whether Hear is offered for `drill`: on the guitar's neck only, as the recordings are a guitar's.
    nonisolated static func offers(_ drill: FretboardDrill) -> Bool {
        drill.editorOpenMidi == FretboardDrill.guitarOpenMidi
    }

    /// How long one pass of `drill` lasts at the pace its board walks (`FretboardDrillPreview.bpm(for:)`).
    nonisolated static func seconds(_ drill: FretboardDrill) -> Double {
        drill.lengthInBeats * 60 / Double(max(1, FretboardDrillPreview.bpm(for: drill)))
    }

    private func toggle() {
        haptic(.light)
        if player.isPlaying {
            player.stop()
        } else {
            player.play(.drill(drill, bpm: FretboardDrillPreview.bpm(for: drill)), lasting: Self.seconds(drill))
        }
    }
}

extension View {
    /// Keep Hear and the board's walk together (ADR 0381): the walk starts as the sound is heard, and stops
    /// when the sound is stopped before its end. Watch restarting the walk, or the drill changing under it,
    /// stops the sound, so the board never walks one thing while another plays.
    func hearsAlong(_ player: HearPlayer, drill: FretboardDrill?, playToken: Binding<Date?>) -> some View {
        modifier(HearsAlong(player: player, drill: drill, playToken: playToken))
    }

    /// Close `player` as this view goes, and as the app goes to the background (ADR 0381 D4): Hear never
    /// plays on unseen, and it gives the sound back to the rest of the phone.
    func closesWhenUnseen(_ player: HearPlayer) -> some View {
        modifier(ClosesWhenUnseen(player: player))
    }
}

private struct HearsAlong: ViewModifier {
    let player: HearPlayer
    let drill: FretboardDrill?
    @Binding var playToken: Date?

    func body(content: Content) -> some View {
        content
            .onChange(of: player.startedAt) { started, starts in
                if let starts {
                    playToken = starts
                } else if playToken == started {
                    playToken = nil
                }
            }
            .onChange(of: playToken) { _, token in
                if let started = player.startedAt, token != started { player.stop() }
            }
            .onChange(of: drill) {
                if player.isPlaying { player.stop() }
            }
            .closesWhenUnseen(player)
    }
}

private struct ClosesWhenUnseen: ViewModifier {
    let player: HearPlayer
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { player.close() }
            }
            .onDisappear { player.close() }
            .onMetronomeOver { player.close() }
    }
}
