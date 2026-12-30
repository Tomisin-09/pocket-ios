import Foundation

/// A beat drawn for its card on the band's pages (ADR 0430 D2, ADR 0431 D5): two bars in a few lanes, with a dot where each
/// note falls. It's still. Pure.
struct BeatPicture: Equatable, Sendable {

    struct Dot: Equatable, Sendable {
        /// How far through the two bars it falls, 0 to 1.
        let place: Double
        /// A bigger dot for a harder hit, or for a chord that rings.
        let strength: DrumSound.Strength
    }

    struct Lane: Equatable, Sendable, Identifiable {
        let name: String
        let dots: [Dot]

        var id: String { name }
    }

    /// The bars drawn: a groove of one bar is drawn twice.
    static let bars = 2

    let beatsPerBar: Int
    let lanes: [Lane]
}

/// A groove's three lanes, the cymbals over the snare over the kick, each named for what plays most in it: *Hi-hat* in one,
/// *Ride* in another. It shows the groove's own swing.
extension BeatPicture {

    /// `beats`: the metronome's bar. A groove that rests in it is drawn in its own.
    init(_ groove: DrumGroove, beatsPerBar beats: Int) {
        let here = groove.hits(beatsPerBar: beats)
        let hits = here ?? groove.hits
        let beats = here == nil ? groove.beatsPerBar : beats
        beatsPerBar = beats
        lanes = Self.rows.compactMap { row in
            let mine = hits.filter { row.contains($0.sound.piece) }
            guard let name = Self.name(of: mine) else { return nil }
            let dots = (0..<Self.bars).flatMap { bar in
                mine.filter { $0.bar == bar % max(1, groove.bars) }.map { hit in
                    let beat = Double(bar * beats + hit.beat) + groove.share(of: hit.place)
                    return Dot(place: beat / Double(Self.bars * beats), strength: hit.sound.strength)
                }
            }
            return Lane(name: name, dots: dots.sorted { $0.place < $1.place })
        }
    }

    private static let rows: [Set<DrumSound.Piece>] = [
        [.hatClosed, .hatFoot, .hatOpen, .ride, .rideBell, .shaker],
        [.snare, .crossStick, .clap, .tomHigh, .tomLow],
        [.kick, .kickJazz]
    ]

    /// The words for the piece played most, the first of two played as much; `nil` with no hits.
    private static func name(of hits: [DrumGroove.Hit]) -> String? {
        var counts: [(name: String, count: Int)] = []
        for hit in hits {
            let name = hit.sound.piece.shortName
            if let index = counts.firstIndex(where: { $0.name == name }) {
                counts[index].count += 1
            } else {
                counts.append((name, 1))
            }
        }
        var most: (name: String, count: Int)?
        for each in counts where each.count > (most?.count ?? 0) { most = each }
        return most?.name
    }
}

private extension DrumSound.Piece {
    /// One word, for a lane's name: the hi-hat's three sounds are one instrument, and so are the ride's two.
    var shortName: String {
        switch self {
        case .hatClosed, .hatFoot, .hatOpen: "Hi-hat"
        case .ride, .rideBell: "Ride"
        case .shaker: "Shaker"
        case .snare: "Snare"
        case .crossStick: "Rim"
        case .clap: "Clap"
        case .tomHigh, .tomLow: "Toms"
        case .kick, .kickJazz: "Kick"
        }
    }
}

extension DrumGroove {
    /// How far through its beat a hit falls, 0 to 1, with nothing playing between the click's beats: the groove's own swing.
    func share(of place: Place) -> Double {
        let frames = 48_000.0
        let beat = MetronomeTimeline.Beat(sample: 0, indexInBar: 0, beatsPerBar: max(1, beatsPerBar),
                                          andSample: Int64(frames / 2), countsIn: false, framesPerBeat: frames)
        return Double(sample(of: place, in: beat)) / frames
    }
}
