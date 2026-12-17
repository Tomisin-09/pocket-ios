import Foundation

/// A loop's piece against the loop's bounds now (ADR 0376), and the three ways the card changes it. Each
/// writes through `pieceVersions`, so what it replaces is kept where every count's Save keeps it (0233 D3).
extension Loop {

    /// The loop's bounds in song seconds, or `nil` for a loop with no length (no song, or no duration yet).
    var boundsInSeconds: ClosedRange<TimeInterval>? {
        endSeconds > startSeconds ? startSeconds...endSeconds : nil
    }

    /// How the piece in use fits the loop now (D2), or `nil` with no piece or no length.
    var pieceFit: PieceFit? {
        guard let piece = transcription, let region = boundsInSeconds else { return nil }
        return PieceFit(taps: piece.taps.map(\.seconds), span: piece.span, loop: region, tempo: song?.tempoBPM)
    }

    /// Add a counted pass of `part` to the piece in use (D4). The piece as it was is kept as an earlier
    /// version. Nothing happens with no piece or no tap in the part.
    func addToPiece(_ pass: [PieceTranscription.Tap], part: PieceFit.NewPart, now: Date = .now) {
        guard let piece = transcription, pass.contains(where: { part.counts($0.seconds) }) else { return }
        pieceVersions.save(PieceFit.adding(pass, to: piece, part: part, now: now))
    }

    /// *No new notes* (D5): the piece in use covers `part` now, and nothing else changes, so no version is
    /// kept: it would be the same notes again.
    func coverWithPiece(_ part: PieceFit.NewPart) {
        guard let piece = transcription else { return }
        transcription = PieceFit.covering(piece, part: part)
    }

    /// *Take them out* (D6): the notes outside the loop come off the piece in use, which is kept whole as an
    /// earlier version. How many came out, or `nil` when nothing did.
    @discardableResult
    func trimPieceToLoop(now: Date = .now) -> Int? {
        guard let piece = transcription, let region = boundsInSeconds,
              let trimmed = PieceFit.trimmed(piece, to: region, now: now) else { return nil }
        pieceVersions.save(trimmed)
        return piece.taps.count - trimmed.taps.count
    }
}
