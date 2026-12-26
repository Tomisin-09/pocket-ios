import Foundation

/// **One pass of a drill, on its own** (ADR 0414 D2): what Hear plays and Watch walks.
///
/// An up-and-back run that goes straight on leaves its home note off the end, because the next time through
/// starts on it (`RunRepeats.descentIndices`). Played once, nothing follows, and it stopped a note short of
/// where it began. So one pass plays the run's cycle and then its `homeSlots`.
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

    /// The slot sounding `beats` into one pass. `nil` before it starts; past its end, the cycle again.
    func onePassSlot(atBeat beats: Double) -> Int? {
        guard beats >= lengthInBeats, beats < onePassInBeats else { return activeNoteIndex(atBeat: beats) }
        let step = Int(((beats - lengthInBeats) * Double(max(1, notesPerBeat))).rounded(.down))
        let pass = onePass
        return pass[min(noteCount + step, pass.count - 1)]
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
