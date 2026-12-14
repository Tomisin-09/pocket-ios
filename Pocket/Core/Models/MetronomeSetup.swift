import Foundation

/// What one beat of the bar sounds as (ADR 0325): the four states 1.7's beat row cycles through,
/// Accent → Beat → Ghost → Off. Stored by raw value; a state this build doesn't know (a later
/// build's) reads as a plain beat rather than failing the whole setup.
enum BeatState: String, CaseIterable, Sendable {
    case accent, beat, ghost, off

    init(storage raw: String) { self = BeatState(rawValue: raw) ?? .beat }

    /// The click it sounds as; `nil` for a beat that doesn't sound.
    var clickLevel: ClickLevel? {
        switch self {
        case .accent: return .accent
        case .beat: return .beat
        case .ghost: return .ghost
        case .off: return nil
        }
    }

    /// A meter's own beats: accented where its accent pattern says, plain everywhere else. What every
    /// exercise saved before ADR 0325 plays, and what a new meter starts from.
    static func defaults(for signature: TimeSignature) -> [BeatState] {
        (0..<max(1, signature.beats)).map { signature.isAccented(beatInBar: $0) ? .accent : .beat }
    }
}

/// **The metronome's setup, as one stored value** (ADR 0325): everything 1.7 adds to how the click
/// sounds, kept on an exercise as one optional JSON payload rather than a column per setting.
///
/// Slice 1 stores the **beat row** and slice 2 its **grouping** (ADR 0326). A metronome preset adds the
/// **subdivision**, the **swing** and the **band** (ADR 0364). An exercise keeps the subdivision and the
/// swing too, set from its Backing section's Click row (ADR 0365), and the band from its Band row
/// (ADR 0368), without the chords. The meter itself (`beatsPerBar`, `noteValue`) stays in its own columns,
/// so its name survives any edit to the beats, and `accentBeats` keeps being written for builds that
/// know nothing of this value. Each field is optional and decoded with `decodeIfPresent`: a missing key
/// must never fail the decode, because a failed decode loses every setting at once.
struct MetronomeSetup: Equatable, Sendable {
    /// What each beat of the bar sounds as, downbeat first. `nil` plays the meter's own accents.
    var beats: [BeatState]?
    /// How the bar's beats group (ADR 0326), e.g. `[2, 2, 3]`. `nil` is the meter's own grouping.
    var grouping: [Int]?
    /// The click's subdivision (ADR 0364 D3; an exercise's, ADR 0365). `nil` is none.
    var subdivision: Subdivision?
    /// The swing (ADR 0364 D3; an exercise's, ADR 0365). `nil` is straight.
    var swing: Swing?
    /// The band, kept whole (ADR 0364 D1, D2). `nil` in a preset saved before 0364, which loads as the
    /// click alone (D4), and in an exercise whose band is the one it started with (ADR 0368 D10).
    var band: BandSetup?

    init(beats: [BeatState]? = nil, grouping: [Int]? = nil, subdivision: Subdivision? = nil,
         swing: Swing? = nil, band: BandSetup? = nil) {
        self.beats = beats
        self.grouping = grouping
        self.subdivision = subdivision == Subdivision.none ? nil : subdivision
        self.swing = swing == .straight ? nil : swing
        self.band = band
    }

    /// Nothing set: the exercise plays exactly as one saved before ADR 0325.
    var isEmpty: Bool { beats == nil && grouping == nil && subdivision == nil && swing == nil && band == nil }

    /// The beats to play under `signature`: the stored row when it fits the meter, else the meter's
    /// own. A row of the wrong length (the meter's columns edited by a build that doesn't know this
    /// value) is not stretched to fit; the meter wins.
    func beatStates(for signature: TimeSignature) -> [BeatState] {
        guard let beats, beats.count == signature.beats else { return BeatState.defaults(for: signature) }
        return beats
    }

    /// The grouping to play under `signature`: the stored one when it divides the meter's bar, else
    /// the meter's own. Checked against the meter, not the row, because a later build (or an older one
    /// writing the meter's columns) may have changed the meter under it (ADR 0325 D7).
    func grouping(for signature: TimeSignature) -> [Int] {
        guard let grouping, signature.fits(grouping) else { return signature.defaultGrouping }
        return grouping
    }

    /// The setup for a beat row and grouping played under `signature`: each left out when it's the
    /// meter's own, so an exercise that was never edited stores nothing.
    static func storing(_ states: [BeatState], grouping: [Int]? = nil,
                        for signature: TimeSignature) -> MetronomeSetup {
        let grouping = grouping.flatMap { signature.fits($0) ? $0 : nil }
        return MetronomeSetup(beats: states == BeatState.defaults(for: signature) ? nil : states,
                              grouping: grouping == signature.defaultGrouping ? nil : grouping)
    }

    /// The accented beats of a row, for the `accentBeats` column older builds read. Never empty: a row
    /// with no accent still tells them its downbeat.
    static func accentBeats(of states: [BeatState]) -> [Int] {
        let accents = states.indices.filter { states[$0] == .accent }
        return accents.isEmpty ? [0] : accents
    }
}

extension MetronomeSetup: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case beats, grouping, subdivision, swing, band
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        beats = try container.decodeIfPresent([String].self, forKey: .beats)?.map(BeatState.init(storage:))
        // `try?`: a grouping a later build wrote in another shape loses only the grouping, not the row.
        // The same for each field after it: one this build can't read loses only itself.
        grouping = (try? container.decodeIfPresent([Int].self, forKey: .grouping)) ?? nil
        let subdivision = ((try? container.decodeIfPresent(String.self, forKey: .subdivision)) ?? nil)
            .flatMap(Subdivision.init(rawValue:))
        self.subdivision = subdivision == Subdivision.none ? nil : subdivision
        let swing = ((try? container.decodeIfPresent(String.self, forKey: .swing)) ?? nil)
            .flatMap(Swing.init(rawValue:))
        self.swing = swing == .straight ? nil : swing
        band = (try? container.decodeIfPresent(BandSetup.self, forKey: .band)) ?? nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(beats?.map(\.rawValue), forKey: .beats)
        try container.encodeIfPresent(grouping, forKey: .grouping)
        try container.encodeIfPresent(subdivision?.rawValue, forKey: .subdivision)
        try container.encodeIfPresent(swing?.rawValue, forKey: .swing)
        try container.encodeIfPresent(band, forKey: .band)
    }
}

// MARK: - The stored payload

extension MetronomeSetup {
    /// Decode a stored payload; `nil` when there is none or it can't be read.
    static func decoding(_ data: Data?) -> MetronomeSetup? {
        guard let data else { return nil }
        // Held to what a bar can be (ADR 0356 D7): the one door every stored beat row comes through.
        return (try? JSONDecoder().decode(MetronomeSetup.self, from: data))?.held
    }

    /// The payload to store for `setup`, written **over** `existing` so every key this build doesn't
    /// know survives: a later build's drone or groove must not be lost because this build changed the
    /// beats. Keys this build owns are replaced, including by their absence. `nil` when nothing is
    /// left to store.
    static func payload(_ setup: MetronomeSetup?, over existing: Data?) -> Data? {
        var object: [String: JSONValue] = [:]
        if case let .object(stored)? = JSONValue.decoding(existing) {
            let owned = Set(CodingKeys.allCases.map(\.stringValue))
            object = stored.filter { !owned.contains($0.key) }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        if let setup, case let .object(fresh)? = JSONValue.decoding(try? encoder.encode(setup)) {
            object.merge(fresh) { _, new in new }
        }
        guard !object.isEmpty else { return nil }
        return try? encoder.encode(JSONValue.object(object))
    }
}
