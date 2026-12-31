import SwiftUI

/// A row on a run screen that opens a sheet: its name over what it's set to, and a chevron. **Practice Settings**
/// (ADR 0366 D1) and **Backing** (ADR 0368 D2) are drawn alike, so they are drawn here.
///
/// The whole row is the target, the gap between the words and the chevron included.
struct RunSettingRow: View {
    let title: String
    let detail: String
    /// In the card beside the drill on an iPad on its side (`RunSidePane`, ADR 0382 D4): larger, and while the run
    /// plays dimmed and without its chevron, since it opens nothing then.
    var inCard = false
    let onOpen: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        if inCard {
            row.buttonStyle(.inSheet(RunCardButtonStyle()))
        } else {
            row.buttonStyle(.plainInSheet)
        }
    }

    private var row: some View {
        Button(action: onOpen) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.futura(inCard ? .body : .subheadline, weight: .semibold))
                        .foregroundStyle(inCard && !isEnabled ? PocketColor.textSecondary : PocketColor.textPrimary)
                    Text(detail)
                        .font(.futura(inCard ? .footnote : .caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer()
                if !inCard || isEnabled {
                    Image(systemName: "chevron.right")
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .frame(minHeight: inCard ? RunSideCardStyle.row : nil)
            .contentShape(Rectangle())
        }
    }
}
