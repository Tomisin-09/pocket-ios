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

        /// The hi-hat is one instrument: a stroke of it stops the one before (ADR 0361 D7).
        var isHat: Bool { self == .hatClosed || self == .hatFoot }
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

/// A drum groove (ADR 0361 D1): picked, not edited, and nothing but data, a table of hits in one bar.
/// The producer's grooves join these as more tables.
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
    }

    struct Hit: Equatable, Sendable {
        /// The beat of the bar, 0 for the downbeat.
        let beat: Int
        let place: Place
        let sound: DrumSound

        init(_ beat: Int, _ place: Place, _ piece: DrumSound.Piece, _ strength: DrumSound.Strength) {
            self.beat = beat
            self.place = place
            sound = DrumSound(piece, strength)
        }
    }

    let id: Name
    let title: String
    /// What it plays, in a line, for the Groove page.
    let detail: String
    /// The meter it's written in: 4/4 for every groove so far (ADR 0361 D2).
    let beatsPerBar: Int
    let hits: [Hit]
    /// How far the groove is turned up or down, so every groove sounds about as loud as the others
    /// (ADR 0361 D7): measured with BS.1770 loudness on renders from the cut, at 120 BPM.
    let trimDecibels: Double

    /// The trim as a gain.
    var gain: Float { Float(pow(10, trimDecibels / 20)) }

    /// Every sound the groove plays.
    var sounds: Set<DrumSound> { Set(hits.map(\.sound)) }

    static let all: [DrumGroove] = [.rock, .jazz]

    /// The groove by its stored name. One this build hasn't got comes back empty and in no meter, so it rests
    /// wherever a groove is asked whether it fits, and keeps its name.
    static func named(_ name: Name) -> DrumGroove {
        all.first { $0.id == name }
            ?? DrumGroove(id: name, title: "", detail: "", beatsPerBar: 0, hits: [], trimDecibels: 0)
    }

    /// Whether it's written in a meter of `beats` a bar: 4/4 only, for now (ADR 0361 D2). A groove that
    /// doesn't fit doesn't play.
    func fits(beatsPerBar beats: Int) -> Bool { beatsPerBar == beats }

    /// Its meter by name, "4/4", for the Groove page.
    var meterName: String { TimeSignature.presets.first { $0.beats == beatsPerBar }?.name ?? "" }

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
