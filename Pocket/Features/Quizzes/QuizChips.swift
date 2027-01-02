import SwiftUI

/// An answer to tap (ADR 0378 D4). Once a question is answered, the right answer turns green and a wrong pick
/// stays where it is, faded and struck through. Nothing turns red.
struct QuizChip: View {
    enum Mark: Equatable {
        case none, answer, wrongPick
    }

    let top: String
    var bottom: String?
    var height: CGFloat = 54
    var mark: Mark = .none
    /// A chord's own colour, for Fill the gaps' chips; `nil` for the plain surface.
    var colour: Color?
    var spoken: String?
    /// Once the answer shows, tapping the chip plays what it names (ADR 0379 D5, D6): a small play mark
    /// says so.
    var plays = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(top)
                    .font(.futura(.headline))
                    .strikethrough(mark == .wrongPick)
                if let bottom {
                    Text(bottom)
                        .font(.futura(.caption))
                        .strikethrough(mark == .wrongPick)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .foregroundStyle(ink)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(fill))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(mark == .answer ? PocketColor.confirmText : Color.clear, lineWidth: 2)
            }
            .overlay(alignment: .topTrailing) {
                if plays {
                    Image(systemName: "play.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(isColoured ? PocketColor.chordInk : PocketColor.textSecondary)
                        // Right in the corner: any lower and it touched the end of *Minor 2nd*, three to a row.
                        .padding(.top, 4)
                        .padding(.trailing, 5)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken ?? [top, bottom].compactMap { $0 }.joined(separator: " "))
        .accessibilityValue(value)
        .accessibilityHint(plays ? "Plays it" : "")
    }

    /// The wrong one you picked loses its colour, and steps back to grey with a line through it.
    private var isColoured: Bool { colour != nil && mark != .wrongPick }

    private var fill: Color {
        if mark == .wrongPick { return PocketColor.surfaceSubtle }
        if let colour { return colour }
        return mark == .answer ? PocketColor.confirm.opacity(0.18) : PocketColor.surfaceStandard
    }

    private var ink: Color {
        if mark == .wrongPick { return PocketColor.textSecondary }
        if isColoured { return PocketColor.chordInk }
        return mark == .answer ? PocketColor.confirmText : PocketColor.textPrimary
    }

    private var value: String {
        switch mark {
        case .none: ""
        case .answer: "The answer"
        case .wrongPick: "Your pick"
        }
    }
}

/// Answers in a grid, as many to a row as `columns`.
struct QuizChipGrid<Content: View>: View {
    let columns: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: max(1, columns)),
                  spacing: 6, content: content)
    }
}

extension QuizChip.Mark {
    /// How an answer shows once the question is answered: green where it's right, struck where it was
    /// picked and wrong.
    static func of<Value: Equatable>(_ value: Value, answered: Bool, right: Value, picked: Value?) -> Self {
        guard answered else { return .none }
        if value == right { return .answer }
        return value == picked ? .wrongPick : .none
    }
}
