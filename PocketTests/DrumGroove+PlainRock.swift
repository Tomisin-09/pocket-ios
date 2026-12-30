import Foundation
@testable import Pocket

extension DrumGroove {

    /// A plain beat for the tests to count on: the one Red Moon played until the producer's Rock took its name (ADR 0390
    /// D7, ADR 0425 D2). The closed hi-hat on every eighth, medium on the beats and soft on the *ands*; the kick hard on 1,
    /// medium on 3 and the *and* of 3; the snare hard on 2 and 4.
    static let plainRock = DrumGroove(
        id: .rock, title: "Rock", detail: "Hi-hat eighths, kick on 1 and 3, snare on 2 and 4", beatsPerBar: 4,
        hits: (0..<4).flatMap { [Hit($0, .onBeat, .hatClosed, .medium), Hit($0, .and, .hatClosed, .soft)] }
            + [Hit(0, .onBeat, .kick, .hard), Hit(2, .onBeat, .kick, .medium), Hit(2, .and, .kick, .medium),
               Hit(1, .onBeat, .snare, .hard), Hit(3, .onBeat, .snare, .hard)],
        trimDecibels: -5.6)
}
