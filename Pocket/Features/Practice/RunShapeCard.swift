import SwiftUI

/// The card a drill's shape stands in before a run: its name, **Edit shape** where the shape can be edited, and
/// the shape. The header carries the edit action so it sits with the board rather than taking a full-width button
/// under it (ADR 0077): it's passed on an exercise's own screen, and `nil` in a routine, where an exercise is
/// tempo-only.
///
/// In two panes on an iPad the card is larger, and stays while the run plays (`RunShapeCardFrame`).
struct TemplatePreviewCard<Content: View>: View {
    let title: String
    var editShape: (() -> Void)?
    @ViewBuilder let content: Content
    @Environment(\.runShapeSize) private var size

    var body: some View {
        VStack(spacing: size.isInPanes ? RunShapeCardStyle.titleSpacing : 8) {
            ShapeCardTitle(title: title, editShape: editShape)
            content
        }
        .padding(size.isInPanes ? RunPanes.cardPadding : 14)
        .background(RoundedRectangle(cornerRadius: size.isInPanes ? RunShapeCardStyle.radius : 14)
            .fill(PocketColor.surfaceSubtle))
    }
}

/// The two-pane card's measurements, for set up and playing alike. `RunPanes.cardTitle` is the title's row and the
/// gap under it.
enum RunShapeCardStyle {
    static let radius: CGFloat = 20
    static let titleRow: CGFloat = 20
    static let titleSpacing = RunPanes.cardTitle - titleRow
}

/// The card's name, and **Edit shape** beside it.
private struct ShapeCardTitle: View {
    let title: String
    var editShape: (() -> Void)?
    @Environment(\.runShapeSize) private var size

    /// A step up in two panes, which is read from further away.
    private var font: Font { .futura(size.isInPanes ? .footnote : .caption, weight: .semibold) }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(font)
                .foregroundStyle(PocketColor.textSecondary)
            Spacer(minLength: 8)
            if let editShape {
                Button {
                    editShape()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                        Text("Edit shape")
                    }
                    .font(font)
                    .foregroundStyle(PocketColor.practice)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit the shape of this exercise")
            }
        }
        .frame(minHeight: size.isInPanes ? RunShapeCardStyle.titleRow : nil)
    }
}

/// The card round a drill's shape **while it plays**, in two panes on an iPad (ADR 0382 D4): the set-up card, with
/// the same height in the same place, so Start changes only what the shape does. On a phone it draws nothing, and
/// the shape stands on the screen as it always has.
///
/// The shape itself is never rebuilt when the panes come or go, only what's round it. A shape counts its walk from
/// where it first appeared (`FretboardView`'s origin), so a new one in the middle of a run would start again.
struct RunShapeCardFrame: ViewModifier {
    let engine: StandaloneMetronomeEngine
    /// The shape's name, or `nil` for a drill without one: the beat dots take no card.
    let title: String?
    /// The set-up card has a line under its board saying how fast the preview walks. Playing, its place is kept.
    var keepsNote = false
    /// The band's chord card over this one says what plays, so this one has no name (`RunPanes.chordCard`).
    var isUnderChordCard = false
    @Environment(\.runShapeSize) private var size

    private var isCard: Bool { size.isInPanes && title != nil }

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            if isCard, let title, !isUnderChordCard {
                ShapeCardTitle(title: title).padding(.bottom, RunShapeCardStyle.titleSpacing)
            }
            content
            if isCard, keepsNote, !isUnderChordCard {
                FretboardDrillPreview.paceLine(bpm: FretboardDrillPreview.previewBPM, isInPanes: true)
                    .padding(.top, FretboardDrillPreview.paceSpacing)
                    .hidden()
            }
        }
        .padding(isCard ? RunPanes.cardPadding : 0)
        .background {
            if isCard { RoundedRectangle(cornerRadius: RunShapeCardStyle.radius).fill(PocketColor.surfaceSubtle) }
        }
        // The tempo-change warning goes round the card: round the shape inside it, it would read as a second box.
        .overlay {
            if isCard { TempoWarningEdge(engine: engine, cornerRadius: RunShapeCardStyle.radius) }
        }
    }
}

extension Exercise {
    /// What the shape card calls this exercise's shape, or `nil` for one that plays on the beat dots.
    var shapeTitle: String? {
        switch kind {
        case .fretboard: fretboardContent == nil ? nil : "Fretboard"   // asked often, so without working out its steps
        case .strumming: strumPattern == nil ? nil : "Strum pattern"
        case .chords: chordProgression == nil ? nil : "Chord progression"
        case .strumChords: strumChordSheet == nil ? nil : "Strum & chords"
        default: nil
        }
    }
}
