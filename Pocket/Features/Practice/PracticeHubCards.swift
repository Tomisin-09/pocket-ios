import SwiftUI

/// The pieces the **Practice hub's shelves** are built from (ADR 0257): a shelf's header, the tile a
/// category or a song is drawn as, the dashed tile that makes a new thing, and a routine
/// card. Each is a plain view taking plain values, so `PracticeView` decides *what* is on a shelf and
/// these decide only how one thing looks.

/// A shelf's title and its **All N ›** link to the whole library.
///
/// The link keeps the accessibility label the hub's old row had — `Routines, 11` — because the UI
/// tests and the manual's shoot find each library by it (D8), and because it says what opens.
struct ShelfHeader<Destination: View>: View {
    let title: String
    /// What the link reads: `All 11`, or `All` when there is nothing to count. Every shelf has one,
    /// so the library behind it is reachable even before the shelf has anything on it.
    let linkText: String
    let linkAccessibilityLabel: String
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        LineEnds(alignment: .firstTextBaseline) {
            Text(title)
                .font(.futura(.title3, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
        } trailing: {
            NavigationLink(destination: destination) {
                Text("\(linkText) ›")
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.practice)
                    // A 44 pt target on a one-line link (design-brief: touch targets).
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(linkAccessibilityLabel)
            .accessibilityInputLabels([linkText, linkAccessibilityLabel])   // Voice Control takes what's written
        }
        .padding(.horizontal, 16)
    }
}

/// One tile on the Exercises or Loops shelf: a glyph in its wash, a name, and a count.
struct ShelfTile: View {
    let icon: String
    let tint: Color
    let wash: Color
    let title: String
    let caption: String
    /// A category's tile is as wide as its name. A song's name can be any length, so its tile keeps the one width and the name
    /// ends in *…*: until large text, where there's a column of them.
    var fitsItsName = false
    private let shelf = ShelfShape()

    var body: some View {
        let width = shelf.width(PracticeHubMetrics.tileWidth)
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(tint)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                .frame(width: 34, height: 34)
                .background(Circle().fill(wash))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimitUntilLarge(1)
                Text(caption)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimitUntilLarge(1)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(minWidth: width, maxWidth: shelf.isColumn || fitsItsName ? .infinity : width,
               minHeight: PracticeHubMetrics.tileHeight, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

/// The dashed tile at the end of a shelf that makes a new thing: **New routine**, **New exercise**.
struct DashedNewTile: View {
    let title: String
    var width: CGFloat = PracticeHubMetrics.tileWidth
    var stacked = false
    private let shelf = ShelfShape()

    var body: some View {
        Group {
            if stacked && !shelf.isColumn {
                VStack(spacing: 8) { glyph; label }
            } else {
                HStack(spacing: 10) { glyph.frame(width: 34); label; Spacer(minLength: 0) }
            }
        }
        .padding(12)
        .frame(minWidth: shelf.width(width), maxWidth: shelf.isColumn || !stacked ? .infinity : shelf.width(width),
               minHeight: PracticeHubMetrics.tileHeight, maxHeight: shelf.isColumn ? nil : .infinity)
        .foregroundStyle(PocketColor.practice)
        .background(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(PocketColor.practice.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var glyph: some View {
        Image(systemName: "plus").font(.futura(.title3, weight: .semibold))
    }

    private var label: some View {
        Text(title).font(.futura(.subheadline))
    }
}

/// A routine on the Routines shelf (D3): a ▶ that starts it, and a body that opens it.
///
/// **Two sibling controls, never one inside the other.** The ▶ is a plain button and the body a
/// navigation link, side by side in one card, the shape the Routines library row already has.
struct RoutineShelfCard<Destination: View>: View {
    let name: String
    let isFavorite: Bool
    /// "4 blocks · 2 rests · ~8 min".
    let summary: String
    let line: PracticeHubShelves.RoutineCardLine
    let onPlay: () -> Void
    @ViewBuilder let destination: () -> Destination
    private let shelf = ShelfShape()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button(action: onPlay) {
                    Image(systemName: "play.circle.fill")
                        .font(.futura(.largeTitle))
                        .foregroundStyle(PocketColor.practice)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.leading, -6)
                .accessibilityLabel("Play \(name)")
                Spacer()
                if isFavorite {
                    Image(systemName: "star.fill")
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.practice)
                        .accessibilityLabel("Favourite")
                }
            }
            NavigationLink(destination: destination) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                        .lineLimitUntilLarge(1)
                    Text.saying(summary)
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.practice)
                        .lineLimitUntilLarge(1)
                    thirdLine
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens this routine")
        }
        .padding(EdgeInsets(top: 10, leading: 14, bottom: 14, trailing: 14))
        .frame(width: shelf.width(PracticeHubMetrics.routineCardWidth), alignment: .topLeading)
        .frame(maxWidth: shelf.isColumn ? .infinity : nil, maxHeight: shelf.isColumn ? nil : .infinity,
               alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
    }

    @ViewBuilder private var thirdLine: some View {
        switch line {
        case .nextReminder(let date):
            Label(PracticeReminderPlan.nextText(date), systemImage: "bell")
                .labelStyle(CompactLabelStyle())
        case .practised(let times, let last):
            if let text = PracticeHubShelves.historyLine(sessions: times, last: last) {
                Text(text).modifier(CardCaption())
            }
        case .nothing:
            EmptyView()
        }
    }
}

/// The grey third line of a routine card.
private struct CardCaption: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
            .lineLimitUntilLarge(1)
    }
}

/// A small glyph beside a caption, tighter than the system label.
private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon
            configuration.title
        }
        .modifier(CardCaption())
    }
}

/// **How a shelf is laid out** (ADR 0440 D7). Its things stand side by side to be swiped through, and get wider as the text
/// grows, so *Chords & Strum* is whole. On a phone at the accessibility text sizes one of them would be wider than the screen:
/// there they stand down the page, each as wide as it, with the lines their words need.
struct ShelfShape: DynamicProperty {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// What 100 points come to at this text size.
    @ScaledMetric(relativeTo: .subheadline) private var hundred = 100.0

    var isColumn: Bool { textSize.isAccessibilitySize && sizeClass != .regular }

    /// A width drawn for the ordinary text size, at this one. Nothing in a column, where a thing is as wide as the page.
    func width(_ drawn: CGFloat) -> CGFloat? { isColumn ? nil : drawn * max(1, hundred / 100) }
}

/// One shelf's things: a row that swipes sideways, or a column (`ShelfShape`). The row is inset 16 pt at rest and bleeds to the
/// screen's right edge, so the next card peeks in to say there is more. Cards snap into place, each as tall as the tallest.
struct ShelfRow<Content: View>: View {
    @ViewBuilder let content: Content
    private let shelf = ShelfShape()

    var body: some View {
        if shelf.isColumn {
            VStack(spacing: PracticeHubMetrics.shelfSpacing) { content }.padding(.horizontal, 16)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: PracticeHubMetrics.shelfSpacing) { content }
                    // As tall as the tallest, without fixing a height Dynamic Type would break.
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
        }
    }
}

/// Tiles one over the other on a shelf, all as wide as the widest. In large text, as wide as the page.
struct ShelfColumn<Content: View>: View {
    @ViewBuilder let content: Content
    private let shelf = ShelfShape()

    var body: some View {
        VStack(spacing: PracticeHubMetrics.shelfSpacing) { content }
            .fixedSize(horizontal: !shelf.isColumn, vertical: false)
    }
}

/// The hub's sizes at the ordinary text size, in one place so the shelves and their tiles agree.
enum PracticeHubMetrics {
    /// Wide enough for most names and a two-digit count beside a 34 pt glyph.
    static let tileWidth: CGFloat = 168
    static let tileHeight: CGFloat = 64
    /// A routine card is wider than a tile because it is a whole session (canvas note on B).
    static let routineCardWidth: CGFloat = 210
    static let newRoutineWidth: CGFloat = 120
    static let shelfSpacing: CGFloat = 10
}
