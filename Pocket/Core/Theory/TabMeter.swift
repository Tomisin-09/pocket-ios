import Foundation

/// A written tab's **time signature**, when it has rhythm (ADR 0341 D9): how many counts a bar holds, what
/// note a count is, and where the first note falls in its bar, so a tab can open on a pickup. `nil` on a
/// tab is *None*: the notes in order, and the bar lines the player places.
///
/// Everything is counted in twelfths of a quarter note (`NoteLength`), whatever the meter: a 4/4 bar is
/// 48 of them, a 6/8 bar 36. Stored on `WrittenTabPayload` as an optional key, which an older build
/// ignores. Pure and SwiftUI-free, so the arithmetic is unit-tested.
struct TabMeter: Codable, Equatable, Hashable, Sendable {
    /// Counts in a bar: the top number.
    var beats: Int
    /// What a count is: the bottom number, 4 or 8.
    var noteValue: Int
    /// Where the first note falls in its bar, in twelfths from the downbeat: 0 for a full first bar,
    /// more for a pickup. Always inside the bar, on an eighth.
    var start: Int = 0

    init(beats: Int, noteValue: Int, start: Int = 0) {
        // Held here, where a huge one used to overflow the bar and stop the app (ADR 0394 D3).
        self.beats = beats.clamped(to: DrillContentLimits.beatsInABar)
        self.noteValue = noteValue == 8 ? 8 : 4
        self.start = 0
        self.start = clampedStart(start)
    }

    init(_ signature: TimeSignature, start: Int = 0) {
        self.init(beats: signature.beats, noteValue: signature.noteValue, start: start)
    }

    private enum CodingKeys: String, CodingKey { case beats, noteValue, start }

    /// Read through `init`, so a stored meter is held to the same rules as a new one, and a `start` left out
    /// is a full first bar: a default on the property alone wouldn't survive the key missing.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(beats: try container.decode(Int.self, forKey: .beats),
                  noteValue: try container.decode(Int.self, forKey: .noteValue),
                  start: try container.decodeIfPresent(Int.self, forKey: .start) ?? 0)
    }

    /// The seven the Rhythm sheet offers, as the metronome offers them.
    static let presets: [TabMeter] = TimeSignature.presets.map { TabMeter($0) }

    /// Twelfths in one count: a quarter's 12, or an eighth's 6.
    var unit: Int { noteValue == 8 ? NoteLength.eighth.twelfths : NoteLength.quarter.twelfths }

    /// Twelfths in a bar.
    var bar: Int { beats * unit }

    /// The signature it is, with its name and feel: *4/4 · Pop · rock*.
    var signature: TimeSignature {
        TimeSignature.forStored(beats: beats, noteValue: noteValue, accentBeats: [0])
    }

    /// *4/4*.
    var name: String { "\(beats)/\(noteValue)" }

    /// The same meter with no pickup: what tells two meters apart in the sheet's list.
    var withoutPickup: TabMeter { TabMeter(beats: beats, noteValue: noteValue) }

    /// Where the beams' groups start in a bar, in twelfths: every quarter in x/4; in x/8, at each of the
    /// signature's accents, so 6/8's eighths beam in threes and 7/8's as four and three.
    var groupStarts: [Int] {
        guard noteValue == 8 else { return Array(stride(from: 0, to: bar, by: NoteLength.quarter.twelfths)) }
        let accents = signature.accentBeats.filter { $0 >= 0 && $0 < beats }
        return (accents.isEmpty ? [0] : accents).sorted().map { $0 * unit }
    }

    /// `start` kept inside the bar, on an eighth.
    func clampedStart(_ start: Int) -> Int {
        let step = NoteLength.eighth.twelfths
        let stepped = (max(0, start) / step) * step
        return min(stepped, bar - step)
    }

    // MARK: - Said in words

    /// Where a note `position` twelfths after the first one falls: *bar 4, beat 4*, *bar 2, the and of 3*,
    /// *bar 1, after beat 2*, or *pickup, beat 4* before bar 1.
    func whereIs(_ position: Int) -> String {
        let absolute = start + max(0, position)
        let barIndex = absolute / bar + (start > 0 ? 0 : 1)
        let inBar = absolute % bar
        let count = inBar / unit + 1
        let remainder = inBar % unit
        let which = barIndex == 0 ? "pickup" : "bar \(barIndex)"
        if remainder == 0 { return "\(which), beat \(count)" }
        if unit == NoteLength.quarter.twelfths, remainder == NoteLength.eighth.twelfths {
            return "\(which), the and of \(count)"
        }
        return "\(which), after beat \(count)"
    }

    /// Whole bars a run `total` twelfths long reaches into, a pickup not counted.
    func bars(spanning total: Int) -> Int {
        guard total > 0 else { return 0 }
        let end = start + total
        return (end + bar - 1) / bar - (start > 0 ? 1 : 0)
    }

    /// How many twelfths the last bar of a run `total` twelfths long is short of full.
    func shortOfBar(_ total: Int) -> Int {
        guard total > 0 else { return 0 }
        return (bar - (start + total) % bar) % bar
    }

    /// A span said in this meter's counts: *½ beat*, *1½ beats* in x/4; *an eighth*, *3 eighths* in x/8.
    func span(_ twelfths: Int) -> String {
        guard noteValue == 8, twelfths % unit == 0 else { return DrillRowRhythm.beats(twelfths) }
        let eighths = twelfths / unit
        return eighths == 1 ? "an eighth" : "\(eighths) eighths"
    }

    /// The *The first note falls on* row: *Beat 1*, *The and of 2*, or in x/8 *Beat 4*.
    var startLabel: String {
        let count = start / unit + 1
        return start % unit == 0 ? "Beat \(count)" : "The and of \(count)"
    }

    /// What the start means: *A full first bar.*, or *A pickup: 1½ beats before bar 1.*
    var startCaption: String {
        start == 0 ? "A full first bar." : "A pickup: \(span(bar - start)) before bar 1."
    }

    /// The Rhythm row's value: *4/4*, or *4/4 · with a pickup*.
    var summary: String { start > 0 ? "\(name) · with a pickup" : name }
}
