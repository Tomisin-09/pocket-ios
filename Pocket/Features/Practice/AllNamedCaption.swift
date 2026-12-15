import SwiftUI

/// ADR 0373's line, drawn one way wherever it shows: *3 to name*, or ✓ **All 11 named** · *3 not on the neck
/// yet*. Name the notes' strip shows it beside *Note 5 of 11*, and the Transcribe card under the piece once
/// every note is named (ADR 0374 D3). The green is only ever words, in `PocketColor.confirmText`, which holds
/// 4.5 : 1 in both appearances. The words are `AllNamed`'s.
struct AllNamedCaption: View {
    let caption: AllNamed.Caption
    var font: Font = .futura(.caption)

    var body: some View {
        text
            .font(font)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(caption.text)
    }

    private var text: Text {
        guard caption.isAllNamed else {
            return Text(caption.lead).foregroundStyle(PocketColor.textSecondary)
        }
        let named = Text("\(Image(systemName: "checkmark.circle.fill")) \(Text(caption.lead).bold())")
            .foregroundStyle(PocketColor.confirmText)
        let rest = caption.rest.map { Text(" · \($0)").foregroundStyle(PocketColor.textSecondary) } ?? Text("")
        return Text("\(named)\(rest)")
    }
}
