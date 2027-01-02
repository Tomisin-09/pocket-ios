import SwiftUI

/// **One spot on the neck**, drawn: its note name in a dot, styled by where it sits from the note in hand
/// (ADR 0227 D3, 0234 D4). Lifted out of `NeckNoteEditor` for ADR 0254, so *Watch it on the neck* draws the
/// same dots the editor does: the editor wraps each in the button that places a note, and the viewer draws
/// them bare. **A faint name is a map, not a hint:** an empty spot reads the same whatever was heard.
struct NeckSpotDot: View {
    /// The note the spot sounds, spelled for the key (ADR 0123).
    let name: String
    /// Where a placed note sits from the note in hand; `nil` for an empty spot.
    let tier: NeckNeighbours.Tier?
    /// The note number a neighbour carries, 1-based, so the line reads in order where it crosses itself.
    var number: Int?
    /// In a shape, the note bend and vibrato go on.
    var isRinged = false
    /// Faded, while *Into it* waits for a start this spot can't be, or a lit *Higher*, *Same* or *Lower*
    /// says the note can't be here (ADR 0301). Only drawn: a dimmed spot takes a tap like any other.
    var isDimmed = false
    /// A spot of the lick played over the same chord as the note being heard, tinted with the chord's colour
    /// (ADR 0308 D4). Only an `.other` spot takes it.
    var isTinted = false
    /// An empty spot in Draw your own's guide (ADR 0107, 0336 D1): a note of the scale or arpeggio being
    /// traced, or its root. `nil` with the guide off, or for a spot outside it.
    var guide: NeckGuide.Mark?
    /// The guide is on, so a spot outside it recedes.
    var guideIsOn = false
    /// What the spot sits on: the ✕ column's ring, or the guitar neck (ADR 0336 D7), where an empty spot is
    /// no dot, only its name.
    var surface = NeckSpotSurface.grid
    /// Whether an empty spot says its note name: the editors' **Names** switch (D7), and never on *Watch it
    /// on the neck* (ADR 0337 D4). A placed note always does, since it's the answer.
    var showsName = true
    @Environment(\.neckAccent) private var accent

    var body: some View {
        // The open column keeps the grid's faint ring, an open string's *o*, so it reads as somewhere to tap
        // and not as a second column of string names.
        let onNeck = surface == .wood
        let style = tier == nil && guideIsOn ? SpotStyle(guide: guide, accent: accent, onNeck: onNeck)
            : SpotStyle(tier, accent: accent, tinted: isTinted, onNeck: onNeck)
        // On the wood, a dot (a placed note, a guide's) is opaque over the string, and a bare name sits on a
        // patch of wood that hides the string under its letters (`NeckWood.Patch`).
        let isDot = tier != nil || (guideIsOn && guide != nil)
        let nameShows = tier != nil || showsName
        Text(name)
            .font(.futura(size: tier == .current ? 10 : 9, weight: tier == nil ? .regular : .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(nameShows ? style.ink : .clear)
            .background {
                if surface == .wood && !isDot && nameShows {
                    NeckWood.Patch().clipShape(RoundedRectangle(cornerRadius: 3))
                        .padding(.horizontal, -2).padding(.vertical, -1)
                }
            }
            .frame(width: 24, height: 24)
            .background(Circle().fill(style.fill))
            .background {
                if surface == .wood && isDot { NeckWood.Patch().clipShape(Circle()) }
            }
            .overlay(Circle().inset(by: style.ringWidth / 2).stroke(style.ring, lineWidth: style.ringWidth))
            .overlay(Circle().inset(by: -3.5).stroke(isRinged ? accent : .clear, lineWidth: 1.5))
            .overlay(alignment: .topTrailing) {
                if let number, style.numbered { NeighbourNumber(note: number) }
            }
            .opacity(isDimmed ? 0.3 : 1)
            .frame(width: NeckGeometry.cellSize, height: NeckGeometry.cellSize)
            .contentShape(Rectangle())
    }
}

/// Where a spot sits (ADR 0336 D7): off the board, as a string's ✕ in the column pinned beside the names
/// (`grid`, a ringed dot); in the open column left of the nut, off the wood, where it keeps that ring; or on the
/// wood. Every board is a guitar's neck since ADR 0337 D4, *Watch it on the neck*'s included.
enum NeckSpotSurface {
    case grid, open, wood
}

/// **A spot you tap on the neck editor**: a button with no pressed look, whose dot is drawn at once. Under
/// `.plain`, lifting the finger eased the button's label back from its pressed look over 0.47 s, and the note
/// the tap placed was drawn inside that ease, so it faded in over half a second while the strip above it had
/// already moved on: the lag felt in Write a tab, and the same in Name the notes and Draw your own, which share
/// this neck (pocket-517). The dot a tap places is the tap's answer, so nothing in it eases in.
struct NeckSpotButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .transaction { $0.animation = nil }
    }
}

/// How a spot is drawn for its tier. The note being named is solid; the three before are **filled** and
/// the three after **ringed**, both fading with distance, so they differ in shape as well as colour and
/// read with colour filters on; any other placed note is in ink (0227 D3); an empty spot is faint, and on
/// the guitar neck (0336 D7) only its name, on the wood.
private struct SpotStyle {
    let fill: Color
    let ink: Color
    let ring: Color
    let ringWidth: CGFloat
    /// Neighbours carry their note number, so the line reads in order where it crosses itself.
    let numbered: Bool

    private static let fades: [Double] = [0.44, 0.32, 0.2]
    private static let rings: [Double] = [0.95, 0.6, 0.32]
    /// A name the guide isn't tracing: behind its shape, and still there to read and to tap.
    private static let behind = PocketColor.textSecondary.drawn(at: 0.72, increased: 1)

    init(_ tier: NeckNeighbours.Tier?, accent: Color, tinted: Bool = false, onNeck: Bool = false) {
        switch tier {
        case .current?:
            self.init(fill: accent, ink: PocketColor.background, ring: .clear, ringWidth: 1,
                      numbered: false)
        case .before(let steps)?:
            let fade = Self.fades[min(max(steps, 1), 3) - 1]
            self.init(fill: accent.opacity(fade),
                      ink: PocketColor.textPrimary,
                      ring: .clear, ringWidth: 1, numbered: true)
        case .after(let steps)?:
            self.init(fill: .clear, ink: accent,
                      ring: accent.opacity(Self.rings[min(max(steps, 1), 3) - 1]), ringWidth: 2,
                      numbered: true)
        case .other?:
            self.init(fill: tinted ? accent.opacity(0.4) : PocketColor.textPrimary.opacity(0.18),
                      ink: PocketColor.textPrimary, ring: .clear, ringWidth: 1, numbered: false)
        case nil where onNeck:
            self.init(fill: .clear, ink: PocketColor.textSecondary, ring: .clear, ringWidth: 1, numbered: false)
        case nil:
            self.init(fill: PocketColor.surfaceSubtle.opacity(0.5), ink: PocketColor.textSecondary,
                      ring: PocketColor.surfaceBorder, ringWidth: 1, numbered: false)
        }
    }

    /// An empty spot with the guide on: its notes tinted, its root ringed in the running board's root amber
    /// (`FretboardGrid.rootRing`), and every other spot fading back, since the shape is what's traced.
    init(guide: NeckGuide.Mark?, accent: Color, onNeck: Bool = false) {
        switch guide {
        case .root?:
            self.init(fill: PocketColor.marker.opacity(0.4), ink: PocketColor.textPrimary, ring: PocketColor.markerText,
                      ringWidth: 1.5, numbered: false)
        case .tone?:
            self.init(fill: accent.opacity(0.16), ink: PocketColor.textPrimary, ring: .clear,
                      ringWidth: 1, numbered: false)
        case nil where onNeck:
            self.init(fill: .clear, ink: Self.behind, ring: .clear, ringWidth: 1,
                      numbered: false)
        case nil:
            self.init(fill: PocketColor.surfaceSubtle.opacity(0.18), ink: Self.behind,
                      ring: PocketColor.surfaceBorder.opacity(0.5), ringWidth: 1, numbered: false)
        }
    }

    private init(fill: Color, ink: Color, ring: Color, ringWidth: CGFloat, numbered: Bool) {
        self.fill = fill
        self.ink = ink
        self.ring = ring
        self.ringWidth = ringWidth
        self.numbered = numbered
    }
}

/// A neighbour's note number, tucked on its top right corner.
private struct NeighbourNumber: View {
    let note: Int
    @Environment(\.neckAccent) private var accent

    var body: some View {
        Text("\(note)")
            .font(.futura(size: 8, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(accent)
            .padding(.horizontal, 3)
            .frame(minWidth: 14, minHeight: 13)
            .background(Capsule().fill(PocketColor.background))
            .overlay(Capsule().stroke(accent, lineWidth: 1))
            .offset(x: 6, y: -5)
            .accessibilityHidden(true)
    }
}
