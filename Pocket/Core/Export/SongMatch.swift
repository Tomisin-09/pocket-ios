import Foundation

/// Which of the player's songs a song somebody sent could be (ADR 0395 D2). The player is asked, and nothing is written
/// on the strength of this.
///
/// **By what it's called and how long it is.** An import mints its own id, so one recording has a different id on every
/// phone: a match by id means the same library entry, such as Binta, the starter track, or one player's two phones
/// restored from one backup. A file's id is compared here and never written.
///
/// Pure (AGENTS.md).
enum SongMatch {

    struct Candidate: Equatable, Sendable {
        var sourceID: String
        var title: String
        var artist: String
        var duration: TimeInterval
        var hasAudio: Bool
    }

    struct Match: Equatable, Sendable {
        var sourceID: String
        /// Sure enough to say *You already have this song.* Otherwise the screen says *You have a song called …*.
        var isSure: Bool
    }

    /// Two recordings further apart than this are a different length (ADR 0152). A re-encode of one track lands inside
    /// it.
    static let materialDifference: TimeInterval = 1
    /// Songs offered at once.
    static let mostOffered = 3

    /// The likeliest first: the same entry, then the sure ones, then one that can be played, then the nearest in
    /// length.
    static func matches(for sent: SongRecord, in library: [Candidate]) -> [Match] {
        let found = library.compactMap { mine in match(sent, mine).map { (mine: mine, match: $0) } }
        let ordered = found.sorted { lhs, rhs in
            let left = rank(lhs.mine, isSure: lhs.match.isSure, for: sent)
            let right = rank(rhs.mine, isSure: rhs.match.isSure, for: sent)
            if left != right { return left.lexicographicallyPrecedes(right) }
            return lhs.mine.sourceID < rhs.mine.sourceID
        }
        return ordered.prefix(mostOffered).map(\.match)
    }

    /// Both lengths known, and as near as two copies of one recording are.
    static func sameLength(_ lhs: TimeInterval, _ rhs: TimeInterval) -> Bool {
        lhs > 0 && rhs > 0 && abs(lhs - rhs) <= materialDifference
    }

    /// Both lengths known, and too far apart for a loop to land where it was sent from without a listen.
    static func needsLineUp(theirs: TimeInterval, mine: TimeInterval) -> Bool {
        theirs > 0 && mine > 0 && !sameLength(theirs, mine)
    }

    // MARK: - One against one

    private static func match(_ sent: SongRecord, _ mine: Candidate) -> Match? {
        if !sent.sourceID.isEmpty, sent.sourceID == mine.sourceID {
            return Match(sourceID: mine.sourceID, isSure: true)
        }
        let artists = [folded(sent.artist), folded(mine.artist)]
        let bothNamed = !artists.contains("")
        // *Hallelujah* by two people is two songs. An import has no artist, so a blank one rules nothing out.
        if bothNamed, artists[0] != artists[1] { return nil }

        let title = folded(sent.title), near = sameLength(sent.duration, mine.duration)
        if !title.isEmpty, title == folded(mine.title) {
            return Match(sourceID: mine.sourceID, isSure: near || bothNamed)
        }
        guard near, !names(sent.title, sent.artist).isDisjoint(with: names(mine.title, mine.artist)) else { return nil }
        return Match(sourceID: mine.sourceID, isSure: true)
    }

    private static func rank(_ mine: Candidate, isSure: Bool, for sent: SongRecord) -> [Double] {
        let isTheOne = !sent.sourceID.isEmpty && sent.sourceID == mine.sourceID
        let bothKnown = sent.duration > 0 && mine.duration > 0
        let apart = bothKnown ? abs(sent.duration - mine.duration) : .greatestFiniteMagnitude
        return [isTheOne ? 0 : 1, isSure ? 0 : 1, mine.hasAudio ? 0 : 1, apart]
    }

    // MARK: - Titles

    /// Case, accents, width, spacing and the two kinds of apostrophe don't tell songs apart.
    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "‘", with: "'")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// What a song might be called once it's a file: an import is titled by its file name (`SongImporter`), so *Slow
    /// Bend* by Jack Trader is somebody else's *Jack Trader - Slow Bend* or *01 Slow Bend (Remastered 2011)*. Letters
    /// and digits only. Used only for two songs of one length.
    private static func names(_ title: String, _ artist: String) -> Set<String> {
        let title = folded(title), artist = letters(folded(artist))
        let unnumbered = title.replacing(#/^\d{1,3}[\s._-]+/#, with: "")
        let forms = [title, unnumbered].flatMap { [$0, $0.replacing(#/\s*[(\[][^)\]]*[)\]]\s*$/#, with: "")] }
            .map(letters).filter { !$0.isEmpty }
        return Set(artist.isEmpty ? forms : forms.flatMap { [$0, artist + $0, $0 + artist] })
    }

    private static func letters(_ text: String) -> String { text.filter { $0.isLetter || $0.isNumber } }
}
