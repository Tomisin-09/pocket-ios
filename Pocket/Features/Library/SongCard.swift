import SwiftData
import SwiftUI

/// A rich, text-forward library card (ADR 0035): a leading colour accent (in place of
/// artwork), the title, a metadata line (loops · markers), collection chips,
/// and the song's speed. The colour accent follows the song's speed tier (ADR 0359 D7), so the
/// list reads as practice state at a glance without any cover art.
///
/// One line for each thing it says, and at the accessibility text sizes as many as the words need (ADR 0440 D7).
struct SongCard: View {
    let song: Song
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let speed = song.speedReading
        // Beside the text, the speed squeezes the title to a few letters at accessibility sizes, so
        // there it takes a line of its own under the rest.
        let speedBelow = typeSize.isAccessibilitySize
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Self.accentColor(for: SongSpeed.Tier(percent: speed?.percent)))
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(song.title)
                    .font(.futura(.headline))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimitUntilLarge(1)

                if !song.artist.isEmpty {
                    Text(song.artist)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimitUntilLarge(1)
                }

                if !metadata.isEmpty {
                    Text(metadata)
                        .font(.pocketMono(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimitUntilLarge(1)
                }

                if !song.collections.isEmpty {
                    collectionChips
                }

                if speedBelow, let speed { speedLabel(speed) }
            }

            Spacer(minLength: 8)

            if !speedBelow, let speed { speedLabel(speed) }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    /// Where the rating dots were (ADR 0359 D1, D7), and shown as the player's title strip shows it:
    /// once a loop is measured. Held whole: beside the text, the title gives way first.
    private func speedLabel(_ speed: SongSpeed) -> some View {
        Text(speed.stripLabel)
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(speed.accessibilityLabel)
    }

    /// "4 loops · 2 markers" — loop + marker counts only (user-testing note 9, 2026-07-20).
    /// Key and BPM moved off the card to de-clutter row 3; both still live in the song
    /// details sheet.
    private var metadata: String {
        var parts: [String] = []
        let loops = song.loops.count
        if loops > 0 { parts.append("\(loops) loop\(loops == 1 ? "" : "s")") }
        let markers = song.markers.count
        if markers > 0 { parts.append("\(markers) marker\(markers == 1 ? "" : "s")") }
        return parts.joined(separator: " · ")
    }

    private var collectionChips: some View {
        // Side by side, and at the accessibility text sizes on as many lines as they take.
        let row = typeSize.isAccessibilitySize ? AnyLayout(FlowLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return row {
            ForEach(song.collections, id: \.self) { collection in
                Text(collection)
                    .font(.pocketMono(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
            }
        }
        .lineLimitUntilLarge(1)
    }

    /// Speed tier → accent colour (ADR 0359 D7), in the colours the mastery tiers had: not measured
    /// neutral, under three quarters warm, nearly there teal, full speed green. Colour is a UI
    /// concern, so the mapping lives here rather than in the pure module.
    static func accentColor(for tier: SongSpeed.Tier) -> Color {
        switch tier {
        case .notMeasured: PocketColor.barDefault
        case .underThreeQuarters: PocketColor.markerText
        // The Library's own teal, not the song player's bars: those went terracotta (ADR 0292), a
        // shade from the orange tier below, and a tier is only worth drawing if it reads apart.
        case .nearlyFull: PocketColor.library
        case .fullSpeed: PocketColor.activeText
        }
    }
}

/// Mastery as up to five small dots (0–5), the brand terracotta when filled. The one way the app draws
/// a rating: an exercise's, the Done card's, and a note's that recorded one. A song's and a loop's went
/// with ADR 0359, which measures them by speed.
struct MasteryDots: View {
    let filled: Int
    /// 6 pt in a row; larger where the dots stand alone, as beside the song player's title.
    var size: CGFloat = 6

    var body: some View {
        HStack(spacing: size / 2) {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index < filled ? PocketColor.mastery : PocketColor.barDefault)
                    .frame(width: size, height: size)
            }
        }
        .accessibilityLabel("Mastery \(filled) of 5")
    }
}

/// Mastery dots in a labelled context, or an em-dash when unrated (`nil`, ADR 0039) — so a
/// "Mastery" row never shows a misleading empty/zero rating.
struct MasteryReadout: View {
    let mastery: Int?

    var body: some View {
        if let mastery {
            MasteryDots(filled: mastery)
        } else {
            Text("—")
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityLabel("Mastery unrated")
        }
    }
}

#Preview("Song card") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    let song = Song.sample()
    song.musicalKey = .aMinor
    song.bpm = 92
    song.collections = ["blues", "needs-work"]
    song.loops.forEach { $0.commandTempo = 0.7 }   // slowest 70% → the warm tier (ADR 0359 D7)
    container.mainContext.insert(song)
    return List { SongCard(song: song) }
        .listStyle(.plain)
        .preferredColorScheme(.dark)
}
