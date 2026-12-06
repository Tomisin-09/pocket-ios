import SwiftUI

/// **The guide's sheet** (ADR 0337 D2): Draw your own's key and scale, picked together. The twelve keys are a
/// row of chips, as the chord picker's roots are (ADR 0297), and the scales (or arpeggios) are a list under
/// them, *Off* first (`OptionListSection`). Each choice marks the neck as it's made, so the sheet only closes
/// when *Done* is tapped; a key picked while the guide is off is the key the next scale opens in.
struct NeckGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var scale: ScaleReference?
    @Binding var root: Int
    /// The scales, or the arpeggio chord-tone shapes, as the editor's `guideCatalog`.
    let catalog: [ScaleReference]
    let spelling: NoteSpelling
    var tint: Color = PocketColor.practice

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    keyRow
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: {
                    Text("Key")
                }
                OptionListSection(
                    header: ScaleReference.isArpeggios(catalog) ? "Arpeggio" : "Scale",
                    footer: "Its notes are marked across the neck for you to trace, the root ringed. Nothing "
                        + "snaps: you still tap each note.",
                    options: [PickerItem(value: nil, title: "Off")]
                        + catalog.map { PickerItem(value: $0.name, title: $0.name) },
                    selection: Binding(get: { scale?.name },
                                       set: { name in scale = catalog.first { $0.name == name } }),
                    tint: tint)
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.futura(.body, weight: .bold))
                        .tint(tint)
                        .accessibilityIdentifier("guide.done")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Twelve don't fit across a phone, so the row scrolls and opens on the key in use.
    private var keyRow: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0..<12, id: \.self) { keyChip($0) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .onAppear { proxy.scrollTo(Self.keyChipID(root), anchor: .center) }
        }
    }

    /// A string id, never the bare pitch class: an `Int` would collide with the `ForEach`'s own ids.
    nonisolated static func keyChipID(_ pitchClass: Int) -> String { "guide.key.\(pitchClass)" }

    private func keyChip(_ pitchClass: Int) -> some View {
        let name = spelling.name(pitchClass: pitchClass)
        let isSelected = root == pitchClass
        return Button {
            root = pitchClass
            haptic(.light)
        } label: {
            Text(name)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(isSelected ? PocketColor.background : PocketColor.textPrimary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(Capsule().fill(isSelected ? tint : PocketColor.surfaceStandard))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .id(Self.keyChipID(pitchClass))
        // "Key A", not "A": a bare letter is also a string name on the neck behind the sheet.
        .accessibilityLabel("Key \(name)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier(Self.keyChipID(pitchClass))
    }
}
