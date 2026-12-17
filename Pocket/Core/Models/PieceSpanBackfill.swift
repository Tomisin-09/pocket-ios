import Foundation
import SwiftData

/// Gives every **piece saved before ADR 0376** the span it was counted over (D8), run at launch beside the
/// other backfills, after `PieceDateBackfill` so every piece has a date to read it at.
///
/// A piece never said which bounds it was counted against, and a loop's bounds are overwritten in place. But
/// every edit to them is in the loop's span history (ADR 0199), each with the bounds before it. So a piece's
/// span is the loop's at the time the piece last changed: the bounds before the first edit after that, or the
/// loop's bounds now when there's been none since. A loop resized and then named again before this build
/// reads its resized bounds, and its card says nothing, which is what it said before.
///
/// **Runs every launch**, as the date's does: a piece restored from an older archive arrives with no span too.
/// It only ever writes to a piece with none, so a re-run changes nothing, and it never touches `changedAt`, so
/// a copy the map wrote stays the map's (ADR 0310 D5).
enum PieceSpanBackfill {

    /// One edit from a loop's history, as far as this needs it: when, and the bounds before it, as fractions
    /// of the song.
    struct Edit: Equatable, Sendable {
        let changedAt: Date
        let previousStart: Double
        let previousEnd: Double
    }

    /// Give every piece with no span one. Fetches **all** loops and filters in memory, never an optional
    /// `#Predicate` (the SwiftData optional-predicate freeze).
    static func run(into context: ModelContext, now: Date = .now) {
        let loops = (try? context.fetch(FetchDescriptor<Loop>())) ?? []
        // Every loop is visited: `map` first, so a `contains` can't stop at the first write.
        guard loops.map({ apply(to: $0, now: now) }).contains(true) else { return }
        context.saveOrLog()
    }

    /// The per-loop rule, apart from the store so it's unit-tested: the piece in use and every earlier
    /// version. Returns whether it wrote.
    @discardableResult
    static func apply(to loop: Loop, now: Date) -> Bool {
        guard let duration = loop.song?.duration, duration > 0,
              loop.transcriptionData != nil || loop.keptTranscriptionsData != nil else { return false }
        let edits = loop.spanChanges.map {
            Edit(changedAt: $0.changedAt, previousStart: $0.previousStart, previousEnd: $0.previousEnd)
        }
        func spanned(_ piece: PieceTranscription) -> PieceTranscription? {
            guard piece.span == nil else { return nil }
            let bounds = span(at: piece.changedAt ?? now, edits: edits, now: (loop.start, loop.end))
            var placed = piece
            placed.span = holding(PieceSpan(start: bounds.start * duration, end: bounds.end * duration),
                                  taps: piece.taps.map(\.seconds))
            return placed
        }
        var wrote = false
        if loop.transcriptionData != nil, let piece = loop.transcription, let placed = spanned(piece) {
            loop.transcription = placed
            wrote = true
        }
        let kept = loop.keptTranscriptions
        if kept.contains(where: { $0.span == nil }) {
            loop.keptTranscriptions = kept.map { spanned($0) ?? $0 }
            wrote = true
        }
        return wrote
    }

    /// The loop's bounds at `date`, as fractions of the song: those before the first edit made after it, or
    /// `now` when no edit was.
    static func span(at date: Date, edits: [Edit],
                     now: (start: Double, end: Double)) -> (start: Double, end: Double) {
        guard let next = edits.filter({ $0.changedAt > date }).min(by: { $0.changedAt < $1.changedAt }) else {
            return now
        }
        return (next.previousStart, next.previousEnd)
    }

    /// A span widened to hold every tap: a piece was never counted over less than it holds, and a history that
    /// says otherwise would have the card ask to count notes already there.
    static func holding(_ span: PieceSpan, taps: [TimeInterval]) -> PieceSpan {
        guard let first = taps.min(), let last = taps.max() else { return span }
        return PieceSpan(start: min(span.start, first), end: max(span.end, last))
    }
}
