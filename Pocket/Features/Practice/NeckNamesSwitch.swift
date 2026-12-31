import SwiftUI

/// The **Names** switch, read and written (ADR 0336 D7): hands `content` a binding to it under the key the
/// editor speaking with `voice` keeps it (`AppSettings.neckShowsNamesKey`), so the editor itself keeps no
/// state and the three owners pass nothing new.
struct NeckNamesSetting<Content: View>: View {
    @AppStorage private var showsNames: Bool
    private let content: (Binding<Bool>) -> Content

    init(voice: NeckEditorVoice, @ViewBuilder content: @escaping (Binding<Bool>) -> Content) {
        _showsNames = AppStorage(wrappedValue: AppSettings.neckShowsNamesDefault,
                                 AppSettings.neckShowsNamesKey(for: voice))
        self.content = content
    }

    var body: some View { content($showsNames) }
}

/// The pill at the right of the instrument row (ADR 0336 D7): *Names on*, filled, or *Names off*, outlined.
/// It says its state in words as well as by its fill, so it reads with colour filters on.
struct NeckNamesPill: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            // Never wrapped or cut: a long guide beside it in Draw your own (ADR 0337 D2) is what gives way.
            Text(isOn ? "Names on" : "Names off")
                .font(.futura(.caption, weight: .semibold))
                .fixedSize()
                .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .frame(minHeight: 32)
                .background(Capsule().fill(isOn ? PocketColor.surfaceEmphasis : .clear))
                .overlay(Capsule().stroke(isOn ? .clear : PocketColor.surfaceBorder, lineWidth: 1))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Note names")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        // Voice Control says what's on the pill.
        .accessibilityInputLabels(["Names", isOn ? "Names on" : "Names off", "Note names"])
        .accessibilityHint("Shows or hides the name on every empty spot of the neck.")
        .accessibilityIdentifier("neck.names")
    }
}
