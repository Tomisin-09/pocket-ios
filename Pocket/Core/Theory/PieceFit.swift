import Foundation

/// **How a loop's piece fits the loop now** (ADR 0376 D2): the parts the loop has grown by since the piece was
/// counted, and the notes the loop no longer holds. Worked out each time the card is drawn, from the loop's
/// bounds, the span the piece was counted over (`PieceTranscription.span`, D1) and its taps, so nothing more
/// is stored. Pure and SwiftUI-free (AGENTS.md), so every rule is unit-tested.
///
/// Every time here is song seconds, as the taps are (ADR 0225 D3). The notes inside a resized loop never
/// move, so all there is to deal with is the part added (*Count the new part*, D3 to D5) and what's left
/// outside (*Take them out*, D6).
struct PieceFit: Equatable, Sendable {

    /// The least a loop has to reach past where its piece was counted before the card calls it longer (D2).
    /// Less is a nudge of the bounds, not a new part.
    static let least: TimeInterval = 0.25
    /// How far past an edge a note has to be before it's outside the loop (D2). The engine and the song can
    /// disagree on the song's length by a hair, and a tap at the loop's seam sits right on its start.
    static let edge: TimeInterval = 0.05
    /// The lead-in in beats of the song's tempo (D3), so you hear the way into the new part.
    static let leadBeats = 2.0
    /// The lead-in for a song with no tempo (D3).
    static let leadWithoutTempo: TimeInterval = 1.5
    /// What the lead-in is held within, so a very slow or very fast tempo doesn't make it a bar or a blip.
    static let leadRange: ClosedRange<TimeInterval> = 0.75...3

    /// Which edge of the loop grew.
    enum Side: Equatable, Sendable {
        case start
        case end
    }

    /// **A part the loop has grown by** (D3), and what *Count the new part* plays for it.
    struct NewPart: Equatable, Sendable {
        let side: Side
        /// The part added: from the loop's start to where the piece was counted from, or from where it was
        /// counted to, to the loop's end.
        let added: ClosedRange<TimeInterval>
        /// What plays: the part, with the lead-in before it at the end, or after it at the start, so you hear
        /// it run into what you counted.
        let played: ClosedRange<TimeInterval>

        /// How long the part is.
        var length: TimeInterval { added.upperBound - added.lowerBound }

        /// Whether a tap at `seconds` is in the new part. A tap up to `TapTally.earlyWrap` before the part's
        /// inner edge goes to whatever comes next, as a tap that close to the loop's seam counts for the next
        /// pass: at the end, the new part; at the start, the first note you'd already counted.
        func counts(_ seconds: TimeInterval) -> Bool {
            switch side {
            case .end: seconds >= added.lowerBound - TapTally.earlyWrap
            case .start: seconds < added.upperBound - TapTally.earlyWrap
            }
        }

        /// The lead-in across what plays, 0…1, for shading a pass row.
        var lead: ClosedRange<Double> {
            let span = played.upperBound - played.lowerBound
            guard span > 0 else { return 0...0 }
            switch side {
            case .end:
                return 0...((added.lowerBound - played.lowerBound) / span).clamped(to: 0...1)
            case .start:
                return ((added.upperBound - played.lowerBound) / span).clamped(to: 0...1)...1
            }
        }
    }

    /// The parts the loop has grown by, in song order: the start's, then the end's.
    let newParts: [NewPart]
    /// The notes before the loop's start, and past its end, by their place in the piece.
    let before: [Int]
    let after: [Int]
    /// How many notes the piece has.
    let count: Int

    /// Every note outside the loop, in order.
    var outside: [Int] { before + after }
    /// Whether no note of the piece is left in the loop (D6): there's nothing to trim it to.
    var noneInside: Bool { !outside.isEmpty && outside.count == count }

    /// - Parameters:
    ///   - taps: the piece's taps, in song seconds.
    ///   - span: where it was counted, or `nil` for a piece from before D1, read as the loop as it is.
    ///   - loop: the loop's bounds now, in song seconds.
    ///   - tempo: the song's tempo, for the lead-in; `nil` when it has none.
    init(taps: [TimeInterval], span: PieceSpan?, loop: ClosedRange<TimeInterval>, tempo: Double?) {
        let counted = span ?? PieceSpan(loop)
        let lead = Self.lead(tempo: tempo)
        var parts: [NewPart] = []
        if counted.start - loop.lowerBound >= Self.least {
            let inner = min(counted.start, loop.upperBound)
            parts.append(NewPart(side: .start, added: loop.lowerBound...inner,
                                 played: loop.lowerBound...min(loop.upperBound, inner + lead)))
        }
        if loop.upperBound - counted.end >= Self.least {
            let inner = max(counted.end, loop.lowerBound)
            parts.append(NewPart(side: .end, added: inner...loop.upperBound,
                                 played: max(loop.lowerBound, inner - lead)...loop.upperBound))
        }
        newParts = parts
        before = taps.indices.filter { taps[$0] < loop.lowerBound - Self.edge }
        after = taps.indices.filter { taps[$0] > loop.upperBound + Self.edge }
        count = taps.count
    }

    /// The lead-in (D3): two beats at `tempo`, held within `leadRange`, or `leadWithoutTempo` with none.
    static func lead(tempo: Double?) -> TimeInterval {
        guard let tempo, tempo > 0 else { return leadWithoutTempo }
        return (leadBeats * 60 / tempo).clamped(to: leadRange)
    }

    /// Whether the piece and the loop still match: nothing to count, nothing outside.
    var fits: Bool { newParts.isEmpty && outside.isEmpty }

    // MARK: - Count the new part (D4, D5)

    /// The piece with a pass of the new part added (D4). The taps the part counts join the piece in time
    /// order, unnamed, after any at the same second, as a note tapped in while naming goes (0231); every
    /// name already given stays, and a join that no longer fits is taken off. The span widens to the loop's
    /// edge on the part's side, and the piece is dated `now`.
    static func adding(_ pass: [PieceTranscription.Tap], to piece: PieceTranscription, part: NewPart,
                       now: Date) -> PieceTranscription {
        var taps = piece.taps
        for tap in pass where part.counts(tap.seconds) {
            taps = PassCorrection.adding(tap.seconds, to: taps).taps
        }
        var merged = covering(piece, part: part)
        merged.taps = PassCorrection.tidied(taps)
        merged.changedAt = now
        return merged
    }

    /// The piece, its span widened over the part and nothing else changed (D5, *No new notes*). Not dated:
    /// no note moved, so the Journal keeps it where it was, and a copy the map wrote stays the map's.
    static func covering(_ piece: PieceTranscription, part: NewPart) -> PieceTranscription {
        var covered = piece
        let counted = piece.span ?? PieceSpan(part.added)
        covered.span = switch part.side {
        case .start: PieceSpan(start: part.added.lowerBound, end: counted.end)
        case .end: PieceSpan(start: counted.start, end: part.added.upperBound)
        }
        return covered
    }

    // MARK: - Take them out (D6)

    /// The piece with every note outside `loop` taken out, with its name and any join it breaks, the span
    /// narrowed to the loop, and dated `now`. `nil` when nothing is outside, or when nothing would be left.
    /// The span narrows only where it reaches past the loop, so a part the loop has grown by on the other
    /// side is still there to count.
    static func trimmed(_ piece: PieceTranscription, to loop: ClosedRange<TimeInterval>,
                        now: Date) -> PieceTranscription? {
        let kept = piece.taps.filter { $0.seconds >= loop.lowerBound - edge && $0.seconds <= loop.upperBound + edge }
        guard !kept.isEmpty, kept.count < piece.taps.count else { return nil }
        var trimmed = piece
        trimmed.taps = PassCorrection.tidied(kept)
        let counted = piece.span ?? PieceSpan(loop)
        trimmed.span = PieceSpan(start: max(counted.start, loop.lowerBound), end: min(counted.end, loop.upperBound))
        trimmed.changedAt = now
        return trimmed
    }
}
