import Foundation

/// **Repeat** in *Name the notes* (ADR 0373 D1–D4): the phrase a chip tap plays, again and again, with a gap
/// to play it back in, following the note being named. The switch is an app setting
/// (`AppSettings.Key.namingRepeat`); this is the cycle's state, which the sheet's task runs. Pure and
/// SwiftUI-free, so when it plays, waits and rests is unit-tested.
struct NamingRepeat: Equatable {

    /// How the next phrase starts.
    enum Start: Equatable {
        /// At once: a chip tapped, or Repeat switched on.
        case now
        /// After `pause`: naming moved on, or the loop or *Missed a note?* stopped, so the finger is off the
        /// screen before the next note sounds (D3, D4).
        case afterAPause
    }

    /// The note it plays: the one being named.
    private(set) var note: Int
    /// False while it rests: when the sheet opens, and from the moment every note is named (D5). The switch
    /// stays as it was set, and a chip tap starts it again.
    private(set) var isRunning = false
    private(set) var start = Start.afterAPause
    /// Bumped by every change, so the sheet's task starts over even when the note and the start are as they
    /// were: a chip tapped twice plays twice.
    private(set) var serial = 0

    init(note: Int) { self.note = note }

    /// A chip tapped, or Repeat switched on: `note` now, and round from there (D1, D3).
    mutating func play(_ note: Int) {
        change(note: note, start: .now, running: true)
    }

    /// The note being named changed without a chip tap: a note placed, a name by ear, *Muted*, *Next unnamed*,
    /// ↶ or a correction (D3). Running, it follows after the pause. Resting, it wakes only while a note is
    /// still unnamed: once every one is named, only a chip tap starts it (D5). The note a chip tap has just
    /// asked for isn't a move, so `play` isn't undone by the move it causes.
    mutating func moved(to note: Int, unnamedLeft: Bool) {
        guard note != self.note else { return }
        guard isRunning || unnamedLeft else {
            self.note = note
            return
        }
        change(note: note, start: .afterAPause, running: true)
    }

    /// Every note is named (D5): nothing more plays after the phrase sounding now.
    mutating func rest() {
        change(note: note, start: .afterAPause, running: false)
    }

    /// The loop, or *Missed a note?*, has the sound (D4). When it stops, the note being named comes back
    /// after the pause, not at once.
    mutating func giveWay() {
        start = .afterAPause
    }

    private mutating func change(note: Int, start: Start, running: Bool) {
        self.note = note
        self.start = start
        isRunning = running
        serial += 1
    }

    // MARK: - Timing

    /// The pause between a move and the next note's phrase (D3): long enough for the finger to leave the
    /// screen, short enough that the note follows the move.
    static let pause: TimeInterval = 0.35

    /// The shortest gap (D2). A note's slice is 0.35 s, much too short to play it back in.
    static let shortestGap: TimeInterval = 1.4

    /// How long the phrase from `first` to `last` (song seconds) lasts in the room: its stretch of the song
    /// as `AudioSlice.window` cuts it, at `rate` (× of the record's speed). Slowed down, it lasts longer.
    static func playedLength(from first: TimeInterval, to last: TimeInterval, duration: TimeInterval,
                             rate: Double) -> TimeInterval {
        let song = AudioSlice.window(from: first, to: last, duration: duration)?.length ?? AudioSlice.length
        return song / max(rate, 0.01)
    }

    /// The gap after a phrase (D2): as long as the phrase took to play, never under `shortestGap`. Not
    /// capped, so *Up to the note* leaves as long to play it back as it took to hear (ADR 0300 D2).
    static func gap(afterPlaying played: TimeInterval) -> TimeInterval {
        max(shortestGap, played)
    }
}
