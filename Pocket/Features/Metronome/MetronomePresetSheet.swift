import SwiftData
import SwiftUI

/// Everything a preset keeps **as it stood when the bookmark was tapped** (ADR 0260): the tempo, the bar,
/// the feel and the band (ADR 0364 D9), which is what either save keeps. The identity is the
/// presentation, not the tempo, so `.sheet(item:)` presents once.
struct MetronomeSnapshot: Identifiable {
    let id = UUID()
    let setting: MetronomePresetSetting
}

/// A *Save as exercise* that has been asked for: what goes into the new drill, and the name the form
/// opens on (a preset's, or none).
private struct ExerciseDraftRequest: Identifiable {
    let id = UUID()
    let setting: MetronomePresetSetting
    var name = ""
}

/// **Presets** (ADR 0346 D5): the two ways of saving what's on the click, and the presets to load
/// back onto it. Loading one, renaming it and deleting it are free. Saving one and sending one need the plan (ADR 0415
/// D1, D3), as the two doors into Practice do, which gate themselves.
struct MetronomePresetSheet: View {
    let snapshot: MetronomeSnapshot
    let defaultInstrument: Instrument
    /// The preset on the click, ticked in the list.
    let loadedUID: UUID?
    let onLoad: (MetronomePreset) -> Void
    /// Called before a preset is deleted, so the metronome can let go of it.
    let onDelete: (MetronomePreset) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(PlanStore.self) private var plan: PlanStore?
    @Query(sort: \MetronomePreset.createdAt, order: .reverse) private var presets: [MetronomePreset]

    @State private var namingNew = false
    /// *Save as a preset* tapped without the plan: the wall is up (ADR 0415 D1).
    @State private var saveWaiting: MetronomeSnapshot?
    /// The preset on its way to somebody, and the same while the wall is up in front of it (ADR 0415 D3).
    @State private var sending: SentToolkitItem?
    @State private var sendWaiting: SentToolkitItem?
    @State private var makingExercise: ExerciseDraftRequest?
    @State private var renaming: MetronomePreset?
    @State private var deleting: MetronomePreset?
    /// A preset whose loading would throw away chords kept nowhere else, waiting on the answer (ADR 0364 D5).
    @State private var replacing: MetronomePreset?
    @State private var typedName = ""
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            List {
                saveSection
                presetSection
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Presets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.futura(.body, weight: .bold))
                        .tint(PocketColor.metronome)
                }
            }
        }
        // The template picker (ADR 0261), behind the plan: `NewExerciseSheet` gates itself.
        .sheet(item: $makingExercise) { exerciseSheet($0) }
        .planWall(.presets, for: $saveWaiting) { _ in nameNew() }
        .sheet(item: $sending) { SendToolkitSheet(item: $0) }
        .planWall(.presets, for: $sendWaiting) { sending = $0 }
        .alert("Save as a preset", isPresented: $namingNew) {
            nameField
            Button("Save", action: savePreset)
                .disabled(committedName.isEmpty)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(snapshot.setting.summary)
        }
        .alert("Rename preset", isPresented: presenting($renaming)) {
            nameField
            Button("Rename", action: rename)
                .disabled(committedName.isEmpty)
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete \(displayName(deleting))?", isPresented: presenting($deleting)) {
            Button("Delete", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        }
        .replaceChordsAlert(for: $replacing, then: load)
        .saveFailedAlert(isPresented: $saveFailed) { saveFailed = !context.saveOrLog() }
    }

    /// Stops at the limit as it is typed (ADR 0346 D2).
    private var nameField: some View {
        TextField("Name", text: $typedName)
            .onChange(of: typedName) { _, name in
                if name.count > MetronomePreset.nameLimit {
                    typedName = String(name.prefix(MetronomePreset.nameLimit))
                }
            }
    }

    private var saveSection: some View {
        Section {
            planButton("Save as a preset", systemImage: "bookmark") {
                if plan.planIsOn { nameNew() } else { saveWaiting = snapshot }
            }
            planButton("Save as exercise…", systemImage: "plus.square.on.square") {
                makingExercise = ExerciseDraftRequest(setting: snapshot.setting)
            }
        } footer: {
            Text("A preset keeps the tempo, the bar and the band.")
                .font(.futura(.footnote))
        }
        .font(.futura(.body))
        .tint(PocketColor.metronome)
        .foregroundStyle(PocketColor.textPrimary)
    }

    /// A row that needs the plan, with its lock while the plan is off.
    private func planButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Label(title, systemImage: systemImage)
                if plan.showsPlanLocks { PlanLockBadge() }
            }
        }
        .planLockedValue(plan.showsPlanLocks)
    }

    @ViewBuilder
    private var presetSection: some View {
        if !presets.isEmpty {
            Section {
                ForEach(presets, id: \.uid) { preset in
                    row(preset)
                }
            } header: {
                Text("Your presets")
                    .font(.futura(.footnote))
            }
        }
    }

    private func row(_ preset: MetronomePreset) -> some View {
        let isLoaded = preset.uid == loadedUID
        return HStack(spacing: 8) {
            Button {
                if asksFirst(preset) { replacing = preset } else { load(preset) }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayName(preset))
                            .font(.futura(.body))
                            .foregroundStyle(PocketColor.textPrimary)
                        Text(preset.setting.summary)
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    Spacer()
                    if isLoaded {
                        Image(systemName: "checkmark")
                            .foregroundStyle(PocketColor.metronome)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isLoaded ? .isSelected : [])
            rowMenu(preset)
        }
        // No full swipe, and not `role: .destructive`: delete asks first, and that role takes the row
        // off the list before the answer.
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete") { deleting = preset }
                .tint(PocketColor.danger)
            Button("Rename") { startRenaming(preset) }
                .tint(PocketColor.metronome)
        }
    }

    /// A visible way to everything a preset can do, *Make exercise…* above all, which a swipe
    /// would hide. A menu draws one glyph a row, so without the plan the lock stands in for it.
    private func rowMenu(_ preset: MetronomePreset) -> some View {
        Menu {
            Button {
                makingExercise = ExerciseDraftRequest(setting: preset.setting, name: preset.name)
            } label: {
                Label("Make exercise…", systemImage: plan.showsPlanLocks ? "lock.fill" : "plus.square.on.square")
            }
            .planLockedRow("Make exercise…", locked: plan.showsPlanLocks)
            Button { send(preset) } label: {
                Label("Send this preset…", systemImage: plan.showsPlanLocks ? "lock.fill" : "square.and.arrow.up")
            }
            .disabled(!ToolkitContent.preset(preset.setting).canBeSent)
            .planLockedRow("Send this preset…", locked: plan.showsPlanLocks)
            Button { startRenaming(preset) } label: { Label("Rename", systemImage: "pencil") }
            Button(role: .destructive) { deleting = preset } label: { Label("Delete", systemImage: "trash") }
        } label: {
            Image(systemName: "ellipsis")
                .foregroundStyle(PocketColor.metronome)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Options for \(displayName(preset))")
    }

    private func exerciseSheet(_ request: ExerciseDraftRequest) -> some View {
        let setting = request.setting
        return NewExerciseSheet(initialCommand: setting.bpm, initialSignature: setting.signature,
                                defaultInstrument: defaultInstrument, initialName: request.name) { plan in
            // Through `finalise(in:)`, the one insert path (ADR 0046).
            Self.savedDrillPlan(plan, from: setting).finalise(in: context)
        }
    }

    /// The drill *Save as exercise…* and *Make exercise…* make from the sheet's plan and `setting`.
    /// **Command only** (ADR 0260 D1): the tempo, with no warm-up, reach or back-off around it. The beat
    /// row and grouping go with the meter they were set in (ADR 0326 D7), so another meter picked in the
    /// sheet starts from its own. The subdivision and the swing go whatever the meter, as a new meter
    /// keeps them on the metronome (ADR 0365 D5). The band goes too (ADR 0368 D7), its chords as a loop of the
    /// drill's own, not following the drill's (ADR 0369 D8).
    static func savedDrillPlan(_ plan: NewExercisePlan, from setting: MetronomePresetSetting) -> NewExercisePlan {
        var flat = plan
        flat.commandOnly = true
        if plan.signature == setting.signature {
            flat.beats = setting.beats
            flat.grouping = setting.grouping
        }
        flat.subdivision = setting.subdivision
        flat.swing = setting.swing
        flat.band = setting.band.map { band in
            var carried = band
            carried.chords.followsDrill = false
            return carried
        }
        return flat
    }

    // MARK: - Writes

    private var committedName: String { MetronomePreset.committedName(typedName) }

    /// Ask for a new preset's name.
    private func nameNew() {
        typedName = ""
        namingNew = true
    }

    /// Keep what was on screen at the tap, then put it on the click as the loaded preset.
    private func savePreset() {
        let preset = MetronomePreset(name: typedName, setting: snapshot.setting)
        context.insert(preset)
        saveFailed = !context.saveOrLog()
        onLoad(preset)
        haptic(.medium)
    }

    private func send(_ preset: MetronomePreset) {
        let item = SharedToolkitBuilder.item(preset)
        if plan.planIsOn { sending = item } else { sendWaiting = item }
    }

    private func startRenaming(_ preset: MetronomePreset) {
        typedName = preset.name
        renaming = preset
    }

    private func rename() {
        guard let renaming, !committedName.isEmpty else { return }
        renaming.name = committedName
        saveFailed = !context.saveOrLog()
    }

    private func delete() {
        guard let preset = deleting else { return }
        deleting = nil
        onDelete(preset)
        context.delete(preset)
        saveFailed = !context.saveOrLog()
    }

    // MARK: - Helpers

    private func displayName(_ preset: MetronomePreset?) -> String {
        guard let name = preset?.name, !name.isEmpty else { return "Untitled" }
        return name
    }

    /// Put the preset on the metronome and close.
    private func load(_ preset: MetronomePreset) {
        onLoad(preset)
        haptic(.light)
        dismiss()
    }

    /// Loading asks first when it would throw away chords kept nowhere else (ADR 0364 D5): read from the
    /// bars as they stood at the bookmark's tap, which nothing can change while the sheet is up.
    private func asksFirst(_ preset: MetronomePreset) -> Bool {
        guard let bars = snapshot.setting.band?.chords.loop else { return false }
        return bars.wouldBeLost(loading: preset.setting.band?.chords.loop,
                                keptIn: presets.compactMap { $0.setting.band?.chords.loop })
    }

    private func presenting(_ item: Binding<MetronomePreset?>) -> Binding<Bool> {
        Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
}
