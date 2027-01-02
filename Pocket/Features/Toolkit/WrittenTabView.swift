import SwiftUI

/// **A written tab, to read** (ADR 0235 D2, D5): its title, when it last changed, and the tab drawn by
/// section, with **Edit** to write more. A tab opens here rather than in the writer: once it's written you
/// play from it far more often than you change it.
///
/// Nothing plays: there's no recording behind it. It exports as plain text or a PDF from the toolbar
/// (ADR 0236 D9), which superseded the legal review sharing used to wait on (0150, 0235 D8).
struct WrittenTabView: View {
    let tab: WrittenTab

    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    /// What *Send this tab…* opens on.
    @State private var sending: SentToolkitItem?

    var body: some View {
        let payload = tab.payload
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tab.displayTitle)
                        .font(.futura(.title2, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(changedLine)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if payload.labels.isEmpty {
                    Text("No notes yet. Tap Edit to write the first on the neck.")
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                } else {
                    PieceDrawing(notes: payload.notes, spelling: NoteSpelling(rawValue: accidentalRaw) ?? .default)
                        .environment(\.tabRowsWaitToBeSeen, true)
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(PocketColor.surfaceSubtle))
                }
                Text("Written on the neck. Nothing plays, because there’s no recording behind it.")
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .padding(20)
            .readableWidth()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !payload.labels.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    TabExportMenu(source: .written(title: tab.displayTitle, notes: payload.notes,
                                                   spelling: NoteSpelling(rawValue: accidentalRaw) ?? .default),
                                  onSend: sendAction(payload))
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink("Edit") { TabWriterView(tab: tab) }
                    .accessibilityIdentifier("tab.edit")
            }
        }
        .tint(PocketColor.toolkit)
        .sheet(item: $sending) { SendToolkitSheet(item: $0) }
    }

    /// *Send this tab…*, or `nil` for one the other phone would turn away.
    private func sendAction(_ payload: WrittenTabPayload) -> (() -> Void)? {
        guard ToolkitContent.tab(payload).canBeSent else { return nil }
        return { sending = SharedToolkitBuilder.item(tab) }
    }

    /// *Changed today*, *Changed yesterday*, or *Changed on 26 Sep 2026*.
    private var changedLine: String {
        let day = WrittenTab.day(tab.changedAt)
        switch day {
        case "Today", "Yesterday": return "Changed \(day.lowercased())"
        default: return "Changed on \(day)"
        }
    }
}
