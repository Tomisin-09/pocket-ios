import Foundation

/// A sent song's loops and markers laid over a song the player already has (ADR 0395): which ones, moved by how much,
/// and what that comes to. Values only, so every rule here is tested without a store.
struct LoopsOntoSong: Equatable, Sendable {

    /// A loop, or a marker when `end` is nil, in seconds on the player's recording.
    struct Part: Equatable, Sendable {
        var uid: UUID
        var name: String
        var start: TimeInterval
        var end: TimeInterval?
        var colorIndex: Int?
        var customColorHex: String?
    }

    /// The player's song, read once as the screen opens.
    struct Mine: Equatable, Sendable {
        var title: String
        var duration: TimeInterval
        var downbeat: TimeInterval?
        var loops: [Part]
        var markers: [Part]
        /// It has sections, or a loop that repeats to a section's end, so a new section would change its map.
        var hasMap: Bool
    }

    /// A line of *On your Binta after this*. The id says whose it is: one player's two phones can hold a loop under one
    /// uid, and a list with two equal ids draws wrongly.
    struct Row: Equatable, Sendable, Identifiable {
        var part: Part
        var isTheirs: Bool
        var id: String { (isTheirs ? "sent-" : "mine-") + part.uid.uuidString }
    }

    /// What lands. A loop's `start` and `end` are fractions of the **player's** recording now.
    struct Landing: Equatable, Sendable {
        var loops: [LoopRecord]
        var markers: [MarkerRecord]
    }

    /// The file's song, with each uid once: a file that names one twice keeps the first (`ReceivedSongBuilder.apply`).
    let sent: SongRecord
    let mine: Mine
    let sender: String?
    /// The two recordings differ by enough that the player should hear one before adding them.
    let needsLineUp: Bool
    /// The ones the player has already, by name and place. They start unticked.
    let alreadyMine: Set<UUID>
    /// How far everything has moved, in tenths of a second. More is later.
    private(set) var tenths: Int
    private(set) var picked: Set<UUID>

    init(_ sent: SongRecord, onto mine: Mine, sender: String?) {
        var once = sent, seen: Set<UUID> = []
        once.loops = sent.loops.filter { seen.insert($0.uid).inserted }
        once.markers = sent.markers.filter { seen.insert($0.uid).inserted }
        self.sent = once
        self.mine = mine
        self.sender = sender
        needsLineUp = SongMatch.needsLineUp(theirs: once.duration, mine: mine.duration)
        let lengths = Lengths(theirs: once.duration, mine: mine.duration)
        let tenths = needsLineUp ? Self.startingTenths(once, onto: mine, sender: sender, lengths) : 0
        self.tenths = tenths
        let offset = Double(tenths) / 10

        let loops = once.loops.filter { loop in
            let start = loop.start * lengths.theirs + offset, end = loop.end * lengths.theirs + offset
            return mine.loops.contains {
                SongCopyName.isCopy($0.name, of: loop.name, sender: sender)
                    && abs($0.start - start) <= Self.samePlace && abs(($0.end ?? 0) - end) <= Self.samePlace
            }
        }
        let markers = once.markers.filter { marker in
            mine.markers.contains { mark in
                SongMatch.folded(mark.name) == SongMatch.folded(marker.label)
                    && abs(mark.start - marker.seconds - offset) <= Self.samePlace
            }
        }
        alreadyMine = Set(loops.map(\.uid) + markers.map(\.uid))
        picked = []
        for uid in once.loops.map(\.uid) + once.markers.map(\.uid) where !alreadyMine.contains(uid) && canPick(uid) {
            picked.insert(uid)
        }
    }

    // MARK: - Choosing and moving

    /// Whether it can be ticked. With nothing to line up there's no moving it, so one past the end of the recording
    /// can't.
    func canPick(_ uid: UUID) -> Bool {
        if needsLineUp { return true }
        if let loop = sent.loops.first(where: { $0.uid == uid }) { return place(loop) != nil }
        return sent.markers.first { $0.uid == uid }.map { place($0) != nil } ?? false
    }

    mutating func toggle(_ uid: UUID) {
        guard canPick(uid) else { return }
        if picked.remove(uid) == nil { picked.insert(uid) }
    }

    /// Everything moves together. As far as the two lengths differ, and ten seconds more: past that it's another
    /// recording.
    mutating func move(by step: Int) {
        let furthest = Int((abs(mine.duration - sent.duration) + 10) * 10)
        tenths = (tenths + step).clamped(to: -furthest...furthest)
    }

    // MARK: - Where each one goes

    private var offset: TimeInterval { Double(tenths) / 10 }
    private var lengths: Lengths { Lengths(theirs: sent.duration, mine: mine.duration) }

    /// By seconds, never by fractions, which would stretch a loop with the length of the recording. Held to the
    /// recording, and `nil` when that would cut it to under the shortest loop there is (ADR 0199). One that was shorter
    /// already stays.
    func place(_ loop: LoopRecord) -> (start: TimeInterval, end: TimeInterval)? {
        let start = loop.start * lengths.theirs + offset, end = loop.end * lengths.theirs + offset
        let from = start.clamped(to: 0...lengths.mine), upTo = end.clamped(to: 0...lengths.mine)
        guard upTo - from >= min(WaveformGesture.minLoopSeconds, end - start) - 0.001 else { return nil }
        return (from, upTo)
    }

    /// `nil` off either end of the recording. The section the recording starts in starts with it, as a loop that runs
    /// into the recording is cut to it, so a small move earlier costs nobody their first section.
    func place(_ marker: MarkerRecord) -> TimeInterval? {
        let seconds = marker.seconds + offset
        guard lengths.areKnown else { return seconds }
        if seconds < 0 { return marker.uid == sectionItStartsIn ? 0 : nil }
        return seconds <= lengths.mine ? seconds : nil
    }

    /// The last picked section that would begin before the recording does, unless another begins with it.
    private var sectionItStartsIn: UUID? {
        let sections = sent.markers.filter { picked.contains($0.uid) && ($0.startsSection ?? false) }
        guard !sections.contains(where: { (0..<0.1).contains($0.seconds + offset) }) else { return nil }
        return sections.filter { $0.seconds + offset < 0 }.max { $0.seconds < $1.seconds }?.uid
    }

    /// The sent ones that are ticked and have a place, on the player's recording.
    var theirs: [Part] {
        let loops = sent.loops.filter { picked.contains($0.uid) }.compactMap { loop in
            place(loop).map { Part(uid: loop.uid, name: loop.name, start: $0.start, end: $0.end,
                                   colorIndex: loop.colorIndex, customColorHex: loop.customColorHex) }
        }
        let markers = sent.markers.filter { picked.contains($0.uid) }.compactMap { marker in
            place(marker).map { Part(uid: marker.uid, name: marker.label, start: $0) }
        }
        return loops + markers
    }

    /// The song as it will be: loops by where they start, then markers.
    var rows: [Row] {
        let all = (mine.loops + mine.markers).map { Row(part: $0, isTheirs: false) }
            + theirs.map { Row(part: $0, isTheirs: true) }
        return all.filter { $0.part.end != nil }.sorted { $0.part.start < $1.part.start }
            + all.filter { $0.part.end == nil }.sorted { $0.part.start < $1.part.start }
    }

    /// Ticked, with nowhere to go at this offset, by the end they fall off. Never left off without saying so.
    var leftOff: (start: [String], end: [String]) {
        let loops = sent.loops.filter { picked.contains($0.uid) && place($0) == nil }
            .map { ($0.name, $0.start * lengths.theirs) }
        let markers = sent.markers.filter { picked.contains($0.uid) && place($0) == nil }
            .map { ($0.label, $0.seconds) }
        let off = loops + markers
        return (off.filter { $0.1 + offset < 0 }.map(\.0), off.filter { $0.1 + offset >= 0 }.map(\.0))
    }

    // MARK: - What lands

    func landing() -> Landing {
        let markers = sent.markers.filter { picked.contains($0.uid) }.compactMap { marker -> MarkerRecord? in
            guard let seconds = place(marker) else { return nil }
            var landed = marker
            landed.seconds = seconds
            // The player's own map stays as it is. A section lands as a marker, which they can start one from.
            if mine.hasMap {
                landed.startsSection = false
                landed.sameAsUID = nil
            }
            return landed
        }
        // A repeat runs to a section's end. With a section unticked the one before it is longer, so a repeat would run
        // on through it. One that's off the recording changes nothing: the one before it ends with the recording.
        let sections = sent.markers.filter { $0.startsSection ?? false }
        let keepsRepeats = !mine.hasMap && sections.allSatisfy { picked.contains($0.uid) }
        var taken = mine.loops.map(\.name)
        let loops = sent.loops.filter { picked.contains($0.uid) }.compactMap { loop -> LoopRecord? in
            guard let (start, end) = place(loop) else { return nil }
            var landed = loop
            landed.start = start / lengths.mine
            landed.end = end / lengths.mine
            if !loop.name.trimmingCharacters(in: .whitespaces).isEmpty {
                landed.name = SongCopyName.title(for: loop.name, sender: sender, existing: taken)
                // Only a name this changed: two of the sender's called Riff are still two Riffs here.
                if landed.name != loop.name { taken.append(landed.name) }
            }
            landed.repeatsTo = keepsRepeats ? repeatsTo(loop) : nil
            if !keepsRepeats { landed.repeatsToSectionEnd = false }
            return landed
        }
        return Landing(loops: loops, markers: markers)
    }

    /// How far its repeats run here. Through a section that's past the end of the recording is to the song's end.
    private func repeatsTo(_ loop: LoopRecord) -> String? {
        guard lengths.areKnown, case .through(let uid) = SongMap.RepeatsTo(stored: loop.repeatsTo),
              let section = sent.markers.first(where: { $0.uid == uid }), section.seconds + offset > lengths.mine
        else { return loop.repeatsTo }
        return SongMap.RepeatsTo.songEnd.stored
    }

    // MARK: - Where they start

    /// How near two loops of one name have to be to be one loop.
    private static let samePlace: TimeInterval = 0.5

    /// Both lengths in seconds, one standing in for the other when it isn't known. With neither, a loop's places stay
    /// the fractions they are.
    private struct Lengths {
        let theirs: TimeInterval
        let mine: TimeInterval
        let areKnown: Bool

        init(theirs: TimeInterval, mine: TimeInterval) {
            let known = [mine, theirs].first { $0 > 0 }
            areKnown = known != nil
            self.theirs = theirs > 0 ? theirs : (known ?? 1)
            self.mine = known ?? 1
        }
    }

    /// The first guess: loops they already share, else where each of them put the 1. A longer recording has more before
    /// the music or after it, so it can only start that much later, and a guess past that is somebody's mistake.
    private static func startingTenths(_ sent: SongRecord, onto mine: Mine, sender: String?,
                                       _ lengths: Lengths) -> Int {
        let difference = lengths.mine - lengths.theirs
        let possible = (min(0, difference) - samePlace)...(max(0, difference) + samePlace)
        let ones = [mine.downbeat, sent.downbeatSeconds].compactMap { $0 }
        let guess = [ones.count == 2 ? ones[0] - ones[1] : nil].compactMap { $0 }.first(where: possible.contains)
        let pairs = sent.loops.compactMap { loop -> (offset: TimeInterval, isNamed: Bool)? in
            let length = (loop.end - loop.start) * lengths.theirs
            let twin = mine.loops.first {
                SongCopyName.isCopy($0.name, of: loop.name, sender: sender)
                    && abs(($0.end ?? $0.start) - $0.start - length) <= 0.2
            }
            return twin.map { ($0.start - loop.start * lengths.theirs, !AutoName.isOne($0.name, prefix: "Loop")) }
        }.filter { possible.contains($0.offset) }
        // *Loop 1* is on most songs. With this much room to be wrong in, that name alone says nothing: another loop has
        // to agree, or the two 1s.
        let hasRoom = abs(difference) > 10
        let shared = pairs.filter { pair in
            pair.isNamed || !hasRoom || guess.map { abs($0 - pair.offset) <= samePlace } ?? false
                || pairs.filter { abs($0.offset - pair.offset) <= samePlace }.count > 1
        }.map(\.offset).sorted()
        return (shared.isEmpty ? guess : shared[shared.count / 2]).map { Int(($0 * 10).rounded()) } ?? 0
    }
}

// MARK: - What the screens say

extension LoopsOntoSong {

    /// *+2.4 s*, *−1.2 s*, *0.0 s*.
    var offsetLabel: String {
        let size = String(format: "%.1f s", abs(Double(tenths) / 10))
        return tenths == 0 ? size : (tenths > 0 ? "+" : "\u{2212}") + size
    }

    /// *2.4 seconds later*, for VoiceOver.
    var offsetSpoken: String {
        guard tenths != 0 else { return "Not moved" }
        return String(format: "%.1f seconds %@", abs(Double(tenths) / 10), tenths > 0 ? "later" : "earlier")
    }

    /// *Outro is past the end of your recording, so it’s left off*, or before its start, or one of each.
    var leftOffLine: String? {
        let off = leftOff
        let lines = [Self.leftOff(off.start, "before the start of your recording"),
                     Self.leftOff(off.end, "past the end of your recording")].compactMap { $0 }
        return lines.isEmpty ? nil : lines.joined(separator: " ")
    }

    private static func leftOff(_ names: [String], _ place: String) -> String? {
        guard let first = names.first else { return nil }
        guard names.count == 1 else { return "\(names.count) are \(place), so they’re left off." }
        return "\(first.isEmpty ? "One" : first) is \(place), so it’s left off."
    }

    /// Why there's a second screen. The name is the one the first screen has just given as the sender's own word.
    var lineUpLine: String {
        let whose = sender.map { "\($0)’s recording" } ?? "Their recording"
        let lengths = "\(whose) is \(timecode(sent.duration)) long and yours is \(timecode(mine.duration))"
        return sent.loops.isEmpty
            ? "\(lengths), so the markers may sit in the wrong place. Play one, then move them until it sounds right."
            : "\(lengths), so the loops may start in the wrong place. Play one, then move them until it sounds right."
    }

    /// *2 loops and 2 markers are on your Binta.*
    static func addedLine(loops: Int, markers: Int, title: String) -> String {
        let parts = [(loops, "loop"), (markers, "marker")].filter { $0.0 > 0 }
            .map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return "\(parts.joined(separator: " and ")) \(loops + markers == 1 ? "is" : "are") on your \(title)."
    }

    /// The stretch of the recording to draw around one of them: about twice its length, from 12 seconds to a minute,
    /// and always with room for all of it.
    static func window(around part: Part, in duration: TimeInterval) -> ClosedRange<TimeInterval> {
        let length = (part.end ?? part.start + markerPlays) - part.start
        let width = min(max((length * 2).clamped(to: 12...60), length * 1.25), max(duration, 1))
        let from = (part.start + length / 2 - width / 2).clamped(to: 0...max(0, duration - width))
        return from...(from + width)
    }

    /// How much plays from a marker, which has no end of its own.
    static let markerPlays: TimeInterval = 6

    /// What plays: a loop from its own first moment, however short it is, since that's what is being lined up. A marker
    /// on the last moment of a recording still has something to play.
    static func stretch(of part: Part, in duration: TimeInterval) -> ClosedRange<TimeInterval> {
        if let end = part.end { return part.start...max(end, part.start + 0.1) }
        let end = min(part.start + markerPlays, duration)
        let start = min(part.start, max(0, end - WaveformGesture.minLoopSeconds))
        return start...max(end, start + 0.1)
    }
}
