import SwiftData
import SwiftUI

/// **A routine you were sent opens without the plan, to read** (ADR 0393). Any other meets its wall, as `PlanGated` has
/// always had it, and with the plan on this is the routine screen and nothing else.
///
/// **A `ZStack`, with the sheet and both pushes on it,** never on one side of the `if`. The plan can start while the
/// wall is up over this page. The page then turns into the full screen underneath, and anything hung on the page
/// itself would go with it.
struct SentRoutineGate<Full: View>: View {
    /// The app's own copy, or `nil` for a routine that isn't in the store yet, which nobody sent.
    let routine: Routine?
    let full: () -> Full

    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.modelContext) private var context
    @State private var meetingWall: Bool
    @State private var openingSong: Song?
    @State private var openingExercise: Exercise?

    /// `meetingWall` is there for the hosted test, which can't tap Start.
    init(routine: Routine?, meetingWall: Bool = false, @ViewBuilder full: @escaping () -> Full) {
        self.routine = routine
        self.full = full
        _meetingWall = State(initialValue: meetingWall)
    }

    var body: some View {
        ZStack {
            if let routine, routine.opensToRead(planIsOff: plan.showsPlanLocks) {
                SentRoutineView(routine: routine, onStart: { meetingWall = true },
                                onSong: { openingSong = $0 }, onExercise: { openingExercise = $0 })
            } else {
                PlanGated(.routine) { full() }
            }
        }
        .sheet(isPresented: $meetingWall) {
            PlanGated(.routine, presentation: .modal) { ThemeArrives {} }
        }
        .navigationDestination(opening: $openingSong) { WaveformPracticeView(song: $0, context: context) }
        .navigationDestination(opening: $openingExercise) { SentExerciseView(exercise: $0) }
    }
}
