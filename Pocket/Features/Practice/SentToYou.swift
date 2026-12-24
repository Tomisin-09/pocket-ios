import SwiftData
import SwiftUI

/// Practice's gate, with the routines you were sent above its wall (ADR 0393 D5). Practice is where they'll be once
/// the plan starts, and without this a routine kept without the plan would have no way back to it.
///
/// The push hangs on the `ZStack`, outside `PlanGated`, so it isn't the wall's: buying the plan from a routine's page
/// takes the wall away. (iOS 26.5 keeps the page wherever the push hangs, so no test turns red. Nothing promises it.)
struct PracticeGate<Hub: View>: View {
    let sent: [Routine]
    let hub: () -> Hub

    @Environment(\.modelContext) private var context
    @State private var opening: Routine?

    /// `opening` is there for the hosted test, which can't tap a row.
    init(sent: [Routine], opening: Routine? = nil, @ViewBuilder hub: @escaping () -> Hub) {
        self.sent = sent
        self.hub = hub
        _opening = State(initialValue: opening)
    }

    var body: some View {
        ZStack { PlanGated(.practice, kept: list) { hub() } }
            .navigationDestination(opening: $opening) {
                RoutineDetailView(container: context.container, existing: $0)
            }
    }

    /// `nil` when nothing was sent, so everyone else's wall is as it was.
    private var list: AnyView? {
        sent.isEmpty ? nil : AnyView(SentToYouList(routines: sent) { opening = $0 })
    }
}

/// **Sent to you**: each routine's name, and who it's from.
struct SentToYouList: View {
    let routines: [Routine]
    let open: (Routine) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sent to you")
                .font(.futura(.headline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(routines, id: \.uid) { routine in row(routine) }
        }
    }

    /// A button, not a link that carries its screen: a link would build every routine's page on every redraw.
    private func row(_ routine: Routine) -> some View {
        Button { open(routine) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(routine.name.isEmpty ? "Practice routine" : routine.name)
                        .font(.futura(.body, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(SentRoutineLine.row(from: routine.receivedFrom, added: routine.dateAdded))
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
