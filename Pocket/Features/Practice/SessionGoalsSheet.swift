import SwiftData
import SwiftUI

/// **Goals** — the sheet behind *Edit goals* on Today's session (ADR 0354 D3).
///
/// Two tabs, **Today** and **Long-term**, each a list with one switch at its top, *Use for this
/// session*. The tab only chooses which list is on screen; the switches decide which lists the
/// session uses (`SessionGoalUse`), and the line under the question says the result in words. A
/// tab that quietly meant *use only these* would change the session by browsing.
///
/// - **Today** holds goals for this sitting, set with the same editor as before (`GoalEditorView`).
///   They clear themselves overnight (D5), so there is no Clear and no Met list. A goal worth
///   keeping goes across with **Make long-term** (D6).
/// - **Long-term** is the ranked list, and since the Practice card's goal chips went (D7) it is the
///   only place that list is edited: rank, add, edit, delete, and the met goals kept below. ADR 0171
///   D6 kept one editable surface for the list; this is still one, moved.
///
/// Every editor sheet hangs from the root, never from a row: a `.sheet` inside a `List` row loses its
/// write on iOS 18 (memory `sheet-on-a-list-row-loses-its-write`).
struct SessionGoalsSheet: View {
    @Binding var use: SessionGoalUse

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) var context
    @Query private var goals: [Goal]
    @Query var longTermGoals: [LongTermGoal]
    @Query(sort: \Song.title) var songs: [Song]

    enum Tab: Hashable { case today, longTerm }
    @State private var tab: Tab = .today
    @State private var editingGoal: StableRef<Goal>?
    @State private var addingGoal = false
    @State var editingLongTermGoal: StableRef<LongTermGoal>?
    @State var addingLongTermGoal = false
    @State var isReordering = false
    @State var saveFailed = false

    /// Today's goals, newest first: the order the session deals them in.
    private var todaysGoals: [Goal] {
        Goal.todays(goals).sorted { $0.dateAdded > $1.dateAdded }
    }

    private var activeTodayCount: Int { todaysGoals.filter { !$0.isMet }.count }

    var activeLongTermGoals: [LongTermGoal] {
        LongTermGoalStore.inRankOrder(longTermGoals).filter { !$0.isMet }
    }

    var metLongTermGoals: [LongTermGoal] {
        LongTermGoalStore.inRankOrder(longTermGoals).filter(\.isMet)
    }

    /// Room for one more on the long-term list, by the cap its own *Add* honours.
    var longTermHasRoom: Bool { LongTermGoalStore.hasRoom(forOneMoreAfter: longTermGoals.count) }

    var body: some View {
        NavigationStack {
            List {
                tabPicker
                useSwitch
                switch tab {
                case .today: todaySection
                case .longTerm: longTermSections
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Goals")
            .navigationBarTitleDisplayMode(.inline)
            // The long-term list's reorder idiom (ADR 0126): a host-owned flag, not `EditButton`.
            .environment(\.editMode, .constant(isReordering && tab == .longTerm ? .active : .inactive))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.futura(.body, weight: .bold))
                        .tint(PocketColor.practice)
                }
            }
            .sheet(isPresented: $addingGoal) { GoalEditorView(existing: nil, songs: songs) }
            .sheet(item: $editingGoal) { GoalEditorView(existing: $0.value, songs: songs) }
            .sheet(isPresented: $addingLongTermGoal) {
                LongTermGoalEditorView(existing: nil, songs: songs, newGoalOrder: longTermGoals.count)
            }
            .sheet(item: $editingLongTermGoal) { LongTermGoalEditorView(existing: $0.value, songs: songs) }
            .saveFailedAlert(isPresented: $saveFailed, retry: { if context.saveOrLog() { haptic(.medium) } })
        }
        .tint(PocketColor.practice)
    }

    // MARK: - Tabs and the switch

    private var tabPicker: some View {
        Section {
            Picker("Goals", selection: $tab) {
                Text("Today \u{00B7} \(activeTodayCount)").tag(Tab.today)
                Text("Long-term \u{00B7} \(activeLongTermGoals.count)").tag(Tab.longTerm)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .onChange(of: tab) { isReordering = false }
        }
    }

    /// *Use for this session*, for the list on screen. Its caption says what that list does in the
    /// deal, or, switched off, that this session leaves it out.
    private var useSwitch: some View {
        let isToday = tab == .today
        let binding = isToday ? $use.usesToday : $use.usesLongTerm
        let caption: String = switch (isToday, binding.wrappedValue) {
        case (true, true): "Dealt first, before your long-term goals."
        case (true, false): "Off: this session leaves today\u{2019}s goals out."
        case (false, true): "Dealt in this order, after today\u{2019}s goals."
        case (false, false): "Off: this session leaves your long-term goals out."
        }
        return Section {
            Toggle(isOn: binding) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Use for this session")
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(caption)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .tint(PocketColor.practice)
            .listRowBackground(PocketColor.surfaceSubtle)
        }
    }

    // MARK: - Today

    private var todaySection: some View {
        Section {
            if todaysGoals.isEmpty {
                Text("Nothing set for today. A goal here steers just today\u{2019}s sessions, "
                     + "then clears itself overnight.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .listRowBackground(PocketColor.background)
            }
            ForEach(todaysGoals, id: \.uid) { goal in
                todayRow(goal)
                    .listRowBackground(PocketColor.background)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) { delete(goal) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            Button { addingGoal = true; haptic(.light) } label: {
                Label("Add a goal for today", systemImage: "plus.circle.fill")
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.practice)
            }
            .listRowBackground(PocketColor.background)
        } footer: {
            Text(longTermHasRoom || todaysGoals.isEmpty
                 ? "Today\u{2019}s goals clear themselves overnight. Make one long-term to keep it."
                 : "Today\u{2019}s goals clear themselves overnight. Your long-term list is full, so "
                   + "mark one met or delete one to make room for another.")
                .font(.futura(.caption))
        }
    }

    /// A today's goal: tap it to edit, or *Make long-term*. Two buttons in one row, each with its own
    /// style, so a tap on one can't fire the other; the edit button takes the whole row's width.
    private func todayRow(_ goal: Goal) -> some View {
        RowOrColumn(columnSpacing: 8) {
            Button { editingGoal = StableRef(value: goal); haptic(.light) } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(goal.displayTitle)
                            .font(.futura(.body))
                            .foregroundStyle(goal.isMet ? PocketColor.textSecondary : PocketColor.textPrimary)
                        Text(subtitle(for: goal))
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Edits this goal")
            Button { makeLongTerm(goal) } label: {
                Label("Make long-term", systemImage: "arrow.up.right")
                    .font(.futura(.footnote))
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderless)
            .tint(PocketColor.practice)
            .disabled(!longTermHasRoom)
            .accessibilityLabel("Make \(goal.displayTitle) long-term")
            .accessibilityInputLabels(["Make long-term"])
        }
    }

    /// *3 skills · Slow Bend · Met* — the goal's shape at a glance.
    private func subtitle(for goal: Goal) -> String {
        let count = goal.skillIDs.count
        var parts = ["\(count) skill\(count == 1 ? "" : "s")"]
        if let song = goal.targetSong, !song.title.isEmpty { parts.append(song.title) }
        if goal.isMet { parts.append("Met") }
        return parts.joined(separator: " \u{00B7} ")
    }

    private func delete(_ goal: Goal) {
        context.delete(goal)
        context.saveOrLog()
        haptic(.medium)
    }

    /// **Make long-term** (ADR 0354 D6): the goal moves to the bottom of the ranked list, keeping its
    /// name, skills and song, and leaves today's. The player asked for it to be kept, so a failed
    /// save is said, not swallowed (ADR 0318).
    private func makeLongTerm(_ goal: Goal) {
        guard longTermHasRoom else { return }
        let made = LongTermGoalStore.promoted(goal, below: longTermGoals.count)
        context.insert(made)
        made.targetSong = goal.targetSong
        context.delete(goal)
        if context.saveOrLog() { haptic(.medium) } else { saveFailed = true }
    }
}
