import Foundation

/// One drum's row in a written groove (ADR 0390 D1): a character a step, `h` hard, `m` medium, `s` soft and
/// anything else a rest, a space between beats and a bar line between bars.
///
///     DrumLane(.snare, per: 4, "---- h--s ---- h---")
///
/// `scripts/grooves-from-midi.py` writes these from the producer's files.
struct DrumLane: Equatable, Sendable {
    let piece: DrumSound.Piece
    /// Steps to a beat: 1, 2 for eighths, 3 for triplets, 4 for sixteenths or 8 for thirty-seconds.
    let steps: Int
    let chart: String

    init(_ piece: DrumSound.Piece, per steps: Int, _ chart: String) {
        self.piece = piece
        self.steps = steps
        self.chart = chart
    }

    static func hits(_ lanes: [DrumLane]) -> [DrumGroove.Hit] { lanes.flatMap(\.hits) }

    var hits: [DrumGroove.Hit] {
        var found: [DrumGroove.Hit] = []
        for (bar, line) in chart.split(separator: "|").enumerated() {
            for (beat, group) in line.split(separator: " ").enumerated() {
                for (step, mark) in group.enumerated() {
                    guard let strength = DrumSound.Strength(rawValue: String(mark)) else { continue }
                    found.append(DrumGroove.Hit(beat, place(of: step), piece, strength, bar: bar))
                }
            }
        }
        return found
    }

    private func place(of step: Int) -> DrumGroove.Place {
        switch (step, steps) {
        case (0, _): return .onBeat
        case (1, 2), (2, 4), (4, 8): return .and
        case (_, 3): return .thirds(step)
        case (_, 8): return step % 2 == 0 ? .fourths(step / 2) : .eighths(step)
        default: return .fourths(step)
        }
    }
}
