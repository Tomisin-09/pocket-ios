import SwiftUI

/// How Home draws its tiles, which is settled by the room their names have (ADR 0440 D7).
enum HomeTileStyle {
    /// Two to a row, the symbol over the name.
    case pairs
    /// Six to a row, on an iPad with room for the sidebar (ADR 0382 D3), about 100 pt each. Their names go one text step
    /// down with less space either side, or *Metronome* breaks in the middle.
    case sixAcross
    /// One to a row, the symbol beside the name.
    case rows
    /// One to a row and no symbol, for the largest text on a small iPhone.
    case rowsOfNames

    var isOneToARow: Bool { self == .rows || self == .rowsOfNames }
}

/// The map in the first of those that no name is broken by. **All of it goes together**: one section in a column beside two
/// in pairs would look like a mistake.
struct HomeTilesThatFit<Map: View>: View {
    /// On an iPad the three sections share one row, at the text sizes their names fit it at (`HomeView.homeMap`).
    var sixAcross = false
    @ViewBuilder let map: Map

    var body: some View {
        if sixAcross {
            map.environment(\.homeTileStyle, .sixAcross)
        } else {
            ViewThatFits(in: .horizontal) {
                map.environment(\.homeTileStyle, .pairs)
                map.environment(\.homeTileStyle, .rows)
                map.environment(\.homeTileStyle, .rowsOfNames)
            }
        }
    }
}

/// A section's two tiles: side by side and even, or one over the other.
/// A `HomeSection` holds exactly one of these today; it is a row rather than a `LazyVGrid` because
/// six destinations in three named pairs is a layout, not a collection.
struct HomeTileRow<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.homeTileStyle) private var style

    var body: some View {
        if style.isOneToARow {
            VStack(spacing: 10) { content }
        } else {
            EvenRow(spacing: 10) { content }
        }
    }
}

/// One home **map tile** (ADR 0197) — the shared chrome behind the six destinations: an accent glyph
/// in a washed circle over a centred title, on a washed rounded card, two to a row. Or one to a row, the
/// glyph beside the title, where large text needs the width (`HomeTileStyle`).
///
/// It replaces `HomeNavCard`, the full-width strip the same six rode on until Home stopped fitting
/// on a screen. The strip carried a subtitle and a chevron; the tile carries neither, and that is
/// the trade ADR 0197 makes deliberately — six lines of description that were true on day one and
/// re-read every day since, exchanged for the height they occupied. A hue and a glyph are a **map**,
/// learned once; a sentence is prose, read again each time.
///
/// **The accessibility label does not move with the subtitle.** ADR 0102 §1 makes the labels the
/// UI-test contract, and five suites plus the shoot harness match on them; more to the point, a
/// control that has stopped *showing* its description has not stopped *having* one, and VoiceOver is
/// where the description still belongs. So the owning `NavigationLink`/`Button` in `HomeView+Map`
/// keeps its label byte-for-byte, and this view carries no label of its own.
struct HomeTile: View {
    let icon: String
    let title: String
    let tint: Color
    let cardWash: Color
    let circleWash: Color
    /// One line under the title, drawn on the **Song library** tile alone and only while the library
    /// is empty (`HomeView.librarySubtitle`). The map states no descriptions — but a fresh install
    /// has no songs, and the strip's count line was the only thing on Home that said so. Losing the
    /// nudge with the subtitles would have been a silent regression in the one state that needs it,
    /// so the exception is the instruction, not the description: it goes as soon as it is followed.
    var caption: String?
    /// Whether the door opens onto the plan's wall (ADR 0256 D3: locked, not hidden). A corner lock
    /// rather than a changed glyph or a dimmed tile, so the map reads the same either way.
    var locked = false
    @Environment(\.homeTileStyle) private var style

    init(icon: String, title: String, tint: Color, cardWash: Color, circleWash: Color,
         caption: String? = nil, locked: Bool = false) {
        self.icon = icon
        self.title = title
        self.tint = tint
        self.cardWash = cardWash
        self.circleWash = circleWash
        self.caption = caption
        self.locked = locked
    }

    /// One of Home's destinations, in the look the sidebar draws it in too (`HomeDoor`).
    init(door: HomeDoor, caption: String? = nil, locked: Bool = false) {
        self.init(icon: door.icon, title: door.title, tint: door.tint, cardWash: door.cardWash,
                  circleWash: door.circleWash, caption: caption, locked: locked)
    }

    var body: some View {
        if style.isOneToARow { row } else { square }
    }

    /// The symbol over the name.
    private var square: some View {
        VStack(spacing: 8) {
            symbol
            words(alignment: .center)
        }
        // As tall as the tile beside it (`EvenRow`), so a name that wraps, or the *Song library* caption, lifts both rather
        // than leaving a step between them.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, style == .sixAcross ? 4 : 10)
        .background(card)
        .overlay(alignment: .topTrailing) {
            if locked { PlanLockBadge().padding(10) }
        }
    }

    /// The symbol beside it, with the width for a long word in large text.
    private var row: some View {
        HStack(spacing: 14) {
            if style == .rows { symbol }
            words(alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            if locked { PlanLockBadge() }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(card)
    }

    private var card: some View { RoundedRectangle(cornerRadius: 16).fill(cardWash) }

    private var symbol: some View {
        Image(systemName: icon)
            .font(.futura(.title2))
            .foregroundStyle(tint)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
            .frame(width: 44, height: 44)
            .background(Circle().fill(circleWash))
    }

    private func words(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            WholeWords(title)
                .font(.futura(style == .sixAcross ? .footnote : .subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            if let caption {
                WholeWords(caption)
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
    }
}

private struct HomeTileStyleKey: EnvironmentKey {
    static let defaultValue = HomeTileStyle.pairs
}

extension EnvironmentValues {
    var homeTileStyle: HomeTileStyle {
        get { self[HomeTileStyleKey.self] }
        set { self[HomeTileStyleKey.self] = newValue }
    }
}
