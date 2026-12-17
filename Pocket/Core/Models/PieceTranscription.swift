import Foundation

/// A loop's **piece** (ADR 0225): where the player tapped, in song time, and what they said each tap was.
/// Stored on the loop as encoded `Data` (`Loop.transcriptionData`) and read through `Loop.transcription`.
///
/// Why this is structured, and not a line of text in the Journal: the song map (`docs/plans/song-map.md`)
/// lays every solved piece of a song on one board, and it needs to know **where** each note sits and
/// **what** it is. Saving again replaces it, and the Journal shows it as one row per loop, drawn from
/// this (ADR 0229), not a line per save. **Edit pieces, never the picture:** nothing else stores a
/// transcription, so nothing can drift from it.
///
/// **Taps are song seconds, never beats.** The beat grid can be wrong (one tempo per song, ADR 0154), and
/// a tap stored as a beat would move every time the grid was corrected. In seconds, a correction re-divides
/// the same taps and nothing has to be rewritten.
struct PieceTranscription: Codable, Equatable, Sendable {

    /// Bumped only if a field changes meaning. Adding a field is not a bump: every field past `taps` is
    /// Optional, so an older build reads a newer piece and simply ignores what it doesn't know.
    static let currentVersion = 1

    var version: Int = currentVersion
    /// One entry per tap, ascending by `seconds`.
    var taps: [Tap]
    /// The open strings any fretted label was placed against, **highest-first** (the fretboard engine's
    /// order, ADR 0116). Recorded rather than looked up, so changing the tuner's tuning later can't
    /// silently re-pitch a saved tab. `nil` when no label is fretted.
    var openMidi: [Int]?
    /// How the tab's strings were described when it was written, e.g. "Guitar · Standard".
    var tuningLabel: String?
    /// When the piece last changed: saved from a pass, or its names edited. Where it sits in the
    /// Journal (ADR 0229). `nil` on a piece saved before that, until `PieceDateBackfill` stamps it.
    var changedAt: Date?
    /// When the song map wrote this piece as a copy (ADR 0232 D16), or `nil` for a piece the player counted
    /// and a copy made before ADR 0310. The copy is still the map's, to shift or remove (0310 D4, D5), while
    /// `changedAt` is this same time: saving or naming the piece stamps `changedAt` and leaves this.
    var copiedAt: Date?
    /// The stretch of the song the piece was counted over (ADR 0376 D1): its loop's bounds when the count was
    /// saved, widened by *Count the new part* and narrowed by a trim. How the card tells a loop that grew
    /// from a last note that rings. `nil` on a piece saved before that, until `PieceSpanBackfill` sets it,
    /// and read then as the loop's bounds now (`PieceFit`).
    var span: PieceSpan?

    struct Tap: Codable, Equatable, Sendable {
        /// Where the note is, in seconds from the top of the song.
        var seconds: TimeInterval
        /// What the player named it, or `nil` if they didn't.
        var label: PieceLabel?

        init(seconds: TimeInterval, label: PieceLabel? = nil) {
            self.seconds = seconds
            self.label = label
        }

        /// A label this build can't read decodes as **unnamed**, not as a failed piece: one note losing
        /// its name is recoverable, a whole transcription vanishing is not.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: PieceTapKeys.self)
            seconds = try container.decode(TimeInterval.self, forKey: .seconds)
            label = (try? container.decodeIfPresent(PieceLabel.self, forKey: .label)) ?? nil
        }
    }

    init(taps: [Tap], openMidi: [Int]? = nil, tuningLabel: String? = nil) {
        self.taps = taps.sorted { $0.seconds < $1.seconds }
        self.openMidi = openMidi
        self.tuningLabel = tuningLabel
    }

    var count: Int { taps.count }
    var labels: [PieceLabel?] { taps.map(\.label) }
    var hasFrettedLabels: Bool { notes.hasFrettedLabels }

    /// The names in tap order, `nil` where a tap is unnamed.
    func names(spelling: NoteSpelling) -> [String?] { notes.names(spelling: spelling) }

    /// The piece's line, *"11 notes. A C D D♯ E"*, as the Transcribe card and the Journal both show
    /// it. A piece whose every answer is a chord counts chords.
    func summary(spelling: NoteSpelling) -> String? { notes.summary(spelling: spelling) }

    // MARK: - Storage

    func encoded() -> Data? { try? JSONEncoder().encode(self) }

    /// The piece in `data`, or `nil` for no data or data this build can't read at all.
    static func decoded(from data: Data?) -> PieceTranscription? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(PieceTranscription.self, from: data)
    }
}

/// Where a piece was counted (ADR 0376 D1), in song seconds from the top, as its taps are. Two numbers rather
/// than a `ClosedRange`, whose JSON is an unlabelled pair.
struct PieceSpan: Codable, Equatable, Sendable {
    var start: TimeInterval
    var end: TimeInterval

    init(start: TimeInterval, end: TimeInterval) {
        self.start = start
        self.end = max(start, end)
    }

    init(_ range: ClosedRange<TimeInterval>) {
        self.init(start: range.lowerBound, end: range.upperBound)
    }

    var range: ClosedRange<TimeInterval> { start...end }
}

/// `PieceTranscription.Tap`'s keys, for its lenient decode. At file level only because SwiftLint caps
/// nesting at one level; the synthesised `encode(to:)` writes the same two names.
private enum PieceTapKeys: String, CodingKey { case seconds, label }

// MARK: - On the loop

extension Loop {
    /// The loop's piece, or `nil` if it has none (or one this build can't read). Setting `nil` or an
    /// empty piece removes it.
    var transcription: PieceTranscription? {
        get { PieceTranscription.decoded(from: transcriptionData) }
        set { transcriptionData = newValue.flatMap { $0.taps.isEmpty ? nil : $0.encoded() } }
    }
}

extension Loop {
    /// The piece **as you hear it** (ADR 0305 D5): stored against the recording, moved up by the song's
    /// shift. What the screens show and what Name the notes edits; `transcription` is what's kept.
    ///
    /// Its tuning line says the song is moved (*Guitar · Standard · song raised 1*), since that's why these
    /// frets are the player's.
    var heardTranscription: PieceTranscription? {
        transcription.map(heard)
    }

    /// The earlier versions (ADR 0233), as you hear them.
    var heardKeptTranscriptions: [PieceTranscription] {
        keptTranscriptions.map(heard)
    }

    private func heard(_ piece: PieceTranscription) -> PieceTranscription {
        let shift = song?.heardShift ?? 0
        var moved = piece.moved(by: shift)
        moved.tuningLabel = PieceTuning.heard(moved.tuningLabel, songShift: shift)
        return moved
    }

    /// Save `piece`, named as you hear it, against the recording: moved down by the song's shift.
    func setHeardTranscription(_ piece: PieceTranscription?) {
        transcription = piece?.moved(by: -(song?.heardShift ?? 0))
    }

    /// Any version as you hear it (ADR 0375): the one in use, or an earlier one by its place in the list.
    func heardPiece(_ version: PieceVersion) -> PieceTranscription? {
        pieceVersions.piece(version).map(heard)
    }

    /// Save `piece`, named as you hear it, over `version` (ADR 0375 D4), where it is in the list. The one in
    /// use is saved as `setHeardTranscription` saves it, leaving the earlier ones untouched.
    func setHeardPiece(_ version: PieceVersion, _ piece: PieceTranscription) {
        guard case .kept = version else { return setHeardTranscription(piece) }
        var versions = pieceVersions
        versions.replace(version, with: piece.moved(by: -(song?.heardShift ?? 0)))
        keptTranscriptions = versions.kept
    }

    /// Keep `copy`, named as you hear it, as the newest earlier version (ADR 0375 D5).
    func keepHeardCopy(_ copy: PieceTranscription) {
        var versions = pieceVersions
        versions.keep(copy.moved(by: -(song?.heardShift ?? 0)))
        keptTranscriptions = versions.kept
    }
}
