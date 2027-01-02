import SwiftData
import SwiftUI

/// The **Long-term** tab of the Goals sheet: the ranked list of ADR 0171, edited here and only here
/// (ADR 0354 D7). What `LongTermGoalListView` did, moved into the tab, rank numbers, reorder, the cap
/// and the Met list included.
///
/// **Rank is the whole interaction.** Position sets the projected weight *and* the planner's
/// round-robin visit order (ADR 0171 D3), so the reorder control is a visible button at the head of
/// the list, never a hidden hold (ADR 0163).
///
/// **There is no date anywhere on this tab, and there must never be one** (ADR 0171 D1).
extension SessionGoalsSheet {

    @ViewBuilder var longTermSections: some View {
        rankedSection
        if !metLongTermGoals.isEmpty { metSection }
    }

    // MARK: - Ranked

    private var rankedSection: some View {
        Section {
            if activeLongTermGoals.isEmpty {
                Text("Nothing here yet. A long-term goal is something you\u{2019}re working toward "
                     + "with no deadline attached. The higher it sits, the harder it pulls when a "
                     + "session is built.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .listRowBackground(PocketColor.background)
            } else {
                ForEach(Array(activeLongTermGoals.enumerated()), id: \.element.uid) { pair in
                    longTermRow(pair.element, rank: pair.offset + 1)
                        .listRowBackground(PocketColor.background)
                }
                .onMove(perform: moveLongTerm)
                .onDelete(perform: deleteLongTerm)
            }
            if longTermHasRoom {
                Button { addingLongTermGoal = true; haptic(.light) } label: {
                    Label("Add a long-term goal", systemImage: "plus.circle.fill")
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.practice)
                }
                .listRowBackground(PocketColor.background)
            }
        } header: {
            rankedHeader
        } footer: {
            Text(longTermHasRoom
                 ? "Order them however you like. The top of the list pulls hardest when a session "
                   + "is built."
                 : "That\u{2019}s \(LongTermRank.maxGoals), the most a ranking stays meaningful at. "
                   + "Mark one met or delete one to add another.")
                .font(.futura(.caption))
        }
    }

    /// *Ranked* with the reorder button beside it. A host-owned flag rather than `EditButton` (ADR
    /// 0126), and never labelled plain *Done*: the sheet's own Done is in its toolbar.
    private var rankedHeader: some View {
        LineEnds {
            Text("Ranked")
        } trailing: {
            Button {
                isReordering.toggle()
                haptic(.light)
            } label: {
                Label(isReordering ? "Done reordering" : "Reorder",
                      systemImage: isReordering ? "checkmark.circle.fill" : "arrow.up.arrow.down.circle")
                    .font(.futura(.footnote, weight: .bold))
                    .textCase(nil)
            }
            .buttonStyle(.borderless)
            .tint(PocketColor.practice)
            .disabled(activeLongTermGoals.count < 2)
            .accessibilityLabel(isReordering ? "Done reordering" : "Reorder goals")
        }
    }

    private func longTermRow(_ goal: LongTermGoal, rank: Int) -> some View {
        Button { editingLongTermGoal = StableRef(value: goal); haptic(.light) } label: {
            HStack(spacing: 12) {
                Text("\(rank)")
                    .font(.futura(.callout, weight: .bold))
                    .foregroundStyle(PocketColor.practice)
                    .frame(minWidth: 20, alignment: .leading)
                    .fixedSize()
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.displayTitle)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(longTermGoalLine(goal, songs: songs))
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 8)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(goal.displayTitle), rank \(rank)")
    }

    // MARK: - Met

    private var metSection: some View {
        Section {
            ForEach(metLongTermGoals, id: \.uid) { goal in
                Button { editingLongTermGoal = StableRef(value: goal); haptic(.light) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(PocketColor.practice)
                        Text(goal.displayTitle)
                            .font(.futura(.body))
                            .foregroundStyle(PocketColor.textSecondary)
                        Spacer(minLength: 8)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(PocketColor.background)
            }
        } header: {
            Text("Met")
        } footer: {
            Text("Kept here, and no longer shaping new sessions.")
                .font(.futura(.caption))
        }
    }

    // MARK: - Mutation

    /// Reorder and renumber contiguously: `order` must stay gap-free or `LongTermRank` skips steps.
    private func moveLongTerm(from offsets: IndexSet, to destination: Int) {
        LongTermGoalStore.move(from: offsets, to: destination, in: activeLongTermGoals)
        context.saveOrLog()
        haptic(.light)
    }

    /// Delete, then close the gaps left behind, for the same reason the move renumbers.
    private func deleteLongTerm(at offsets: IndexSet) {
        let ordered = activeLongTermGoals
        for index in offsets where ordered.indices.contains(index) { context.delete(ordered[index]) }
        let survivors = ordered.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
        LongTermGoalStore.renumber(survivors)
        context.saveOrLog()
        haptic(.medium)
    }
}
