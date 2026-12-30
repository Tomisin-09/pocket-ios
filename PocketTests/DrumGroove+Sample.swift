import Foundation
@testable import Pocket

// Written by `python3 -I scripts/test_grooves_from_midi.py --write-sample` (ADR 0390 D5): what the
// converter makes of that file's five grooves, so the Swift it writes is compiled and played.

extension DrumGroove {

    /// rock.mid: one bar of 4/4.
    private static let sampleRock = DrumGroove(
        id: Name("rock"), title: "Rock",
        detail: "A test",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 2, "ms ms ms ms"),
            DrumLane(.snare, per: 1, "- h - h"),
            DrumLane(.kick, per: 2, "h- -- mm --")
        ]),
        trimDecibels: 0, bars: 1, swing: .straight,
        tempo: 105, family: .rockAndFunk, feel: "Like a test")

    /// jazz.mid: one bar of 4/4.
    private static let sampleJazz = DrumGroove(
        id: Name("jazz"), title: "Jazz",
        detail: "A test",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatFoot, per: 1, "- m - m"),
            DrumLane(.ride, per: 3, "m-- h-s m-- h-s"),
            DrumLane(.crossStick, per: 1, "- - - m"),
            DrumLane(.kickJazz, per: 1, "s s s s")
        ]),
        trimDecibels: 0, bars: 1, swing: .straight,
        tempo: 170, family: .rockAndFunk, feel: "Like a test")

    /// slow_blues.mid: one bar of 12/8.
    private static let sampleSlowBlues = DrumGroove(
        id: Name("slow_blues"), title: "Slow blues",
        detail: "A test",
        beatsPerBar: 12,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 1, "m s s m s s m s s m s s"),
            DrumLane(.snare, per: 1, "- - - h - - - - - h - -"),
            DrumLane(.kick, per: 1, "h - - - - - h - - - - -")
        ]),
        trimDecibels: 0, bars: 1, swing: .straight,
        tempo: 171, family: .rockAndFunk, feel: "Like a test")

    /// afrobeats.mid: two bars of 4/4.
    private static let sampleAfrobeats = DrumGroove(
        id: Name("afrobeats"), title: "Afrobeats",
        detail: "A test",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.shaker, per: 4, "msss msss msss msss | msss msss msss msss"),
            DrumLane(.clap, per: 4, "---- h--- ---- h--- | ---- h--- ---s ----"),
            DrumLane(.kick, per: 4, "h--m ---- ---- ---- | h--- ---m ---- ----")
        ]),
        trimDecibels: 0, bars: 2, swing: .light,
        tempo: 102, family: .rockAndFunk, feel: "Like a test")

    /// quick.mid: one bar of 4/4. Its fill is quick_fill.mid.
    private static let sampleQuick = DrumGroove(
        id: Name("quick"), title: "Quick",
        detail: "A test",
        beatsPerBar: 4,
        hits: DrumLane.hits([
            DrumLane(.hatClosed, per: 1, "m m m m"),
            DrumLane(.snare, per: 1, "- h - h"),
            DrumLane(.kick, per: 8, "ms------ -------- ---sms-- -------s")
        ]),
        trimDecibels: 0, bars: 1, swing: .hard,
        tempo: 105, family: .rockAndFunk, feel: "Like a test",
        fill: DrumLane.hits([
            DrumLane(.snare, per: 2, "hm -- -- --"),
            DrumLane(.tomHigh, per: 2, "-- hm -- --"),
            DrumLane(.tomLow, per: 4, "---- ---- h--m ----"),
            DrumLane(.kick, per: 1, "- - - m")
        ]))

    static let sample: [DrumGroove] = [
        sampleRock,
        sampleJazz,
        sampleSlowBlues,
        sampleAfrobeats,
        sampleQuick
    ]
}
