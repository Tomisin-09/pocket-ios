import Foundation

/// A chord rhythm's lanes (ADR 0431 D5): the whole chord in one, the chord over its bass, or one for each note it picks, named
/// for the guitar's strings or the hand on the keys. A chord that's cut short is a smaller dot. A strum has no picture: its
/// slots are drawn instead.
extension BeatPicture {

    /// `beats`: the metronome's bar. A rhythm with no bar there is drawn as the On 1 it plays.
    init(_ rhythm: ChordRhythm, on sound: ChordSound, beatsPerBar beats: Int) {
        let rhythm = rhythm.heard(beatsPerBar: beats)
        beatsPerBar = beats
        if rhythm == .mix {
            lanes = [ChordRhythm.onOne, .twoFeel, .charleston, .push].map { each in
                Lane(name: each.label, dots: Self.dots(of: each.figure ?? .onOne, beats))
            }
        } else if let pattern = rhythm.pattern {
            let strikes = (0..<Self.bars).map { pattern.strikes(beatsPerBar: beats, bar: $0) ?? [] }
            lanes = Self.names(on: sound).compactMap { name, isMine in
                let dots = strikes.enumerated().flatMap { bar, strikes in
                    strikes.filter { isMine($0.stroke) }.map { strike in
                        Dot(place: Self.share(Double(bar * beats) + strike.place, beats),
                            strength: (strike.beats ?? .infinity) < Self.short ? .medium : .hard)
                    }
                }
                return dots.isEmpty ? nil : Lane(name: name, dots: dots.sorted { $0.place < $1.place })
            }
        } else {
            lanes = [Lane(name: "Chord", dots: Self.dots(of: rhythm.figure ?? .onOne, beats))]
        }
    }

    /// A chord under this many beats long is drawn small.
    private static let short = 0.6

    private static func share(_ place: Double, _ beats: Int) -> Double { place / Double(bars * beats) }

    /// Where a figure's chords come in over the two bars: Push's a half beat early, but for the first, with nothing before it.
    private static func dots(of figure: ChordFigure, _ beats: Int) -> [Dot] {
        var halves = (0..<bars).flatMap { bar in figure.strikes(beatsPerBar: beats).map { bar * 2 * beats + $0 } }
        if figure.anticipates { halves += [0] + (1...bars).map { $0 * 2 * beats - 1 } }
        return halves.sorted().map { Dot(place: share(Double($0) / 2, beats), strength: .hard) }
    }

    private static func names(on sound: ChordSound) -> [(String, (ChordStroke) -> Bool)] {
        let isGuitar = sound == .guitar
        return [("Chord", { !$0.isOneNote }),
                (isGuitar ? "1st" : "High", { $0 == .note(2) }),
                (isGuitar ? "2nd" : "Middle", { $0 == .note(1) }),
                (isGuitar ? "3rd" : "Low", { $0 == .note(0) }),
                (isGuitar ? "4th" : "Lowest", { $0 == .middle }),
                ("Bass", { $0 == .bass || $0 == .fifth || $0 == .alternate })]
    }
}
