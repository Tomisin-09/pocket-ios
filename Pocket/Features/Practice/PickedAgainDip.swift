import SwiftUI

/// **A note picked again** (ADR 0427 D4): the lit dot nearly fades out on the pick and comes back, so it lights as any
/// other note's does when its turn comes. Over the lit dot only, so a board of forty dots runs one of these.
///
/// A change of brightness, not of size, so it's as good on a board that walks with Reduce Motion on (Watch, and Hear). It's
/// over in the time a sixteenth lasts at 160 BPM.
struct PickedAgainDip: View {
    let drill: FretboardDrill
    /// The slot the dot is lit for now.
    let slot: Int?
    /// How many times its note has been picked again since it lit. Each one sets the dip off.
    @State private var timesAgain = 0

    /// How far it fades: to about as faint as a dot that isn't lit.
    private static let depth: Double = 0.8
    private static let seconds: Double = 0.09

    var body: some View {
        Circle()
            .fill(PocketColor.background)
            .keyframeAnimator(initialValue: 0.0, trigger: timesAgain) { veil, depth in
                veil.opacity(depth)
            } keyframes: { _ in
                MoveKeyframe(Self.depth)
                LinearKeyframe(0, duration: Self.seconds)
            }
            .allowsHitTesting(false)
            .onChange(of: slot) { lit, now in
                if drill.picksAgain(at: now, after: lit) { timesAgain += 1 }
            }
    }
}
