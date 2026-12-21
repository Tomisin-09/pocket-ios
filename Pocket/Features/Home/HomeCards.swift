import SwiftUI

/// The presentational cards for the home hub (`HomeView`), split out to keep the hub file under the
/// 400-line limit. Each is a small, self-contained view; the hub owns their data and navigation.

/// One titled **home section** (ADR 0102): an uppercase eyebrow header over the content it names. The
/// home's destinations used to sit in one flat run of same-weight, one-hue-each strips; once that hit
/// five it read as clutter and left no calm slot for a sixth (Red Moon Oracle). Grouping restores
/// hierarchy so new destinations join a *section* rather than becoming another peer strip. The header
/// carries the `.isHeader` trait so VoiceOver announces the grouping too. The owning controls (with
/// their `NavigationLink`s + accessibility labels) are passed in unchanged by the hub.
///
/// Since ADR 0197 each of the three map sections holds a `HomeTileRow` of two rather than a stack of
/// full-width strips, and `HomeStatsStrip` borrows the same header for `This week` — which is why the
/// section takes arbitrary content and has no opinion about what it wraps.
struct HomeSection<Content: View>: View {
    let title: String
    /// Draws a trailing chevron on the header, for a section that is **itself** a way somewhere
    /// (ADR 0208's *This week*). Off everywhere else, because a header that promises a destination
    /// it does not have is worse than a plain one.
    ///
    /// A `Bool` rather than a second `@ViewBuilder` accessory: one caller wants one glyph, and a
    /// generic slot would be a shape invented for a need that does not exist yet.
    var chevron = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(title.uppercased())
                    .font(.futura(.caption, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(PocketColor.textSecondary)
                if chevron {
                    Image(systemName: "chevron.right")
                        .font(.futura(.caption2, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            // The trait sits on the assembled header, not on the title alone, so a chevron that is
            // decoration for sighted readers does not become a second element after it.
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            content
        }
    }
}

/// One home **map tile** (ADR 0197) — the shared chrome behind the six destinations: an accent glyph
/// in a washed circle over a centred title, on a washed rounded card, two to a row.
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
    @Environment(\.homeTilesAreNarrow) private var narrow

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
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.futura(.title2))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(Circle().fill(circleWash))
            VStack(spacing: 3) {
                Text(title)
                    .font(.futura(narrow ? .footnote : .subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(2)
                if let caption {
                    Text(caption)
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimit(2)
                }
            }
            .multilineTextAlignment(.center)
        }
        // `maxHeight: .infinity` is what makes a row of two even: an `HStack`'s children take the
        // height of the tallest, so a title that wraps lifts the tile beside it rather than leaving
        // a step in the grid. ⚠ The example this comment used to give was wrong: "Red Moon Oracle"
        // does **not** wrap at tile width — measured on an iPhone 17 at default Dynamic Type, the
        // Learn row is exactly as tall as the single-line Practice row (311px, ADR 0211). The real
        // wrapping case is larger Dynamic Type, and the `Song library` caption, which does add a
        // line and does lift the Journal beside it.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, narrow ? 4 : 10)
        .background(RoundedRectangle(cornerRadius: 16).fill(cardWash))
        .overlay(alignment: .topTrailing) {
            if locked { PlanLockBadge().padding(10) }
        }
    }
}

private struct HomeTilesAreNarrowKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Six tiles share a row, on an iPad with room for the sidebar (ADR 0382 D3), about 100 pt each. Their
    /// names go one text step down with less space either side, or *Metronome* breaks in the middle.
    var homeTilesAreNarrow: Bool {
        get { self[HomeTilesAreNarrowKey.self] }
        set { self[HomeTilesAreNarrowKey.self] = newValue }
    }
}

/// One row of the map: two tiles, evenly split, at the spacing the strips used between themselves.
/// A `HomeSection` holds exactly one of these today; it is a row rather than a `LazyVGrid` because
/// six destinations in three named pairs is a layout, not a collection.
struct HomeTileRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 10) { content }
    }
}

/// The "Jump back in" card: the unit you last practised — a song, a routine, an exercise or a loop,
/// per the player's preference (ADR 0193, 0267) — with when you last touched it and a trailing
/// readout. Resumes it on tap; a song resumes at its last-practiced tempo (ADR 0044), a loop in the
/// mode it was run in. Neutral chrome — the metronome card owns the screen's one accent colour.
///
/// **The eyebrow does not vary.** `JUMP BACK IN` names the card's *job*, and a card that renamed
/// itself with its contents would read as three different cards that happen to share a slot. Only the
/// body changes shape.
struct JumpBackInCard: View {
    /// What the card is offering, flattened out of the model so the card draws a song, a routine and
    /// an exercise through one body rather than three branches. The hub owns the mapping; this view
    /// knows nothing about `Song`, and so has no opinion about where a tap goes.
    struct Content {
        let title: String
        /// The artist for a song, the family for an exercise; `nil` where there is nothing to say.
        let subtitle: String?
        let practiced: Date?
        let trailing: Trailing
    }

    /// The readout on the right. A routine has **no mastery** and never gains one (ADR 0070 keeps
    /// grades off practice), so it cannot borrow `MasteryReadout`'s `nil` — that renders an em dash
    /// meaning *unrated*, which for a routine would state something untrue rather than nothing.
    enum Trailing {
        /// An exercise: its mastery out of five, or `nil` for genuinely unrated.
        case mastery(Int?)
        /// A song or a loop: its progress in words, the song's speed or the loop's command (ADR 0359
        /// D9), and what VoiceOver reads for it. Built by `speed(of:)` and `command(of:)`.
        case progress(String, spoken: String)
        /// A routine: how many playable blocks it holds, rests excluded.
        case blocks(Int)
        /// Nothing to report — draws no readout at all (ADR 0219).
        ///
        /// Distinct from an em dash, which says *not measured yet*. That is the right answer for a
        /// song sitting in the library with no loop measured, and the wrong one for the starter-track
        /// card before it has been tapped: there is no song yet, so the dash is a readout about
        /// nothing. Caught on device — it built and tested clean and still read as a stray dash
        /// floating at the card's edge.
        case none
    }

    let content: Content
    /// The small-caps label above the content. Defaults to the card's original wording; the
    /// starter-track card (ADR 0219) passes its own, because it is offering a first song rather
    /// than resuming anything and "Jump back in" would be the app claiming a history the player
    /// does not have. Parameterising the one string beats a near-duplicate card — the layout and
    /// `MasteryReadout` handling are worth sharing.
    var eyebrow: String = "JUMP BACK IN"
    /// Whether the unit opens onto the plan's wall: a routine, a drill or a loop's mode, for a player
    /// whose plan has lapsed (ADR 0256 D3, D4). A song never is.
    var locked = false

    /// A readout in words, the song's speed or the loop's command (ADR 0359 D9), when the card has one.
    private var words: (text: String, spoken: String)? {
        if case .progress(let text, let spoken) = content.trailing { return (text, spoken) }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(eyebrow)
                    .font(.futura(.caption2, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(PocketColor.textSecondary)
                if locked { PlanLockBadge() }
            }
            if let words {
                // Beside the details where it fits; where it would squeeze the title or cut the mode
                // off a loop's second line (large text, a small phone, a long name), on a line of its
                // own under them. The dots it replaced were narrow enough never to need this.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        details
                        Spacer(minLength: 8)
                        progressText(words.text, spoken: words.spoken)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        details
                        progressText(words.text, spoken: words.spoken)
                    }
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    details
                    Spacer(minLength: 8)
                    readout
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
    }

    /// The title, the second line and when it was last practised.
    private var details: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(content.title)
                .font(.futura(.title3, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .lineLimit(1)
            if let subtitle = content.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
            }
            if let practiced = content.practiced {
                Text("Last practised \(Self.relative(practiced))")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
    }

    /// The readout beside the details on a card without words: an exercise's dots, a routine's blocks.
    @ViewBuilder private var readout: some View {
        switch content.trailing {
        case .mastery(let mastery):
            MasteryReadout(mastery: mastery)
        case .blocks(let count):
            Text("\(count) block\(count == 1 ? "" : "s")")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        case .progress, .none:
            EmptyView()
        }
    }

    /// A song's speed or a loop's command (ADR 0359 D9), held whole.
    private func progressText(_ text: String, spoken: String) -> some View {
        Text(text)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(spoken)
    }

    /// "2 days ago" — a relative, human description of the last practice time.
    private static func relative(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }
}

extension JumpBackInCard.Trailing {
    /// A song's speed line (ADR 0359 D9), or an em dash before any loop of it is measured: the dash
    /// the dots drew for a song with no rating yet.
    static func speed(of song: Song) -> Self {
        guard let speed = song.speedReading else {
            return .progress("—", spoken: SongSpeed.Tier.notMeasured.title)
        }
        return .progress(speed.stripLabel, spoken: speed.accessibilityLabel)
    }

    /// A loop's command (ADR 0359 D9), *Command 85%*, or an em dash when it has none: the measured
    /// command, as the speed bar's line reads it, and spoken as that line is.
    static func command(of loop: Loop) -> Self {
        let percent = LoopProgressFormat.percent(loop.commandTempo)
        let spoken = LoopCommandLine.commandAccessibilityLabel(percent)
        guard let percent else { return .progress("—", spoken: spoken) }
        return .progress("Command \(percent)%", spoken: spoken)
    }
}

/// The shapes one card takes (ADR 0193, and a loop's since ADR 0267), side by side — the check the
/// build cannot make: that a routine's block count, an exercise's command line and a loop's song and
/// mode sit where a song's artist and speed do, and that the fixed eyebrow still reads as one card.
#Preview("Jump back in — every shape") {
    VStack(spacing: 16) {
        JumpBackInCard(content: .init(title: "Slow Bend", subtitle: "Jack Trader",
                                      practiced: .now.addingTimeInterval(-3600),
                                      trailing: .progress("slowest 70%", spoken: "Slowest loop at 70 percent")))
        JumpBackInCard(content: .init(title: "Evening warm-up", subtitle: nil,
                                      practiced: .now.addingTimeInterval(-86_400),
                                      trailing: .blocks(4)))
        JumpBackInCard(content: .init(title: "Minor pentatonic, position 1",
                                      subtitle: "Command 90 → 120 BPM · 8ths",
                                      practiced: .now.addingTimeInterval(-172_800),
                                      trailing: .mastery(nil)))
        JumpBackInCard(content: .init(title: "Verse riff", subtitle: "Slow Bend · Active listening",
                                      practiced: .now.addingTimeInterval(-7200),
                                      trailing: .progress("Command 85%", spoken: "Command 85 percent")),
                       locked: true)
    }
    .padding(20)
    .background(PocketColor.background)
    .preferredColorScheme(.dark)
}
