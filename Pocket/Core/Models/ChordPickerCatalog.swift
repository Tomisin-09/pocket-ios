import Foundation

/// Pure, SwiftUI-free helpers for the **chord picker** (ADR 0103) — the search-first Insert grid that
/// replaced the flat insert `Menu`. Kept out of the view so the search match and the movable browse set
/// are unit-testable (the repo's pure-logic rule). The view reads `ChordVoicing.library`, the
/// `SavedChord` `@Query`, and these grips; nothing here is persisted.
enum ChordPicker {
    /// The movable grips offered as browsable **Insert** chips (ADR 0103 D4, extended ADR 0106) — **all
    /// of Tier 1** (ADR 0122): major · minor · dom7 · min7 · maj7 · power chord on both CAGED root
    /// strings. The first cut showed six of these twelve on a "keep the grid small" argument, which read
    /// on device as a vocabulary gap rather than a curation — the shapes already existed, so a player who
    /// wanted a movable **m7** had to leave Insert for Build → Movable shape to reach one that was
    /// sitting right there. They are the **Movable** page (ADR 0335). `ChordGrip.tier1`'s own order
    /// (family, then quality) lays each family out on exactly two rows of the three-column grid.
    static let insertMovableGrips: [ChordGrip] = ChordGrip.tier1

    /// How many chips stand in a row across a picker this wide: three on a phone, upright or on its side, and six on an
    /// iPad's page, where each family of movable shapes is one row (ADR 0382 D4).
    ///
    /// At the accessibility text sizes `widestWord` says how much room a chip's words need, and there are as few as leave it: a
    /// third of a phone cut *Diminished* to *Di…* at 235% (ADR 0440 D7).
    static func columnCount(in width: CGFloat, turnedPhone: Bool = false, widestWord: CGFloat? = nil) -> Int {
        let usual = turnedPhone || width < 600 ? 3 : 6
        guard let widestWord, width > 0 else { return usual }
        // The page's margins are 16, the chips are 9 apart, and a chip's own are 8.
        return min(usual, max(1, Int((width - 32 + 9) / (widestWord + 16 + 9))))
    }

    /// The player-facing subtitle for a movable Insert chip — the shape family it belongs to ("E-shape
    /// barre"). The chip's title is the quality (`grip.quality.displayName`); together they read
    /// root-agnostically, because the root is chosen on tap. A **power chord is not a barre** (root + 5th,
    /// two/three fingers), so its subtitle drops "barre" and reads just the family ("E-shape").
    static func movableSubtitle(_ grip: ChordGrip) -> String {
        isBarre(grip) ? "\(grip.name) barre" : grip.name
    }

    /// Whether a movable grip is held as a barre. A power chord is two or three fingers, and the
    /// diminished and augmented grips (ADR 0313) are four-string shapes with no finger laid across. The
    /// Tier-3 shapes (ADR 0329) are fingered four- and five-string shapes too, named by their root string.
    private static func isBarre(_ grip: ChordGrip) -> Bool {
        switch grip.quality {
        case .fifth, .diminished, .augmented: false
        case .major, .minor, .dom7, .min7, .maj7, .sus2, .sus4, .sixth, .dom9, .maj9, .min9: true
        case .min7flat5, .dim7, .minMaj7, .min6, .dom13, .dom7flat9, .dom7sharp9, .dom7sharp5, .dom7alt: false
        }
    }

    /// The text a movable chip matches search against — its quality **and** family ("Major E-shape
    /// barre"), so "minor", "e-shape", "dom", and "barre" all filter it. Power chords omit "barre" (they
    /// aren't one) but pick up "power chord" / "5" via `quality.displayName` / `nameSuffix`.
    ///
    /// With a root chosen the chip shows a real chord ("Cm7", ADR 0297), so that name leads: a chip you
    /// can read must be one you can type.
    static func movableSearchText(_ grip: ChordGrip, placedName: String? = nil) -> String {
        let barre = isBarre(grip) ? " barre" : ""
        return leading(placedName) + "\(grip.quality.displayName) \(grip.name)\(barre)"
    }

    /// **Tier 2** as Insert chips (ADR 0122) — the suspensions, 6ths and 9ths, and since ADR 0313 the
    /// diminished and augmented grips. These were the whole
    /// reason `MovableChordSheet` existed; with them here, browsing a chip and picking a root reaches the
    /// same voicing in two taps instead of four (family → quality → root → confirm), so the sheet was
    /// retired rather than left as a second, slower door to the same shapes. The **Sus & 6ths** page,
    /// after Open (ADR 0335). It started folded while the picker was one scroll; a page needs no fold.
    static let insertTier2Grips: [ChordGrip] = ChordGrip.tier2

    /// **Tier 3** as Insert chips (ADR 0329): half-diminished, diminished 7, minor-major 7, minor 6, the
    /// 13th and the altered dominants. The **Jazz & altered** page, the last (ADR 0329 D8, ADR 0335).
    static let insertTier3Grips: [ChordGrip] = ChordGrip.tier3

    /// The **triad** grips offered as Insert chips (ADR 0109, ADR 0313) — major, minor, diminished and
    /// augmented on the three upper string sets (G-B-e, D-G-B, A-D-G), in their inversions. Small
    /// three-note shapes, slid to any root like the movable barres, on the **Triads** page (ADR 0335).
    static let insertTriadGrips: [ChordGrip] = ChordGrip.triads

    /// A triad chip's subtitle — the **string set** and **inversion** it voices ("G-B-e · 1st inv"), or
    /// the string set alone for an augmented triad, which has one shape (`namesInversion`). The chip
    /// title is the quality; together they read root-agnostically since the root is chosen on tap.
    static func triadSubtitle(_ grip: ChordGrip) -> String {
        grip.namesInversion ? "\(grip.name) · \(grip.inversionName)" : grip.name
    }

    /// The text a triad chip matches search against — quality, "triad", the string set, and the inversion,
    /// so "triad", "major", "g-b-e", "inversion", and "1st" all filter it.
    static func triadSearchText(_ grip: ChordGrip, placedName: String? = nil) -> String {
        let inversion = grip.namesInversion ? " \(grip.inversionName) inversion" : ""
        return leading(placedName) + "\(grip.quality.displayName) triad \(grip.name)\(inversion)"
    }

    /// The **shells** as Insert chips (ADR 0330): maj7, 7 and m7 as their root, 3rd and 7th, rooted on the
    /// low E, the A and (two ways) the D string. The **Shells** page, after Triads, the other set of small
    /// shapes. Kept out of `curated`, so they're here and not among the movable shapes.
    static let insertShellGrips: [ChordGrip] = ChordGrip.shells

    /// The text a shell chip matches search against: its quality, "shell" and its name, so "shell",
    /// "dominant", "root on d" and "1 7 3" filter it and "barre" doesn't. Its subtitle is the name alone
    /// ("Root on D · 1 7 3"), on a page, or under a search group, that already says *Shells*.
    static func shellSearchText(_ grip: ChordGrip, placedName: String? = nil) -> String {
        leading(placedName) + "\(grip.quality.displayName) shell \(grip.name)"
    }

    /// A placed chip's chord name, ahead of the words that describe its shape.
    private static func leading(_ placedName: String?) -> String {
        placedName.map { "\($0) " } ?? ""
    }

    /// Case- and diacritic-insensitive substring match driving the picker's live search (ADR 0103 D1).
    /// An empty or whitespace-only query matches everything.
    static func matches(query: String, in text: String) -> Bool {
        let needle = normalized(query)
        guard !needle.isEmpty else { return true }
        return normalized(text).contains(needle)
    }

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespaces)
    }
}
