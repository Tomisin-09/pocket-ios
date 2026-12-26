import SwiftUI

/// A run editor's **menu**: the value chosen, and the small arrows that say it opens (ADR 0414 D4). Every menu in
/// *Edit shape* is one of these: Scale, Arpeggio, Root, Layout, Sequence, Rhythm, Repeats, and the Triads editor's
/// Progression and Climb in.
///
/// A `Menu` round a `Picker`, rather than a `.menu` picker, which draws its own label: in the system's face, a size up
/// from Futura's, whatever font it's given. Half the rows had one and half the other, so *Box* and *C* stood larger
/// than *Quarters* under them.
struct EditorMenu<Choices: View>: View {
    /// The value chosen, as the row shows it.
    let value: String
    var tint: Color = PocketColor.practice
    /// A name the player wrote, which can be any length: cut to the row's room, on one line.
    var isAnyLength = false
    /// What it opens: a `Picker`, or buttons.
    @ViewBuilder let choices: Choices
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Whether the value keeps the width it needs, however little it's offered. A row's `Spacer` is offered half the
    /// room, and a value given less than it needs gives up its letters: the Triads editor's Key read as two arrows
    /// and no *C*. At the accessibility sizes the menu has the row to itself (`LabeledControlRow`), and a long value
    /// wraps in it.
    private var keepsItsWidth: Bool { !isAnyLength && !typeSize.isAccessibilitySize }

    var body: some View {
        Menu {
            choices
        } label: {
            HStack(spacing: 4) {
                Text(value)
                    .lineLimit(isAnyLength ? 1 : nil)
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
            }
            .font(.futura(.subheadline))
            .foregroundStyle(tint)
            .fixedSize(horizontal: keepsItsWidth, vertical: false)
        }
        .fixedSize(horizontal: keepsItsWidth, vertical: false)
    }
}

/// A menu's choices in groups, each under its heading, with the one chosen ticked (ADR 0328 D8). Switches rather than a
/// `Picker` with sections in it: inside a `Menu` a picker leaves out its sections' headings and the lines between them,
/// and nineteen scales read as one long list.
struct EditorMenuGroups<Item: Hashable & Sendable>: View {
    let groups: [PickerSection<Item>]
    @Binding var choice: Item
    let name: (Item) -> String

    var body: some View {
        ForEach(groups) { group in
            Section(group.title) {
                ForEach(group.items, id: \.self) { item in
                    Toggle(name(item), isOn: Binding(get: { choice == item }, set: { _ in choice = item }))
                }
            }
        }
    }
}

#Preview("Editor menus") {
    struct Harness: View {
        @State private var scale = ScaleRun(scale: .naturalMinor, rootPitchClass: 9)
        @State private var arpeggio = ArpeggioRun.aMinorSeventh
        var body: some View {
            Form {
                Section("Scale") { ScaleRunEditor(run: $scale) }
                Section("Arpeggio") { ArpeggioRunEditor(run: $arpeggio) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}
