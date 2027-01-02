import Foundation

/// **Which of a song's lines a move has gone over** (ADR 0441): its bars while it plays, and its bars, beats and markers under a
/// finger. Places are fractions of the song, as the waveform's are. Pure, so what's felt can be tested without feeling it.
enum SongLines {
    /// The line gone over on the way from one place to another, in either direction: the last of them, where one step went over
    /// several. `lines` are in order. Reaching a line is going over it; leaving one isn't.
    static func crossed(_ lines: [Double], from old: Double, to new: Double) -> Double? {
        if new > old {
            let last = firstIndex(in: lines) { $0 > new } - 1
            return last >= 0 && lines[last] > old ? lines[last] : nil
        }
        let first = firstIndex(in: lines) { $0 >= new }
        return first < lines.count && lines[first] < old ? lines[first] : nil
    }

    /// Whether the song, playing on from `old`, has come to one of `bars`. A seek isn't playing on, so a step longer than a few frames
    /// of the screen is none of them. A loop going round is: where it starts on the 1, that's felt each time.
    ///
    /// Put on a bar, the song plays from the audio frame before it, which is a hair short. That bar has been left and not come to:
    /// pressing play on it was felt about half the time.
    /// - Parameter aSecond: how much of the song a second is.
    static func reachesBar(_ bars: [Double], from old: Double, to new: Double, loopStart: Double?,
                           aSecond: Double) -> Bool {
        // A frame of the screen is some 16 ms, and a late one a few of those. One of the audio is under a tenth of one.
        let longestStep = aSecond / 4, hair = aSecond / 10_000
        guard new + hair < old else {
            return new > old && new - old <= longestStep && crossed(bars, from: old + hair, to: new + hair) != nil
        }
        guard let loopStart, new + hair >= loopStart, new - loopStart <= longestStep else { return false }
        return crossed(bars, from: loopStart - 1e-6, to: new + hair) != nil
    }

    /// Where the first line is that `isPast` is true of, or how many there are. Halving, because this is asked every frame.
    private static func firstIndex(in lines: [Double], where isPast: (Double) -> Bool) -> Int {
        var low = 0, high = lines.count
        while low < high {
            let middle = (low + high) / 2
            if isPast(lines[middle]) { high = middle } else { low = middle + 1 }
        }
        return low
    }
}

/// **What a finger feels as it drags the playhead over a song** (ADR 0441).
struct DragDetents: Equatable {
    enum Feel { case landmark, line }

    /// Markers, and where loops start and end.
    let landmarks: [Double]
    /// The beats, or the bars, or neither: whichever stand far enough apart on the screen to be told apart.
    let lines: [Double]

    /// The most lines on the screen at once that a finger can count: about one to every 15 points of a phone.
    static let mostOnScreen = 24.0

    /// `visible` is how much of the song the waveform shows, 1 for all of it.
    init(landmarks: [Double], beats: [BeatGrid.Beat] = [], visible: Double = 1) {
        self.landmarks = landmarks.sorted()
        let all = beats.map(\.fraction), bars = beats.filter(\.isDownbeat).map(\.fraction)
        lines = [all, bars].first { Self.onScreen($0, visible: visible) <= Self.mostOnScreen } ?? []
    }

    /// What the last of a drag's steps went over. A marker on a bar line is the marker.
    func felt(from old: Double, to new: Double) -> Feel? {
        if SongLines.crossed(landmarks, from: old, to: new) != nil { return .landmark }
        return SongLines.crossed(lines, from: old, to: new) == nil ? nil : .line
    }

    private static func onScreen(_ lines: [Double], visible: Double) -> Double {
        guard let first = lines.first, let last = lines.last, last > first else { return 0 }
        return visible * Double(lines.count - 1) / (last - first)
    }
}
