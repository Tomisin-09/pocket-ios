import Foundation

/// **What a take is a take of** (ADR 0397 D1). Two that share it can be heard one beside the other.
///
/// What it was recorded against, by that thing's own `uid`. A take outlives its loop or exercise (ADR 0151), and one
/// that did has only the caption written as it was recorded to go by. Those are kept with each other, and never with
/// something living that happens to have the same name.
enum TakeSubject: Hashable {
    case loop(UUID)
    case exercise(UUID)
    case song(String)
    /// Recorded at the metronome, whose takes are one list (ADR 0287).
    case metronome
    case gone(String)
}

extension Recording {
    /// `nil` for a take recorded against nothing, and for one whose owner went before captions were kept.
    var subject: TakeSubject? {
        switch ownerKind {
        case .loop: loop.map { .loop($0.uid) }
        case .exercise: exercise.map { .exercise($0.uid) }
        case .song: song.map { .song($0.sourceID) }
        case .metronome: .metronome
        case .standalone: nil
        case .none: ownerLabelAtTake.map(TakeSubject.gone)
        }
    }

    /// Those of `takes` that are of the same thing as this one, newest first. Not one with nothing in it, and none at
    /// all where this one has nothing to play.
    ///
    /// `isHere` says whether a take's recording is on this phone. A backup made without recordings brings every take
    /// back as its row and its length, and those are the oldest ones: the very ones this would offer (D1).
    func others(in takes: [Recording], isHere: (String) -> Bool) -> [Recording] {
        guard let subject, isHere(fileName) else { return [] }
        return takes.filter { $0.uid != uid && $0.duration > 0 && $0.subject == subject && isHere($0.fileName) }
            .sorted { $0.createdAt > $1.createdAt }
    }
}

/// One of the takes on the *Then and now* screen, copied out of the store as it opens: a deleted take can't be read,
/// and this screen can still be up when one goes.
struct TakeSide: Identifiable, Equatable {
    let id: UUID
    let fileName: String
    let name: String
    let recorded: Date
    let length: TimeInterval
    /// The click it was played to, for one recorded at the metronome (ADR 0287).
    var click: String?
    var label = NowPlayingLabel(title: "Take", subtitle: "")
}

extension TakeSide {
    @MainActor
    init(_ take: Recording) {
        self.init(id: take.uid, fileName: take.fileName, name: take.displayTitle, recorded: take.createdAt,
                  length: take.duration, click: take.metronomeContext?.summary, label: take.lockScreenLabel)
    }
}

/// **Two takes, the earlier first** (ADR 0397 D2), and where each one's playhead was left.
struct TakePair: Equatable {
    private(set) var earlier: TakeSide
    private(set) var later: TakeSide
    private var places: [UUID: TimeInterval] = [:]
    /// How long each one's file is, once it has been played. The length kept with a take can be a moment longer.
    private var lengths: [UUID: TimeInterval] = [:]

    init(_ one: TakeSide, _ other: TakeSide) {
        (earlier, later) = one.recorded <= other.recorded ? (one, other) : (other, one)
    }

    /// Which of `others` to offer beside `take`: the first ever recorded, or the latest where `take` is that first
    /// one. The two furthest apart have the most to tell.
    static func offer(beside take: TakeSide, from others: [TakeSide]) -> TakeSide? {
        guard let first = others.min(by: { $0.recorded < $1.recorded }) else { return nil }
        return take.recorded < first.recorded ? others.max { $0.recorded < $1.recorded } : first
    }

    /// Put `other` where `side` was. The earlier of the two still comes first.
    mutating func replace(_ side: TakeSide, with other: TakeSide) {
        let kept = side.id == earlier.id ? later : earlier
        let (left, known) = (places, lengths)
        self = TakePair(kept, other)
        (places, lengths) = (left, known)
    }

    // MARK: - Each one's own place (D3)

    func place(of side: TakeSide) -> TimeInterval { places[side.id] ?? 0 }

    mutating func leave(_ side: TakeSide, at time: TimeInterval, of length: TimeInterval? = nil) {
        places[side.id] = max(0, time)
        if let length { lengths[side.id] = length }
    }

    /// Where it starts again: where it was left, or its beginning if it had run out.
    func start(of side: TakeSide) -> TimeInterval {
        let place = place(of: side)
        return place >= (lengths[side.id] ?? side.length) - 0.05 ? 0 : place
    }

    mutating func startOver() { places = [:] }
}
