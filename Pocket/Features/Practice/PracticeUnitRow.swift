import SwiftUI

/// One row in a Practice library list (ADR 0046): a trainable unit's title, an optional context
/// line (a loop's song), and its command → reach line. Shared by the exercise and loop libraries
/// so the two read consistently.
struct PracticeUnitRow: View {
    let title: String
    /// Optional second line — a loop's song; `nil`/empty for an exercise (no song).
    var context: String?
    /// The command → reach line, in the unit's own tempo unit (BPM for exercises, % for loops).
    let progress: String
    /// Whether this unit is favourited (ADR 0119) — draws a small star beside the title.
    var isFavorite: Bool = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                // At the accessibility text sizes the star is written after the title, which has the whole row (ADR 0440 D7).
                RowTitle(title, symbol: nil, isFavorite: isFavorite)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                if isFavorite, !textSize.isAccessibilitySize {
                    Image(systemName: "star.fill")
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.practice)
                        .accessibilityLabel("Favourite")
                }
            }
            if let context, !context.isEmpty {
                Text(context)
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            // Empty for a unit with nothing to state — a freeform block with no click (ADR 0136).
            // Rendered conditionally rather than as an empty `Text`, which would still claim its line
            // of vertical space and leave the row looking like it lost something.
            if !progress.isEmpty {
                Text.saying(progress)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.practice)
            }
        }
        .padding(.vertical, 2)
    }
}
