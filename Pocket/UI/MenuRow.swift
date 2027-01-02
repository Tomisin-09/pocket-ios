import SwiftUI

/// **A menu in a form's row** (ADR 0440 D7): iOS's own, with its name at one end and what's chosen at the other. At the
/// accessibility text sizes iOS keeps the two to that one line and cuts what's chosen, *N…t* for *Not set*, so there it's written
/// under the name, on as many lines as it takes.
struct MenuRow<Value: Hashable, Choices: View>: View {
    private let title: String
    /// What's chosen, in the words its own row of the menu has.
    private let chosen: String
    @Binding private var selection: Value
    private let choices: Choices
    @Environment(\.dynamicTypeSize) private var textSize

    init(_ title: String, chosen: String, selection: Binding<Value>, @ViewBuilder choices: () -> Choices) {
        self.title = title
        self.chosen = chosen
        _selection = selection
        self.choices = choices()
    }

    var body: some View {
        if textSize.isAccessibilitySize {
            Menu {
                // A style given to the row is for the row: a menu in this menu would be one more tap.
                picker.pickerStyle(.inline)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    RowTitle(title, symbol: nil).foregroundStyle(PocketColor.textPrimary)
                    RowTitle(chosen, symbol: "chevron.up.chevron.down").foregroundStyle(PocketColor.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityLabel(title)
            .accessibilityValue(chosen)
        } else {
            picker
        }
    }

    private var picker: some View {
        Picker(title, selection: $selection) { choices }
    }
}
