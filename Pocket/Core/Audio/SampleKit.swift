#if DEBUG
import Foundation

/// One sound's recordings, by how hard each was played and which take it is (ADR 0327): every
/// `kick_*` file, or every `g3_*`. A beat asks the kit for a level and gets a file back.
///
/// The level a beat plays at comes from the metronome's own vocabulary: an **accent** plays the hard
/// take, a plain **beat** the medium one, a **ghost** the soft one, which is the brief's three levels
/// matched to the beat row's three sounding states. A kit missing a level plays the nearest one it
/// has, as recorded: the audition is for hearing the files as they are, so nothing is turned up or
/// down to stand in for a take that wasn't sent. Alternate takes of a level take turns, which is the
/// point of recording them: a repeated hi-hat that never repeats exactly.
///
/// Pure, so the choice is unit-tested; the files are named by id.
struct SampleKit: Equatable, Sendable {

    struct Member: Equatable, Sendable {
        let id: String
        let layer: SampleName.Layer?
        let take: Int?
    }

    let members: [Member]

    /// The layers a level reaches for, nearest first. A medium beat prefers the hard take to the soft
    /// one: a beat that sounds too strong is easier to hear past than one that goes missing.
    static func preference(for level: ClickLevel) -> [SampleName.Layer] {
        switch level {
        case .accent: [.hard, .medium, .soft]
        case .beat: [.medium, .hard, .soft]
        case .ghost, .subdivision: [.soft, .medium, .hard]
        }
    }

    /// The files a level plays from, takes in order, and the layer they are, or `nil` for an empty
    /// kit. Files without a layer (a muted strum, a name the brief doesn't use) answer every level
    /// that no layered file does.
    func files(for level: ClickLevel) -> (layer: SampleName.Layer?, ids: [String])? {
        for layer in Self.preference(for: level) {
            let ids = takes(at: layer)
            if !ids.isEmpty { return (layer, ids) }
        }
        let unlayered = takes(at: nil)
        return unlayered.isEmpty ? nil : (nil, unlayered)
    }

    private func takes(at layer: SampleName.Layer?) -> [String] {
        members.filter { $0.layer == layer }
            .sorted { ($0.take ?? 0, $0.id) < ($1.take ?? 0, $1.id) }
            .map(\.id)
    }

    /// Which take plays next, counted per layer, so two medium takes alternate on medium beats
    /// whatever plays between them.
    struct Playhead: Equatable, Sendable {
        private var counts: [SampleName.Layer?: Int] = [:]

        mutating func next(in kit: SampleKit, level: ClickLevel) -> String? {
            guard let (layer, ids) = kit.files(for: level) else { return nil }
            let count = counts[layer, default: 0]
            counts[layer] = count + 1
            return ids[count % ids.count]
        }
    }
}

/// What a recording plays on, against a 4/4 click (ADR 0327). Each answers a question about the files:
/// whether a hit lands on the beat, how a hat sounds in eighths, how the three levels sit together,
/// how long a note rings.
enum AuditionRhythm: String, CaseIterable, Identifiable, Sendable {
    /// Every beat, the hard take on 1.
    case everyBeat
    /// Once a bar, the medium take, so a held note rings out.
    case downbeat
    /// Beats 2 and 4, the medium take.
    case backbeat
    /// Eighth notes: medium on the beat, soft between.
    case eighths
    /// Hard, medium, soft, then a rest: the three levels side by side.
    case levels

    var id: String { rawValue }

    static let beatsPerBar = 4

    var label: String {
        switch self {
        case .everyBeat: "Every beat"
        case .downbeat: "Beat 1"
        case .backbeat: "2 & 4"
        case .eighths: "Eighths"
        case .levels: "Hard, medium, soft"
        }
    }

    var ticksPerBeat: Int { self == .eighths ? 2 : 1 }
    var ticksPerBar: Int { ticksPerBeat * Self.beatsPerBar }

    /// The level the recording plays at on tick `tick` of the bar (0 is the downbeat), or `nil` for no
    /// hit there.
    func level(atTick tick: Int) -> ClickLevel? {
        let tick = ((tick % ticksPerBar) + ticksPerBar) % ticksPerBar
        switch self {
        case .everyBeat: return tick == 0 ? .accent : .beat
        case .downbeat: return tick == 0 ? .beat : nil
        case .backbeat: return tick % 2 == 1 ? .beat : nil
        case .eighths: return tick % 2 == 0 ? .beat : .ghost
        case .levels:
            let row: [ClickLevel?] = [.accent, .beat, .ghost, nil]
            return row[tick]
        }
    }
}
#endif

#if DEBUG
/// The recordings the audition lists together and plays as one kit (ADR 0327): every file of one piece
/// in one format. Files of a piece delivered in two formats (a WAV and its AAC conversion) are two
/// groups, so each plays in time as itself and the two can be heard one after the other.
struct SampleGroup: Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    /// File names, soft to hard, then by take.
    let files: [String]
    let kit: SampleKit

    /// Group `fileNames` in the brief's order: the kit, then the guitar notes low to high, the muted
    /// strums, the keys notes low to high, and any name the brief doesn't use last.
    static func groups(fileNames: [String]) -> [SampleGroup] {
        let named = fileNames.map { (file: $0, name: SampleName(fileName: $0), container: container(of: $0)) }
        let byKey = Dictionary(grouping: named) { "\($0.name.piece)|\($0.container)" }
        let containersByPiece = Dictionary(grouping: named, by: \.name.piece).mapValues { Set($0.map(\.container)) }
        return byKey.map { key, files in
            let first = files[0]
            let suffix = (containersByPiece[first.name.piece]?.count ?? 0) > 1 ? " (\(first.container))" : ""
            let ordered = files.sorted { lhs, rhs in
                (layerRank(lhs.name.layer), lhs.name.take ?? 0, lhs.file)
                    < (layerRank(rhs.name.layer), rhs.name.take ?? 0, rhs.file)
            }
            return SampleGroup(
                id: key, title: first.name.title + suffix, files: ordered.map(\.file),
                kit: SampleKit(members: ordered.map { .init(id: $0.file, layer: $0.name.layer, take: $0.name.take) }))
        }
        .sorted { lhs, rhs in
            let left = SampleName(fileName: lhs.files[0])
            let right = SampleName(fileName: rhs.files[0])
            return (order(of: left), left.piece, formatRank(lhs.files[0]), lhs.id)
                < (order(of: right), right.piece, formatRank(rhs.files[0]), rhs.id)
        }
    }

    private static func container(of file: String) -> String { (file as NSString).pathExtension.uppercased() }

    /// The brief's WAV before any conversion of it.
    private static func formatRank(_ file: String) -> Int { container(of: file) == "WAV" ? 0 : 1 }

    private static func layerRank(_ layer: SampleName.Layer?) -> Int {
        guard let layer else { return 3 }
        return SampleName.Layer.allCases.firstIndex(of: layer) ?? 3
    }

    /// Drums in the brief's order, then guitar notes by pitch, the muted strums, keys notes by pitch,
    /// then the rest.
    private static func order(of name: SampleName) -> Int {
        switch name.kind {
        case .drum(let piece): SampleName.drumOrder.firstIndex(of: piece) ?? 0
        case .note(let midi): 100 + midi
        case .mute(let direction): direction == "down" ? 300 : 301
        case .keys(let midi): 400 + midi
        case .unknown: 600
        }
    }
}
#endif
