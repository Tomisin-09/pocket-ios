import SwiftUI

/// **Length** (ADR 0341 D1, D9): the length of the note in hand, what it acts on, *All notes*, and the four
/// lengths. Draw your own's and the tab writer's, so the two can't drift; Draw your own adds a line under it
/// saying what its tempo is counted in.
struct NoteLengthControl: View {
    /// The length shown, the picked slot's or the one in hand, in twelfths of a beat.
    @Binding var twelfths: Int
    /// What it acts on: *of note 4, and the next you place*.
    let caption: String
    let canApplyToAll: Bool
    let applyToAll: () -> Void
    /// A line under the lengths, if the editor has one to say.
    var footnote: String?
    /// The identifiers' prefix: `drill` or `tab`.
    let prefix: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Length")
                    .font(.futura(.subheadline, weight: .semibold))
                Text(caption)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 8)
                Button("All notes", action: applyToAll)
                    .font(.futura(.subheadline, weight: .semibold))
                    .buttonStyle(.borderless)
                    .tint(tint)
                    .disabled(!canApplyToAll)
                    .accessibilityHint("Gives every note and rest this length")
                    .accessibilityIdentifier("\(prefix).allLengths")
            }
            Picker("Note length", selection: $twelfths) {
                ForEach(NoteLength.allCases) { length in
                    Text("\(length.glyph) \(length.label)").tag(length.twelfths)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Note length")
            if let footnote {
                Text(footnote)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityIdentifier("\(prefix).rate")
            }
        }
    }

    /// What *Length* acts on: the picked note or rest and the next, or the next alone.
    static func caption(selected: Int?, isRest: Bool) -> String {
        guard let note = selected else { return "of the next note you place" }
        return "of \(isRest ? "rest" : "note") \(note + 1), and the next you place"
    }
}
