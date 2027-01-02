import SwiftUI

/// **Up and down, on a row that can change places** in a list where nothing can be dragged (the chords of a progression).
/// One is over the other, so each has half the row to touch and 44 points across (ADR 0440 D8): they were 26 by 16.
/// `.borderless`, because in a `Form`'s row a tap would otherwise press every button it holds.
struct MoveArrows: View {
    /// What moves, for VoiceOver and Voice Control: *Move G7 up*.
    let name: String
    let canMoveUp: Bool
    let canMoveDown: Bool
    /// `-1` is up and `1` is down.
    let move: (Int) -> Void

    var body: some View {
        VStack(spacing: 2) {
            arrow("chevron.up", "Move \(name) up", by: -1, isOn: canMoveUp)
            arrow("chevron.down", "Move \(name) down", by: 1, isOn: canMoveDown)
        }
    }

    private func arrow(_ symbol: String, _ label: String, by offset: Int, isOn: Bool) -> some View {
        Button { move(offset) } label: {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its frame doesn't grow
                .frame(width: 26, height: 18)
                .contentShape([.interaction, .accessibility], HalfARow(isUpper: offset < 0))
        }
        .buttonStyle(.borderless)
        .disabled(!isOn)
        .symbolButton(label, symbol)
    }
}

/// Where one of the two arrows is touched: 44 points across, and from the middle of the pair out to the row's own edge.
struct HalfARow: Shape {
    var isUpper: Bool
    var least = CGSize(width: 44, height: 28)

    func path(in rect: CGRect) -> Path {
        let extra = max(0, least.height - rect.height - 1)
        let width = max(rect.width, least.width)
        return Path(CGRect(x: rect.midX - width / 2, y: isUpper ? rect.minY - extra : rect.minY - 1,
                           width: width, height: rect.height + extra + 1))
    }
}
