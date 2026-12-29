import SwiftUI

/// The **Root to root** switch (ADR 0421), over Octaves in a scale's and an arpeggio's **Advanced**: from the shape's lowest
/// root to its highest, or over the whole shape. The line under it says which notes the run goes between, so what
/// turning it on or off does is there to read. A bass box runs root to root already, so it has no switch.
struct RootToRootRow: View {
    @Binding var isOn: Bool
    let line: String
    var tint: Color = PocketColor.practice

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle("Root to root", isOn: $isOn)
                .font(.futura(.subheadline, weight: .semibold))
                .tint(tint)
            Text(line)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("editor.rootToRootLine")
        }
    }
}
