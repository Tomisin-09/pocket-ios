import CoreGraphics
import Foundation

/// What a row of notes with lengths draws for its rhythm (ADR 0341 D2, D3, D9): where the bar lines fall,
/// which notes are beamed together, where a triplet's 3 goes, and how short the last bar is. Draw your own's
/// row, and a written tab's strip and staff once it has a time signature. Just enough to read the rhythm;
/// not an engraver. Pure and SwiftUI-free, so the rules are unit-tested.
struct DrillRowRhythm: Equatable, Sendable {
    /// Each slot's length in twelfths of a beat.
    let lengths: [Int]
    /// Which slots are notes; a rest has no stem and breaks a beam.
    let isNote: [Bool]
    /// Twelfths in a bar.
    let bar: Int
    /// Where each slot starts, in twelfths from the first, with the end of the run after the last.
    let starts: [Int]
    /// Where the first slot falls in its bar, in twelfths: 0, or a written tab's pickup (D9).
    let offset: Int
    /// Where a beam's group starts in a bar, in twelfths: every beat, or a written tab's 6/8 in threes.
    let groupStarts: [Int]

    /// Draw your own's: `beatsPerBar` quarters to a bar, beamed by the beat, from the downbeat.
    init(lengths: [Int], isNote: [Bool], beatsPerBar: Int) {
        let bar = NoteLength.twelfthsPerBeat * max(1, beatsPerBar)
        self.init(lengths: lengths, isNote: isNote, bar: bar, offset: 0,
                  groupStarts: Array(stride(from: 0, to: bar, by: NoteLength.twelfthsPerBeat)))
    }

    /// A written tab's (D9): its meter's bar and beam groups, from where its first note falls.
    init(lengths: [Int], isNote: [Bool], meter: TabMeter) {
        self.init(lengths: lengths, isNote: isNote, bar: meter.bar, offset: meter.start,
                  groupStarts: meter.groupStarts)
    }

    private init(lengths: [Int], isNote: [Bool], bar: Int, offset: Int, groupStarts: [Int]) {
        self.lengths = lengths
        self.isNote = lengths.indices.map { isNote.indices.contains($0) && isNote[$0] }
        self.bar = max(1, bar)
        self.offset = max(0, offset)
        self.groupStarts = groupStarts.isEmpty ? [0] : groupStarts.sorted()
        var starts = [0]
        for length in lengths { starts.append(starts[starts.count - 1] + length) }
        self.starts = starts
    }

    /// The run's length in twelfths.
    var total: Int { starts[starts.count - 1] }

    /// Whether a bar line goes before slot `index` (`lengths.count` is the end, where the + is): when the
    /// slot starts in a later bar than the slot before it. A note that runs over a bar line isn't split; the
    /// line falls before the first slot that starts past it.
    func barLine(before index: Int) -> Bool {
        guard index > 0, starts.indices.contains(index) else { return false }
        return (offset + starts[index]) / bar > (offset + starts[index - 1]) / bar
    }

    /// Whether slot `index` and the slot after it share a beam: both notes shorter than a beat, in the same
    /// beat (or the same group of a bar in eighths).
    func beamed(_ index: Int) -> Bool {
        guard index >= 0, index + 1 < lengths.count, beamable(index), beamable(index + 1) else { return false }
        return group(of: index) == group(of: index + 1)
    }

    /// Whether slot `index` and the one after it share a second beam: two sixteenths beamed together.
    func doubleBeamed(_ index: Int) -> Bool {
        beamed(index) && lengths[index] == NoteLength.sixteenth.twelfths
            && lengths[index + 1] == NoteLength.sixteenth.twelfths
    }

    /// Whether slot `index` is a note shorter than a beat that shares a beam with neither neighbour, and so
    /// takes a flag.
    func flagged(_ index: Int) -> Bool {
        beamable(index) && !beamed(index) && !beamed(index - 1)
    }

    /// Whether slot `index` is a note: it has a stem.
    func stemmed(_ index: Int) -> Bool {
        isNote.indices.contains(index) && isNote[index]
    }

    /// Whether the triplet 3 goes under slot `index`: the middle of a beat's three, the triplet that starts
    /// a third of the way in.
    func tripletMark(_ index: Int) -> Bool {
        lengths.indices.contains(index) && lengths[index] == NoteLength.triplet.twelfths
            && (offset + starts[index]) % NoteLength.twelfthsPerBeat == NoteLength.triplet.twelfths
    }

    /// How many twelfths the last bar is short of full, 0 when it's full or there's nothing.
    var shortOfBar: Int {
        guard total > 0 else { return 0 }
        return (bar - (offset + total) % bar) % bar
    }

    /// `twelfths` as the header says it: *½ beat*, *1 beat*, *1¾ beats*. A fraction outside quarters and
    /// thirds (a sixteenth and a triplet in one beat) is said in twelfths.
    static func beats(_ twelfths: Int) -> String {
        number(twelfths) + (twelfths > NoteLength.twelfthsPerBeat ? " beats" : " beat")
    }

    /// `twelfths` as a number of beats alone: *½*, *1*, *1¾*, what a rest's chip says under it.
    static func number(_ twelfths: Int) -> String {
        let whole = twelfths / NoteLength.twelfthsPerBeat
        let part = twelfths % NoteLength.twelfthsPerBeat
        let fractions = [3: "¼", 4: "⅓", 6: "½", 8: "⅔", 9: "¾"]
        let fraction: String
        if part == 0 {
            fraction = ""
        } else if let named = fractions[part] {
            fraction = named
        } else {
            fraction = whole > 0 ? " \(part)/12" : "\(part)/12"
        }
        return whole > 0 ? "\(whole)\(fraction)" : fraction
    }

    /// The beams and flags under the slots whose stems end at `ends`, by slot: the first beam at the stem's
    /// end, a sixteenth's second `gap` above it. A note beamed to neither side gets a short flag; a sixteenth
    /// beamed only by the first beam gets a short second one, towards the note it's beamed to. A beam to a
    /// slot not in `ends` (on another row of a staff) isn't drawn. Where the strip, the staff and the PDF
    /// all get theirs, so the three can't drift.
    func beamRects(ends: [Int: CGPoint], beam: CGFloat = 3, gap: CGFloat = 2, flag: CGFloat = 8) -> [CGRect] {
        var rects: [CGRect] = []
        for (slot, end) in ends.sorted(by: { $0.key < $1.key }) where stemmed(slot) {
            let first = end.y - beam
            let second = first - gap - beam
            let sixteenth = lengths[slot] == NoteLength.sixteenth.twelfths
            if beamed(slot), let next = ends[slot + 1] {
                let span = next.x - end.x
                rects.append(CGRect(x: end.x, y: first, width: span, height: beam))
                if doubleBeamed(slot) { rects.append(CGRect(x: end.x, y: second, width: span, height: beam)) }
            }
            if flagged(slot) {
                rects.append(CGRect(x: end.x, y: first, width: flag, height: beam))
                if sixteenth { rects.append(CGRect(x: end.x, y: second, width: flag, height: beam)) }
            } else if sixteenth, !doubleBeamed(slot), !doubleBeamed(slot - 1) {
                let left = beamed(slot) ? end.x : end.x - flag
                rects.append(CGRect(x: left, y: second, width: flag, height: beam))
            }
        }
        return rects
    }

    private func beamable(_ index: Int) -> Bool {
        stemmed(index) && lengths[index] < NoteLength.twelfthsPerBeat
    }

    /// The bar and the group of it slot `index` starts in, as one number.
    private func group(of index: Int) -> Int {
        let position = offset + starts[index]
        let inBar = position % bar
        let group = groupStarts.lastIndex { $0 <= inBar } ?? 0
        return (position / bar) * (groupStarts.count + 1) + group
    }
}
