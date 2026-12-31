import SwiftUI

/// The card a drill's shape stands in before a run: its name, **Hear** and **Edit shape**, and the shape. The header
/// carries both so they sit with the board rather than taking a full-width button under it (ADR 0077). Edit shape is
/// passed on an exercise's own screen, and `nil` in a routine, where an exercise is tempo-only. Hear is passed in both
/// (ADR 0414 D3), and `nil` where a drill is only looked at.
///
/// In two panes on an iPad the card is larger, and stays while the run plays (`RunShapeCardFrame`).
struct TemplatePreviewCard<Content: View>: View {
    let title: String
    var editShape: (() -> Void)?
    var hear: ShapeCardHear?
    @ViewBuilder let content: Content
    @Environment(\.runShapeSize) private var size

    var body: some View {
        VStack(spacing: size.isInPanes ? RunShapeCardStyle.titleSpacing : 8) {
            ShapeCardTitle(title: title, editShape: editShape, hear: hear)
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

/// What a card's **Hear** plays (ADR 0414 D3): one pass of a drill, or a progression's chords in turn.
struct ShapeCardHear {
    let player: HearPlayer
    /// What it plays, for VoiceOver, after *Hear*: "the run", "the chords".
    let what: String
    let hint: String
    var isEnabled = true
    /// Tap to play, tap to stop.
    let toggle: @MainActor () -> Void
}

/// The card's name, and **Hear** and **Edit shape** beside it. Where they don't fit on one line, at the largest text
/// sizes, the buttons go under the name, and under each other: beside it, all three broke in the middle of a word.
private struct ShapeCardTitle: View {
    let title: String
    var editShape: (() -> Void)?
    var hear: ShapeCardHear?
    @Environment(\.runShapeSize) private var size

    /// A step up in two panes, which is read from further away.
    private var font: Font { .futura(size.isInPanes ? .footnote : .caption, weight: .semibold) }

    var body: some View {
        Group {
            if hear == nil, editShape == nil {
                name.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                LabeledControlRow(spacing: 8, stacksWhenTight: true) {
                    name
                } control: {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) { buttons }
                        VStack(alignment: .leading, spacing: 8) { buttons }
                    }
                }
            }
        }
        .frame(minHeight: size.isInPanes ? RunShapeCardStyle.titleRow : nil)
    }

    private var name: some View {
        Text(title)
            .font(font)
            .foregroundStyle(PocketColor.textSecondary)
    }

    @ViewBuilder private var buttons: some View {
        if let hear {
            let isPlaying = hear.player.isPlaying
            button(isPlaying ? "Stop" : "Hear", icon: isPlaying ? "stop.fill" : "speaker.wave.2.fill",
                   action: hear.toggle)
                .disabled(!hear.isEnabled)
                .opacity(hear.isEnabled ? 1 : 0.35)
                .accessibilityLabel(isPlaying ? "Stop" : "Hear \(hear.what)")
                .accessibilityHint(isPlaying ? "Stops \(hear.what)" : hear.hint)
                // Edit shape's sheet leaves this screen in the accessibility tree, with a Hear of its own over it.
                .accessibilityIdentifier("shapeCard.hear")
        }
        if let editShape {
            button("Edit shape", icon: "slider.horizontal.3") { editShape() }
                .accessibilityLabel("Edit the shape of this exercise")
        }
    }

    /// One look for both, and more to tap than the words: they're as small as the card's name.
    private func button(_ words: String, icon: String, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(words)
            }
            .font(font)
            .foregroundStyle(PocketColor.practice)
            .contentShape(Rectangle().inset(by: -8))
        }
        .buttonStyle(.plainInSheet)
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
