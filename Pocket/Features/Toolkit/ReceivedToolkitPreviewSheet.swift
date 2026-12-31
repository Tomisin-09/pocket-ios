import SwiftUI

/// **Add this chord?**, **Add this progression?**, **Add this tab?** or **Add this preset?** (ADR 0394 D4, 0415 D3):
/// somebody's, drawn and playable before anything is written (ADR 0188 D9), with who it's from and the name it will take
/// here.
///
/// Free, as everything in the Toolkit is (ADR 0263 D1), so it carries no `PlanGated`. A metronome preset is free to play,
/// and **Add** meets the wall without the plan, as saving one of your own does (ADR 0415 D5).
struct ReceivedToolkitPreviewSheet: View {
    let received: ReceivedToolkitItem
    /// The name it lands under, and whether it's here already: worked out once, as this opens.
    let landing: ToolkitLanding
    /// Play a preset on the metronome, which the host opens once this has closed.
    var onPlay: (MetronomePresetSetting) -> Void = { _ in }
    /// Land it. The host owns the store, as it does for everything else that arrives.
    let onAdd: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(PlanStore.self) private var plan: PlanStore?
    /// **Add** tapped without the plan: the wall is up.
    @State private var addWaiting: AddAsked?

    private struct AddAsked: Identifiable { let id = UUID() }

    private var kind: SharedPracticeKind { received.content.kind }
    private var showsLock: Bool { kind == .preset && plan.showsPlanLocks }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ToolkitContentView(content: received.content, name: received.displayName) { preset in
                        onPlay(preset)
                        dismiss()
                    }
                    if landing.isHere {
                        note(ToolkitCopy.isHere(kind), PocketColor.textPrimary)
                    } else {
                        goesIn
                        if let clash = ToolkitCopy.clash(received, landing: landing) {
                            note(clash, PocketColor.textPrimary)
                        }
                        if showsLock { note(ToolkitCopy.presetIsFreeToPlay, PocketColor.textPrimary) }
                    }
                    note(ToolkitCopy.provenance(received), PocketColor.textSecondary)
                }
                .padding(20)
                .readableWidth()
            }
            .scrollsPastItsButtons()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .sheetTitle(ToolkitCopy.addTitle(kind))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(landing.isHere ? "Done" : "Cancel") { dismiss() }
                }
                if !landing.isHere {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(action: addTapped) {
                            HStack(spacing: 6) {
                                Text("Add")
                                if showsLock { PlanLockBadge() }
                            }
                        }
                        .planLockedValue(showsLock)
                    }
                }
            }
        }
        .planWall(.presets, for: $addWaiting) { _ in add() }
        .tint(received.content.tint)
        // A bass chord sounds through the shared engine, which this screen has to let go of.
        .hearStopsOnDisappear()
    }

    private func addTapped() {
        if kind == .preset, !plan.planIsOn { addWaiting = AddAsked() } else { add() }
    }

    private func add() {
        onAdd()
        dismiss()
    }

    /// On one line where there's room, else one over the other, so *My progressions* is never broken mid-word.
    private var goesIn: some View {
        let label = Text("Goes in").foregroundStyle(PocketColor.textPrimary)
        let shelf = Text(received.content.shelf).foregroundStyle(PocketColor.textSecondary)
        return ViewThatFits(in: .horizontal) {
            HStack { label; Spacer(); shelf }
            VStack(alignment: .leading, spacing: 4) { label; shelf }
        }
        .font(.futura(.body))
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: String, _ colour: Color) -> some View {
        Text(text)
            .font(.futura(.subheadline))
            .foregroundStyle(colour)
            .fixedSize(horizontal: false, vertical: true)
    }
}
