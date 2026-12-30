import Foundation

/// **One pass of a drill, on its own** (ADR 0414 D2): what Hear plays and Watch walks.
///
/// An up-and-back run that goes straight on leaves its home note off the end, because the next time through
/// starts on it (`RunRepeats.descentIndices`). Played once, nothing follows, and it stopped a note short of
/// where it began. So one pass plays the run's cycle and then its `homeSlots`. A run in a sequence comes home
/// by itself (ADR 0427 D1), and has none.
///
/// Pure, and unit-tested in `FretboardOnePassTests`. The run itself loops as it always has.
extension FretboardDrill {
    /// The slots one pass plays, in order: the cycle, then the way home.
    var onePass: [Int] {
        let cycle = Array(notes.indices)
        guard unevenLengths == nil, let home = homeSlots, home.upperBound <= noteCount else { return cycle }
        return cycle + Array(home)
    }

    /// How long one pass lasts, in beats.
    var onePassInBeats: Double { lengthInBeats + Double(onePass.count - noteCount) / Double(max(1, notesPerBeat)) }

    /// The slot sounding `beats` into one pass. `nil` before it starts.
    func onePassSlot(atBeat beats: Double) -> Int? {
        homeward(atBeat: beats).map { onePass[$0] } ?? activeNoteIndex(atBeat: beats)
    }

    /// Whether the slot sounding `beats` into one pass is the first of the way home. The hand comes to it from the
    /// run's last note, not from the slot before it in the run, so no arrow is drawn into it.
    func onePassComesHome(atBeat beats: Double) -> Bool { homeward(atBeat: beats) == noteCount }

    /// Where in `onePass` `beats` falls, once the cycle is over; `nil` until then. Past the pass's end it stays on the
    /// last slot: whoever walks it hears that the pass is over a moment late, and going round again would light the
    /// run's second note in that moment.
    private func homeward(atBeat beats: Double) -> Int? {
        guard noteCount > 0, beats >= lengthInBeats else { return nil }
        let past = min((beats - lengthInBeats) * Double(max(1, notesPerBeat)), 1_000_000)
        return min(noteCount + Int(past.rounded(.down)), onePass.count - 1)
    }

    /// This drill coming home on the slots from `start`, as many as a rest would have kept (ADR 0367 D2):
    /// `resting` is how many slots the run plays when it rests, before the rest itself.
    func comingHome(from start: Int = 0, resting: Int) -> FretboardDrill {
        guard resting > noteCount else { return self }
        var homing = self
        homing.homeSlots = start..<(start + resting - noteCount)
        return homing
    }
}
