import SwiftUI

/// **A drill you were sent on its own opens without the plan, to read** (ADR 0399). Any other meets its wall, and with
/// the plan on this is the run screen and nothing else. `SentRoutineGate` is the routine's, and says why the sheet hangs
/// on a `ZStack` and not on the page.
struct SentExerciseGate<Full: View>: View {
    let exercise: Exercise
    let full: () -> Full

    @Environment(PlanStore.self) private var plan: PlanStore?
    @State private var meetingWall: Bool

    /// `meetingWall` is there for the hosted test, which can't tap Start.
    init(exercise: Exercise, meetingWall: Bool = false, @ViewBuilder full: @escaping () -> Full) {
        self.exercise = exercise
        self.full = full
        _meetingWall = State(initialValue: meetingWall)
    }

    var body: some View {
        ZStack {
            if exercise.opensToRead(planIsOff: plan.showsPlanLocks) {
                SentExercisePage(exercise: exercise) { meetingWall = true }
            } else {
                PlanGated(.drill) { full() }
            }
        }
        .sheet(isPresented: $meetingWall) {
            PlanGated(.drill, presentation: .modal) { ThemeArrives {} }
        }
    }
}
