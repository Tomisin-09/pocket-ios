import SwiftUI

/// The hub's **Today's session** shelf (ADR 0257 D2, as amended by ADR 0354 D7): the same button Home
/// has, and under it, only when there is one, the session you started and didn't save.
///
/// The goal chips that used to sit here went with ADR 0354: the goals are edited from the question
/// screen's *Edit goals*, where the line under the lengths says which ones shape the session. A
/// smaller card is also what lets the Loops shelf show without a scroll.
extension PracticeView {

    /// The temporary session the shelf offers a way back to (ADR 0243), or `nil`.
    var unsavedSession: Routine? {
        PracticeHubShelves.unsavedSession(routines, isTemporary: \.isTemporary,
                                          startedAt: { $0.lastPracticed ?? $0.dateAdded })
    }

    var todayCard: some View {
        VStack(spacing: 10) {
            TodaySessionButton()
            if let session = unsavedSession { unsavedLine(session) }
        }
    }

    /// The way back to the session you started and didn't save (ADR 0243 D4, "any time later"): a slim
    /// row under the button. It opens the session's own screen, where **Save** already is.
    private func unsavedLine(_ session: Routine) -> some View {
        let caption = PracticeHubShelves.unsavedCaption(
            minutes: PracticePlanner.estimatedMinutes(forRoutine: session),
            when: session.lastPracticed ?? session.dateAdded)
        return NavigationLink {
            RoutineDetailView(container: context.container, existing: session)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.practice)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(PocketColor.practiceCircleWash))
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.name.isEmpty ? "Unsaved session" : session.name)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textPrimary)
                        .lineLimitUntilLarge(1)
                    Text.saying(caption)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimitUntilLarge(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.futura(.caption, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .padding(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
            .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.practiceCardWash))
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the session, where you can save it")
    }
}
