import SwiftUI

// The playing marks (ADR 0227 D5), under the neck. A bend changes the note and vibrato colours it, so
// both live on the note, and once there's a bend, *Pre-bend* and *Release* say how it moves (ADR 0288); a slide
// off is how the note ends (ADR 0420 D4). Hammer-on, pull-off and slide are *Into it* (`+Into`): a join from the
// tap before, or a lead-in inside the note when the two were heard as one. Split out for file length; Name the
// notes, the tab writer and Draw your own all draw them (ADR 0235 D9, 0336 D1).
extension NeckNoteEditor {

    var marksControls: some View {
        let note = ringedNote
        return VStack(alignment: .leading, spacing: 8) {
            if let placedNote { markedLine(placedNote) }
            intoControls
            // Every owner offers them now; Draw your own's since ADR 0336 D6.
            if parts.bends { noteMarks(note) }
        }
    }

    /// The bend's sizes beside their name, and the other marks lined up under the sizes. Where the two don't fit one
    /// row, at the larger text sizes, the sizes go under the name and the rest with them.
    private func noteMarks(_ note: FrettedNote?) -> some View {
        let title = rowTitle("Bend").fixedSize().frame(minWidth: 44, alignment: .leading)
        let sizes = MarkSegments(options: FrettedNote.BendSize.allCases.map { size in
            .init(title: NeckTechniques.bendTitle(size), isOn: note?.bendSize == size, isEnabled: note != nil) {
                mark { $0.changeBend(to: size) }
            }
        })
        // No width of its own: these wrap by themselves, so turning one on can't be what moves the sizes.
        let rest = VStack(alignment: .leading, spacing: 8) {
            if let note, note.bend > 0 { bendShapeRow(note) }
            vibratoAndSlideOff(note)
        }
        .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
        return ViewThatFits(in: .horizontal) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) { title; sizes }
                rest.padding(.leading, 52)
            }
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) { title; sizes }
                rest
            }
        }
    }

    private func vibratoAndSlideOff(_ note: FrettedNote?) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                vibratoButton(note)
                slideOffButton
                if slideOff != nil { slideOffWays }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    vibratoButton(note)
                    slideOffButton
                }
                if slideOff != nil { slideOffWays }
            }
            VStack(alignment: .leading, spacing: 8) {
                vibratoButton(note)
                slideOffButton
                if slideOff != nil { slideOffWays }
            }
        }
    }

    private func vibratoButton(_ note: FrettedNote?) -> some View {
        markToggle("~ Vibrato", isOn: note?.vibrato == true, isEnabled: note != nil) { mark { $0.vibrato.toggle() } }
    }

    // MARK: - Slide off (ADR 0420 D4)

    /// The way the note slides off, a shape's the same on every string.
    private var slideOff: SlideOff? { NeckEditing.slideOff(labels: labels, cursor: cursor) }

    /// *Slide off*, with the mark tab writes, as *~ Vibrato* carries its own. It goes down the neck when it's
    /// turned on, the usual way; *Up* is beside it once it's on. Off while there's no finger to slide.
    private var slideOffButton: some View {
        let canSlide = labels[marked]?.frettedNotes.contains(where: \.canSlideOff) == true
        return markToggle("\(slideOff?.symbol ?? SlideOff.downward.symbol) Slide off", isOn: slideOff != nil,
                          isEnabled: canSlide) { setSlideOff(slideOff == nil ? .downward : nil) }
            .accessibilityLabel("Slide off")
    }

    private var slideOffWays: some View {
        MarkSegments(options: SlideOff.allCases.map { way in
            .init(title: way == .downward ? "Down" : "Up", isOn: slideOff == way, isEnabled: true) { setSlideOff(way) }
        })
        // Two short words are always one row. Left to wrap, they did beside the buttons, which share the width out.
        .fixedSize()
    }

    private func setSlideOff(_ way: SlideOff?) {
        let next = NeckEditing.slideOff(way, labels: labels, cursor: cursor)
        if next != labels { labels = next }
    }

    /// How the bend moves (ADR 0288), under the bend once there is one. Two switches rather than four choices,
    /// because a bend can be both: bent before the pick, then let down.
    private func bendShapeRow(_ note: FrettedNote) -> some View {
        HStack(spacing: 8) {
            markToggle("Pre-bend", isOn: note.preBent, isEnabled: true) { mark { $0.preBent.toggle() } }
            markToggle("Release", isOn: note.releases, isEnabled: true) { mark { $0.releases.toggle() } }
        }
    }

    /// A mark that's on or off, filled while it's on.
    private func markToggle(_ title: String, isOn: Bool, isEnabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.futura(.footnote, weight: isOn ? .bold : nil))
                .padding(.horizontal, 10)
                .frame(minHeight: 32)
                .foregroundStyle(isOn ? PocketColor.background : PocketColor.textPrimary)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isOn ? accent : .clear))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isOn ? .clear : PocketColor.surfaceBorder))
        }
        .buttonStyle(.plainInSheet)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// Which note the marks are on, while the strip has moved past it (ADR 0234 D3): "Note 12 · G7, until
    /// you place 13". Said only then; otherwise the strip's own *Note 12 of 16* says it.
    private func markedLine(_ index: Int) -> some View {
        let placed = Self.fretText(labels[index], openMidi: tuning.openMidi)
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(noun.capitalized) \(index + 1) · \(placed)")
                .font(.futura(.footnote, weight: .bold))
                .monospacedDigit()
            Text("until you place \(active + 1)")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Marks go on \(noun) \(index + 1), \(placed), until you place \(noun) \(active + 1)")
    }

    /// The note bend and vibrato go on: the one note, or a shape's ringed note (0227 D5). After a note is
    /// placed and the strip moves on, that's still the note just placed (ADR 0234 D3).
    private var ringedNote: FrettedNote? { NeckEditing.ringedNote(labels: labels, cursor: cursor) }

    /// Change the marks on the marked note, or on a shape's ringed note.
    private func mark(_ change: (inout FrettedNote) -> Void) {
        let next = NeckEditing.mark(change, labels: labels, cursor: cursor)
        if next != labels { labels = next }
    }
}
