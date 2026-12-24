import SwiftData
import SwiftUI

/// The routine's **Start** bar (ADR 0066/0071), split out of `RoutineDetailView` to keep that file
/// under the 400-line cap. The run entry point, as distinct from everything else on that screen,
/// which is about authoring.
extension RoutineDetailView {

    /// The bottom **Start** button that launches the player — the primary action once a routine is
    /// built. Shown only in read-only mode (editing has Save/Cancel instead) and only when there's
    /// something runnable. Pinned to the bottom via `safeAreaInset` so it floats over the block
    /// list; every routine detail screen carries it.
    @ViewBuilder
    var startBar: some View {
        if !isEditing && hasPlayableBlock {
            Button(action: startPlaying) { RoutineStartLabel(systemImage: "play.fill") }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .readableWidth()
            .accessibilityLabel("Start routine")
        }
    }

    /// Start the session in the player. A **provisional** generated session is written first, then
    /// resolved into the main context so its run screens write to the real store — not this view's
    /// editing sandbox.
    ///
    /// *Written* is not *kept* (ADR 0243 D1). A planner session goes in as a temporary one and
    /// reaches Routines only if it is saved; a session built from songs is kept, as Save keeps it.
    /// What a run leaves behind (its practice log rows, its note, its takes) names the routine by a
    /// loose `uid` and outlives it either way (ADR 0117, 0143), so being in Routines was never what
    /// made a run count.
    ///
    /// The player opens on the routine as the store has it, so a session that couldn't be written doesn't
    /// open: the screen says *Couldn’t save*, and *Try again* opens it once the save works (ADR 0318).
    private func startPlaying() {
        if !existsInStore {
            let saved = switch startsAs {
            case .temporary: commitTemporary(then: .start)
            case .saved: commitProvisional(named: routine.name, then: .start)
            }
            guard saved else { return }
        }
        openPlayer()
    }

    func openPlayer() {
        playingRoutine = appContext.model(for: routine.persistentModelID) as? Routine
        haptic(.medium)
    }
}

/// **Start**, as the routine's screen and the page a sent one is read on both draw it. There it wears a lock.
struct RoutineStartLabel: View {
    let systemImage: String

    var body: some View {
        Label("Start", systemImage: systemImage)
            .font(.futura(.body, weight: .bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(PocketColor.practice, in: Capsule())
            .foregroundStyle(PocketColor.background)
    }
}
