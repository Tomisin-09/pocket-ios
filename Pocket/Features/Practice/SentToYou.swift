import SwiftData
import SwiftUI

/// One thing somebody sent you: a routine (ADR 0393), or an exercise on its own (ADR 0399).
enum SentToYou: Identifiable {
    case routine(Routine)
    case exercise(Exercise)

    var id: UUID {
        switch self {
        case .routine(let routine): routine.uid
        case .exercise(let exercise): exercise.uid
        }
    }

    var added: Date {
        switch self {
        case .routine(let routine): routine.dateAdded
        case .exercise(let exercise): exercise.dateAdded
        }
    }

    var name: String {
        switch self {
        case .routine(let routine): routine.name.isEmpty ? "Practice routine" : routine.name
        case .exercise(let exercise): exercise.name.isEmpty ? "Untitled exercise" : exercise.name
        }
    }

    /// Under its name. An exercise says that it's one, and never who from: it's sent without a name (ADR 0236 D7).
    func line(now: Date = .now) -> String {
        switch self {
        case .routine(let routine): SentLine.row(from: routine.receivedFrom, added: routine.dateAdded, now: now)
        case .exercise(let exercise): "Exercise · added \(SentLine.day(exercise.dateAdded, now: now))"
        }
    }

    /// What Practice lists above its wall, newest first. A session you haven't kept isn't one.
    static func all(routines: [Routine], exercises: [Exercise]) -> [SentToYou] {
        let sent = Routine.saved(routines).filter(\.wasReceived).map(SentToYou.routine)
            + exercises.filter(\.wasReceived).map(SentToYou.exercise)
        return sent.sorted { $0.added > $1.added }
    }
}

/// Practice's gate, with what you were sent above its wall (ADR 0393 D5, 0399 D4). Practice is where it'll be once the
/// plan starts, and without this something kept without the plan would have no way back to it.
///
/// The push hangs on the `ZStack`, outside `PlanGated`, so it isn't the wall's: buying the plan from a routine's page
/// takes the wall away. (iOS 26.5 keeps the page wherever the push hangs, so no test turns red. Nothing promises it.)
struct PracticeGate<Hub: View>: View {
    /// Asked for only while the wall is up.
    let sent: () -> [SentToYou]
    let hub: () -> Hub

    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.modelContext) private var context
    @State private var openingRoutine: Routine?
    @State private var openingExercise: Exercise?

    /// `opening` is there for the hosted test, which can't tap a row.
    init(sent: @escaping @autoclosure () -> [SentToYou], opening: SentToYou? = nil,
         @ViewBuilder hub: @escaping () -> Hub) {
        self.sent = sent
        self.hub = hub
        if case .routine(let routine)? = opening { _openingRoutine = State(initialValue: routine) }
        if case .exercise(let exercise)? = opening { _openingExercise = State(initialValue: exercise) }
    }

    var body: some View {
        ZStack { PlanGated(.practice, kept: list) { hub() } }
            .navigationDestination(opening: $openingRoutine) {
                RoutineDetailView(container: context.container, existing: $0)
            }
            .navigationDestination(opening: $openingExercise) { ExerciseRunScreen(exercise: $0) }
    }

    /// `nil` when nothing was sent, so everyone else's wall is as it was.
    private var list: AnyView? {
        guard plan.showsPlanLocks else { return nil }
        let sent = sent()
        return sent.isEmpty ? nil : AnyView(SentToYouList(sent: sent, open: open))
    }

    private func open(_ one: SentToYou) {
        switch one {
        case .routine(let routine): openingRoutine = routine
        case .exercise(let exercise): openingExercise = exercise
        }
    }
}

/// **Sent to you**: each one's name, and who it's from or what it is.
struct SentToYouList: View {
    let sent: [SentToYou]
    let open: (SentToYou) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sent to you")
                .font(.futura(.headline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(sent) { one in row(one) }
        }
    }

    /// A button, not a link that carries its screen: a link would build every page on every redraw.
    private func row(_ one: SentToYou) -> some View {
        Button { open(one) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(one.name)
                        .font(.futura(.body, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(one.line())
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.futura(.caption, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PocketColor.practiceCardWash, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
