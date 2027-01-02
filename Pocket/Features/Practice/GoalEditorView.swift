import SwiftData
import SwiftUI

/// The **goal editor** (V2 planner Slice 3, ADR 0015 S1 / Decision 7): create a practice goal from a
/// curated `GoalTemplate`, or edit an existing one. A new goal starts on the template picker; picking
/// one seeds the title and a sensible skill set the user then **trims** (no free-text / AI in V2).
/// Priority is the three-level `GoalPriority` surface over the stored `weight`; a repertoire goal
/// (any selected skill in `repertoire` mode) additionally asks for a target song (Path B). Editing
/// adds a **met** toggle and delete. Mutations are applied to the passed context and saved on Save.
///
/// This edits the **short-term** tier — what you want out of *this* session (ADR 0171). The
/// template picker, skill trimming and target song are shared with `LongTermGoalEditorView` via
/// `GoalAuthoringSections`; what is local here is the priority segment, because weighting is the
/// thing that distinguishes this tier from the ranked one.
struct GoalEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    /// The goal under edit, or `nil` to create a new one (which begins on the template picker).
    let existing: Goal?
    /// The song library, for the repertoire target picker.
    let songs: [Song]
    /// The drill and loop libraries, for the line under each skill saying what it would actually
    /// pull into a session (ADR 0216 D4).
    @Query private var exercises: [Exercise]
    @Query private var loops: [Loop]
    /// For a drill made from a skill's fix: the profile's instrument and default command tempo.
    @Query private var profiles: [Profile]
    /// The drill a skill's fix is creating, while that sheet is up.
    @State private var fixExercise: SkillFixExercise?

    /// The chosen template for a new goal — `nil` until picked (the picker is shown until then).
    @State private var template: GoalTemplate?
    @State private var title = ""
    @State private var priority: GoalPriority = .normal
    /// Every skill offered as a trimmable row (the template's or the existing goal's seeded set).
    @State private var offeredSkillIDs: [String] = []
    /// The subset currently kept — tapping a row toggles membership.
    @State private var keptSkillIDs: Set<String> = []
    @State private var targetSong: Song?
    @State private var isMet = false
    /// Whether the full-catalog skill picker is showing (R2 — add skills beyond the template's seed).
    @State private var showingSkillPicker = false
    /// Whether the player chose **Something else** — no template, straight to the form. Its own flag
    /// rather than a sentinel template, because `template` is also what supplies the fallback title,
    /// and a blank start deliberately has none.
    @State private var startedBlank = false
    /// The fields once loaded, to tell what Cancel would lose (ADR 0343): picking a template is a change.
    @State private var opened: FormFields?
    private var fields: FormFields { FormFields(template?.id, title, priority, keptSkillIDs, targetSong, isMet) }
    private var goalChanged: Bool { opened.map { $0 != fields } ?? false }
    private var losing: String { existing == nil ? LeaveWarning.new("goal") : LeaveWarning.changes }
    /// The goal a first Save made, so Save after a failed save edits it rather than adding a second
    /// (ADR 0318).
    @State private var created: Goal?
    @State private var saveFailed = false

    /// Whether any kept skill routes via the target song (Path B) — drives the song picker's presence.
    private var needsTargetSong: Bool { goalNeedsTargetSong(keptSkillIDs) }

    /// A new goal with no template chosen yet shows the picker instead of the field form.
    private var isPickingTemplate: Bool { existing == nil && template == nil && !startedBlank }

    var body: some View {
        NavigationStack {
            Group {
                if isPickingTemplate {
                    GoalTemplatePicker(onPick: choose, onStartBlank: startBlank)
                } else {
                    editorForm
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(existing == nil ? "New goal" : "Edit goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    LeaveButton("Cancel", unsaved: goalChanged, losing: losing) { dismiss() }
                        .tint(PocketColor.textSecondary)
                }
                if !isPickingTemplate {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") { save() }
                            .font(.futura(.body, weight: .bold))
                            .tint(PocketColor.practice)
                            .disabled(keptSkillIDs.isEmpty)
                    }
                }
            }
        }
        .sheetHoldsWork(goalChanged, losing: losing)
        .onAppear {
            loadExisting()
            if opened == nil { opened = fields }
        }
        .saveFailedAlert(isPresented: $saveFailed, retry: commit)
    }

    // MARK: - Editor form

    private var editorForm: some View {
        List {
            Section("Name") {
                TextField("Goal name", text: $title)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    // Same as the routine and loop name fields: the placeholder is not a label, and
                    // the `Name` header is a separate element (ADR 0213 D1).
                    .accessibilityLabel("Goal name")
                    .listRowBackground(PocketColor.background)
            }

            Section {
                Picker("Priority", selection: $priority) {
                    ForEach(GoalPriority.allCases) { level in
                        Text(level.label).tag(level)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(PocketColor.background)
            } header: {
                Text("Priority")
            } footer: {
                Text("How hard this goal pulls its skills up today's session.")
                    .font(.futura(.caption))
            }

            GoalSkillsSection(offeredSkillIDs: $offeredSkillIDs, keptSkillIDs: $keptSkillIDs,
                              showingSkillPicker: $showingSkillPicker,
                              reach: goalSkillReach(offeredSkillIDs,
                                                    targetSong: needsTargetSong ? targetSong : nil,
                                                    exercises: exercises, loops: loops, songs: songs),
                              onFix: applyFix)

            if needsTargetSong { GoalTargetSongSection(songs: songs, targetSong: $targetSong) }

            metAndDeleteSection
        }
        .sheet(isPresented: $showingSkillPicker) {
            SkillPickerSheet(offeredSkillIDs: $offeredSkillIDs, keptSkillIDs: $keptSkillIDs)
        }
        // The name follows the song until the player types one of their own (ADR 0298 D1).
        .onChange(of: targetSong?.title) { old, new in
            title = GoalTitle.following(title, from: old, to: new)
        }
        .skillFixSheet($fixExercise, profile: profiles.first, context: context)
    }

    /// A skill's fix, tapped. Only the two that make a drill act; the rest are lines of text.
    private func applyFix(_ skillID: String, _ fix: SkillAssociation.Fix) {
        guard let exercise = SkillFixExercise(fix: fix, skillID: skillID) else { return }
        fixExercise = exercise
        haptic(.light)
    }

    private var metAndDeleteSection: some View {
        Group {
            if existing != nil {
                Section {
                    Toggle("Mark as met", isOn: $isMet)
                        .font(.futura(.body))
                        .tint(PocketColor.practice)
                        .listRowBackground(PocketColor.background)
                    Button(role: .destructive) { deleteGoal() } label: {
                        Label("Delete goal", systemImage: "trash")
                            .font(.futura(.body))
                            .deleteWords()
                    }
                    .listRowBackground(PocketColor.background)
                } footer: {
                    Text("A met goal stays in your history but stops shaping new sessions.")
                        .font(.futura(.caption))
                }
            }
        }
    }

    // MARK: - State

    /// Seed the editor from an existing goal (once, on appear). New goals seed from their template
    /// via `choose(_:)` instead.
    private func loadExisting() {
        guard let existing, offeredSkillIDs.isEmpty else { return }
        // A goal saved under the song template's placeholder opens named for its song (ADR 0298 D1).
        title = GoalTitle.following(existing.title, from: nil, to: existing.targetSong?.title)
        priority = GoalPriority.nearest(toWeight: existing.weight)
        offeredSkillIDs = existing.skillIDs
        keptSkillIDs = Set(existing.skillIDs)
        targetSong = existing.targetSong
        isMet = existing.isMet
    }

    /// Seed a new goal's fields from the picked template and move on to the field form.
    private func choose(_ candidate: GoalTemplate) {
        template = candidate
        title = candidate.title
        offeredSkillIDs = candidate.skillIDs
        keptSkillIDs = Set(candidate.skillIDs)
        haptic(.light)
    }

    /// **Something else** — go to the form with nothing seeded and open the catalogue straight away,
    /// because an empty Skills section with only an "Add skills" button is a dead end to land on.
    private func startBlank() {
        startedBlank = true
        showingSkillPicker = true
        haptic(.light)
    }

    // MARK: - Persistence

    /// Commit the edit: mutate the existing goal or insert a new one, preserving the offered skill
    /// order (only the kept subset is stored). A repertoire goal without a chosen song still saves —
    /// it simply produces no Path-B candidates until one is picked (the app never refuses, ADR 0073).
    private func save() {
        let keptOrdered = offeredSkillIDs.filter { keptSkillIDs.contains($0) }
        let finalTitle = title.trimmingCharacters(in: .whitespaces)
        let goal = existing ?? created ?? Goal()
        goal.title = finalTitle.isEmpty ? (template?.title ?? "Goal") : finalTitle
        goal.weight = priority.weight
        goal.skillIDs = keptOrdered
        goal.targetSong = needsTargetSong ? targetSong : nil
        goal.isMet = isMet
        if existing == nil, created == nil {
            context.insert(goal)
            created = goal
        }
        commit()
    }

    /// The save and the close, which *Try again* repeats. A failed save keeps the editor open (ADR 0318).
    private func commit() {
        guard context.saveOrLog() else { saveFailed = true; return }
        haptic(.medium)
        dismiss()
    }

    private func deleteGoal() {
        if let existing { context.delete(existing); context.saveOrLog() }
        haptic(.medium)
        dismiss()
    }
}

#Preview("Goal editor — new") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Goal.self, Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    return GoalEditorView(existing: nil, songs: [])
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
