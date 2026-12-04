import SwiftUI

/// **↶ or ↷**, drawn as a small bordered button: the tab writer's (ADR 0235), shared since ADR 0337 D3 so
/// Draw your own's are the same size and as easy to hit, rather than the bare glyphs they were. The tint is
/// the surrounding one. Name the notes keeps its own, smaller pair, which sits on the neck's top row.
struct EditHistoryButton: View {
    let symbol: String
    let label: String
    let enabled: Bool
    let action: () -> Void

    static func undo(enabled: Bool, action: @escaping () -> Void) -> Self {
        Self(symbol: "arrow.uturn.backward", label: "Undo", enabled: enabled, action: action)
    }

    static func redo(enabled: Bool, action: @escaping () -> Void) -> Self {
        Self(symbol: "arrow.uturn.forward", label: "Redo", enabled: enabled, action: action)
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .frame(minWidth: 24, minHeight: 24)
        }
        .buttonStyle(.bordered)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}
