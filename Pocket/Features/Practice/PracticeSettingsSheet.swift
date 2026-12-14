import SwiftUI

/// The **Practice Settings** row (ADR 0366 D1): the title, what the phases will play, and a chevron. It
/// opens `PracticeSettingsSheet`, so the four rows no longer push the staircase off the screen. Closed,
/// the panel looked like this, so a screen where nobody opens it looks as it did.
///
/// Read as *Practice settings*, with the summary as its value (D8), the way the Backing row reads as
/// *Backing* with what plays as its value (ADR 0368 D12).
struct PracticeSettingsRow: View {
    /// `RampSummary.header` — *76 → 90 · reach 95 · back to 85 BPM*.
    let summary: String
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Practice Settings")
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(summary)
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            // The whole row is the target, the gap between the words and the chevron included.
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Practice settings")
        .accessibilityValue(summary)
        .accessibilityHint("Shapes each phase of the run")
    }
}

/// The **Practice Settings** sheet (ADR 0366 D2): the staircase pinned at the top, lighting the open
/// row's phase (ADR 0221 D1), over the four rows, which scroll. Full height, as Time & feel is.
///
/// **Done only closes it**, and swiping down does the same (D4). The rows edit the host's own values
/// through `panel`'s bindings and closures, so the edits are already where they belong: held for
/// *Save changes* or Start on a run screen (ADR 0057), written to the model on a block preview.
struct PracticeSettingsSheet: View {
    let panel: PracticeSettingsPanel
    /// The screen's own staircase, so the sheet draws the same ramp with the same length line. The sheet
    /// lights the open row's phase on it; the screen's never lights one (D3).
    let stairs: RoutineStairs
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                litStairs
                    // Capped: at the largest sizes its signpost, captions and length line took half a
                    // small phone's height, leaving an open row a sliver to scroll in. The rows keep
                    // every size, and so does the screen's own staircase.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 16)
                ScrollView {
                    panel
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Practice Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.futura(.body, weight: .bold))
                        .tint(panel.tint)
                }
            }
        }
    }

    /// The staircase, lit for the open row: its bars at full weight, the rest dimmed, its caption in the
    /// tint. No open row lights nothing, as before.
    private var litStairs: RoutineStairs {
        var lit = stairs
        lit.highlightedPhase = panel.openPhase
        return lit
    }
}
