import SwiftUI

/// Starting and stopping a looping bed, the one way every play button does it (ADR 0069 slice 2): an armed
/// take begins **before** the audio does, while nothing is sounding, and a take is finished **before** the
/// audio stops, since the engine releases the shared session on stop. The big button in
/// `ContinuousLoopControls` and the one on Count the notes' sheet (ADR 0234 D2, 0374 D4) both call this, so
/// they can't come to behave differently.
@MainActor
enum LoopTransport {
    static func toggle(_ player: ContinuousLoopPlayer, recorder: RecordingController?, onStopped: () -> Void) {
        haptic(.light)
        if player.isPlaying {
            onStopped()
            player.toggle()
        } else {
            recorder?.beginArmedTake()
            player.setSongDuck(recorder?.backingGain ?? 1)      // before anything sounds (ADR 0414 D1)
            player.toggle()
        }
    }

    /// The loop trainer's Start: the same, for a run with a ramp to climb.
    static func start(_ run: LoopRunModel, ramp: CommandRamp, recorder: RecordingController) {
        recorder.beginArmedTake()
        run.setSongDuck(recorder.backingGain)
        run.start(ramp: ramp)
    }
}

/// The **small play button**: a 30-point circle in a 44-point target, ▶ or ■, and a spinner while the
/// audio loads. Name the notes' strip plays the loop with it (ADR 0227 D2). Count the notes' sheet draws it
/// larger beside the tempo (ADR 0234 D2, 0374 D4), so the loop starts from where the counting is, the big
/// button being behind the sheet. *Watch it on the neck* draws it larger too (ADR 0254), in a row of its own.
struct LoopPlayButton: View {
    /// Filled with ■ while something plays.
    let isOn: Bool
    let isLoading: Bool
    let isDisabled: Bool
    let label: String
    /// The circle's size. Never touched at less than 44 points, however small it's drawn.
    var diameter: CGFloat = 30
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isOn ? PocketColor.practice : PocketColor.practice.opacity(0.14))
                if isLoading {
                    ProgressView()
                        .controlSize(.mini)
                } else {
                    Image(systemName: isOn ? "stop.fill" : "play.fill")
                        .font(.system(size: diameter * 0.4, weight: .bold))
                        .foregroundStyle(isOn ? PocketColor.background : PocketColor.practice)
                        .offset(x: isOn ? 0 : 1)   // optical-centre the play triangle
                }
            }
            .frame(width: diameter, height: diameter)
            .frame(width: max(diameter, 44), height: max(diameter, 44))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .disabled(isDisabled)
        .accessibilityLabel(label)
    }
}
