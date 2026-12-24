import SwiftUI

/// **Add this chord?**, **Add this progression?** or **Add this tab?** (ADR 0394 D4): somebody's, drawn and playable
/// before anything is written (ADR 0188 D9), with who it's from and the name it will take here.
///
/// Free, as everything in the Toolkit is (ADR 0263 D1), so it carries no `PlanGated`.
struct ReceivedToolkitPreviewSheet: View {
    let received: ReceivedToolkitItem
    /// The name it lands under, and whether it's here already: worked out once, as this opens.
    let landing: ToolkitLanding
    /// Land it. The host owns the store, as it does for everything else that arrives.
    let onAdd: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ToolkitContentView(content: received.content, name: received.displayName)
                    if landing.isHere {
                        note(ToolkitCopy.isHere(received.content.kind), PocketColor.textPrimary)
                    } else {
                        goesIn
                        if let clash = ToolkitCopy.clash(received, landing: landing) {
                            note(clash, PocketColor.textPrimary)
                        }
                    }
                    note(ToolkitCopy.provenance(received), PocketColor.textSecondary)
                }
                .padding(20)
                .readableWidth()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .sheetTitle(ToolkitCopy.addTitle(received.content.kind))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(landing.isHere ? "Done" : "Cancel") { dismiss() }
                }
                if !landing.isHere {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            onAdd()
                            dismiss()
                        }
                    }
                }
            }
        }
        .tint(PocketColor.toolkit)
        // A bass chord sounds through the shared engine, which this screen has to let go of.
        .hearStopsOnDisappear()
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
