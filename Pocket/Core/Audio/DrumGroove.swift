import Foundation

/// One hit of the kit: a piece played at a strength, as ADR 0357's cut names them (`hat_closed_m`).
/// Each has two or more recorded takes, played in turn.
struct DrumSound: Hashable, Sendable {

    enum Piece: String, CaseIterable, Sendable {
        case kick
        /// Virtuosity's own kick, for the jazz side (ADR 0357): `kick` is Big Rusty's.
        case kickJazz = "kick_jazz"
        case snare
        case crossStick = "xstick"
        case hatClosed = "hat_closed"
        case hatFoot = "hat_foot"
        case ride
        case hatOpen = "hat_open"
        case rideBell = "ride_bell"
        case clap
        case shaker

        /// The hi-hat is one instrument: a stroke of it stops the one before (ADR 0361 D7).
        var isHat: Bool { self == .hatClosed || self == .hatFoot || self == .hatOpen }
    }

    enum Strength: String, CaseIterable, Sendable {
        case soft = "s"
        case medium = "m"
        case hard = "h"
    }

    let piece: Piece
    let strength: Strength

    init(_ piece: Piece, _ strength: Strength) {
        self.piece = piece
        self.strength = strength
    }

    /// The name its takes ship under, before the take's number: `drum_hat_closed_m`.
    var fileStem: String { "drum_\(piece.rawValue)_\(strength.rawValue)" }
}

/// A drum groove (ADR 0361 D1): picked, not edited, and nothing but data, a table of hits in one bar or two.
/// The producer's grooves join these as more tables (`DrumGroove+Written.swift`, ADR 0390 D5).
struct DrumGroove: Identifiable, Equatable, Sendable {

    /// A groove's name, as the app settings, presets and exercises store it (ADR 0389 D1). Not a closed list: a name
    /// this build hasn't got is kept as it came, so a newer Red Moon's groove rests here and is written back unchanged.
    struct Name: RawRepresentable, Hashable, Sendable {
        let rawValue: String

        /// One of the app's own names.
        init(_ name: String) { rawValue = name }

        /// A stored name, from app settings, a backup or a file someone sent: held to a sensible length (ADR 0356
        /// D7). `nil` reads as the default, as an unreadable field does.
        init?(rawValue: String) {
            guard (1...40).contains(rawValue.utf8.count) else { return nil }
            self.rawValue = rawValue
        }

        static let rock = Name("rock")
        static let jazz = Name("jazz")
    }

    /// Where in its beat a hit falls.
    enum Place: Equatable, Sendable {
        /// On the beat.
        case onBeat
        /// Halfway, where the click's *and* falls: swung when the click's eighths are (ADR 0361 D2).
        case and
        /// `n` thirds of the way through the beat: a triplet, played as written whatever the swing.
        case thirds(Int)
        /// `n` quarters of the way through: the *e* (1) or the *a* (3) of sixteenths (ADR 0390 D1).
        case fourths(Int)

        var isSixteenth: Bool {
            if case .fourths = self { return true }
            return false
        }
    }

    struct Hit: Equatable, Sendable {
        /// The beat of the bar, 0 for the downbeat.
        let beat: Int
        let place: Place
        let sound: DrumSound
        /// Which of the groove's bars it's in, 0 for the first (ADR 0390 D4).
        let bar: Int

        init(_ beat: Int, _ place: Place, _ piece: DrumSound.Piece, _ strength: DrumSound.Strength, bar: Int = 0) {
            self.beat = beat
            self.place = place
            sound = DrumSound(piece, strength)
            self.bar = bar
        }
    }

    let id: Name
    let title: String
    /// What it plays, in a line, for the Groove page.
    let detail: String
    /// The meter it's written in, by its beats as the metronome counts them: 12 in 12/8.
    let beatsPerBar: Int
    let hits: [Hit]
    /// How far the groove is turned up or down, so every groove sounds about as loud as the others
    /// (ADR 0361 D7): measured with BS.1770 loudness on renders from the cut, at 120 BPM.
    let trimDecibels: Double
    /// How many bars it is before it comes round: one or two (ADR 0390 D4).
    var bars = 1
    /// Its own swing, on the smallest notes it writes, heard where the click plays none of them (ADR 0390 D2).
    var swing: Swing = .straight

    /// The trim as a gain.
    var gain: Float { Float(pow(10, trimDecibels / 20)) }

    /// Every sound the groove plays.
    var sounds: Set<DrumSound> { Set(hits.map(\.sound)) }

    /// The producer's grooves, in `scripts/grooves.json`'s order, then each stand-in none of them replaces.
    static let all = joined(written: written, standIns: [.rock, .jazz])

    static func joined(written: [DrumGroove], standIns: [DrumGroove]) -> [DrumGroove] {
        written + standIns.filter { standIn in !written.contains { $0.id == standIn.id } }
    }

    /// The groove by its stored name. One this build hasn't got comes back empty and in no meter, so it rests
    /// wherever a groove is asked whether it fits, and keeps its name.
    static func named(_ name: Name) -> DrumGroove {
        all.first { $0.id == name }
            ?? DrumGroove(id: name, title: "", detail: "", beatsPerBar: 0, hits: [], trimDecibels: 0)
    }

    /// The hits as they fall in a bar of `beats`, or `nil` where the groove rests (ADR 0390 D3): its own meter as
    /// written, and for 12/8 also 4/4, its eighths the triplets of four beats. One that goes between 12/8's eighths
    /// stays in 12/8.
    func hits(beatsPerBar beats: Int) -> [Hit]? {
        if beats == beatsPerBar { return hits.isEmpty ? nil : hits }
        guard beatsPerBar == 12, beats == 4, hits.allSatisfy({ $0.place == .onBeat }) else { return nil }
        return hits.map { hit in
            let third = hit.beat % 3
            return Hit(hit.beat / 3, third == 0 ? .onBeat : .thirds(third), hit.sound.piece, hit.sound.strength,
                       bar: hit.bar)
        }
    }

    /// Whether it plays in a meter of `beats` a bar. One that doesn't rests.
    func fits(beatsPerBar beats: Int) -> Bool { hits(beatsPerBar: beats) != nil }

    /// Its meter by name, "4/4", for the Groove page.
    var meterName: String { TimeSignature.presets.first { $0.beats == beatsPerBar }?.name ?? "" }

    /// Every meter it plays in, its own first: "12/8 or 4/4".
    var meterNames: String {
        let others = TimeSignature.presets.filter { $0.beats != beatsPerBar && fits(beatsPerBar: $0.beats) }
        return ([meterName] + others.map(\.name)).joined(separator: " or ")
    }

    /// What the Groove page lists in a meter (ADR 0389 D2): the grooves that play in it, or every one where none do.
    static func choices(beatsPerBar: Int, among grooves: [DrumGroove] = DrumGroove.all) -> [DrumGroove] {
        let here = grooves.filter { $0.fits(beatsPerBar: beatsPerBar) }
        return here.isEmpty ? grooves : here
    }

    /// Every sound any groove plays: what the drums' bank loads.
    static var allSounds: Set<DrumSound> { all.reduce(into: []) { $0.formUnion($1.sounds) } }

    /// The stand-in rock beat (ADR 0361 D1): the closed hi-hat on every eighth, medium on the beats and
    /// soft on the *ands*; the kick hard on 1, medium on 3 and the *and* of 3; the snare hard on 2 and 4.
    static let rock = DrumGroove(
        id: .rock, title: "Rock", detail: "Hi-hat eighths, kick on 1 and 3, snare on 2 and 4", beatsPerBar: 4,
        hits: (0..<4).flatMap { [Hit($0, .onBeat, .hatClosed, .medium), Hit($0, .and, .hatClosed, .soft)] }
            + [Hit(0, .onBeat, .kick, .hard), Hit(2, .onBeat, .kick, .medium), Hit(2, .and, .kick, .medium),
               Hit(1, .onBeat, .snare, .hard), Hit(3, .onBeat, .snare, .hard)],
        trimDecibels: -5.6)

    /// The stand-in jazz swing (ADR 0361 D1): the ride medium on 1 and 3, hard on 2 and 4, soft on the
    /// triplet skip before 3 and before 1; the hi-hat's foot on 2 and 4, a cross-stick on 4; the jazz
    /// kick feathered on every beat.
    static let jazz = DrumGroove(
        id: .jazz, title: "Jazz", detail: "Swung ride, hi-hat on 2 and 4, feathered kick", beatsPerBar: 4,
        hits: [Hit(0, .onBeat, .ride, .medium), Hit(1, .onBeat, .ride, .hard), Hit(1, .thirds(2), .ride, .soft),
               Hit(2, .onBeat, .ride, .medium), Hit(3, .onBeat, .ride, .hard), Hit(3, .thirds(2), .ride, .soft),
               Hit(1, .onBeat, .hatFoot, .medium), Hit(3, .onBeat, .hatFoot, .medium),
               Hit(3, .onBeat, .crossStick, .medium)]
            + (0..<4).map { Hit($0, .onBeat, .kickJazz, .soft) },
        trimDecibels: 10.9)
}
