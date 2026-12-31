import SwiftUI

/// The **"Hear" button for a chord voicing** — strums it down on the recorded guitar, as the *Which chord?*
/// puzzle plays the shape it shows (ADR 0381), and fires a light haptic. A bass shape still sounds as a
/// block chord through the shared `ToneEngine` (ADR 0097): the bass has no recordings yet. The call sites
/// (the saved-chord detail, the custom placer) once hand-rolled this button with subtly different action
/// code — one of them silently omitted the haptic. This is the one home for the action, so every Hear
/// affordance behaves the same; only the presentation varies by `style`.
struct ChordHearButton: View {
    /// The voicing to sound: its sounded strings, a muted one left out.
    let voicing: ChordVoicing
    var style: Style = .prominent
    var tint: Color = PocketColor.practice
    /// When true, the button is disabled (and dimmed, in `.compact`) unless the voicing sounds at least
    /// one string — the custom placer, where an empty grid is a valid in-progress state.
    var gatesOnValidity: Bool = false
    /// Runs before it sounds: where something else can be playing under this screen, to stop that.
    var onHear: @MainActor () -> Void = {}

    /// The three presentations in use: a full-width filled action (saved-chord detail), a full-width
    /// outlined action (movable sheet), and a compact inline caption button (custom placer, beside the
    /// Display menu).
    enum Style { case prominent, bordered, compact }

    /// The guitar this button strums on, opened on the first tap and closed as the button goes.
    @State private var player = HearPlayer()

    private var isEnabled: Bool { !gatesOnValidity || voicing.isValid }

    var body: some View {
        Group {
            switch style {
            case .prominent:
                fullWidthButton.buttonStyle(.borderedProminentInSheet).tint(tint)
            case .bordered:
                fullWidthButton.buttonStyle(.borderedInSheet).tint(tint)
            case .compact:
                compactButton
            }
        }
        .closesWhenUnseen(player)
    }

    private var fullWidthButton: some View {
        Button(action: play) {
            Label("Hear", systemImage: "speaker.wave.2.fill")
                .font(.futura(.subheadline, weight: .semibold))
                .frame(maxWidth: .infinity)
        }
        .disabled(!isEnabled)
    }

    private var compactButton: some View {
        Button(action: play) {
            HStack(spacing: 4) {
                Image(systemName: "speaker.wave.2.fill")
                Text("Hear")
            }
            .font(.futura(.caption, weight: .semibold))
            .foregroundStyle(tint)
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel("Hear this chord")
    }

    private func play() {
        onHear()
        if voicing.isBass {
            ToneEngine.shared.sound(voicing.midiNotes)
        } else {
            let strum = GuitarPhrase.shape(voicing.frets)
            player.play(strum, lasting: Self.rings(strum))
        }
        haptic(.light)
    }

    /// How long a strum sounds before its last string has died away: each rings for its pitch's time, the
    /// low E's longest, then is let go (`QuizGuitarScore`).
    nonisolated static func rings(_ strum: GuitarPhrase) -> Double {
        strum.lastPick + QuizGuitarScore.lowestRing + QuizGuitarScore.letGoSeconds
    }
}
