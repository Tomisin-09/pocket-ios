import Foundation

extension WidgetSnapshot {
    /// What the widget gallery shows before there's a song to show: the starter track, practised yesterday.
    static var example: WidgetSnapshot {
        let bars = (0..<72).map { index -> UInt8 in
            let phrase = 0.45 + 0.35 * sin(Double(index) / 72 * .pi)
            let beat = 0.2 * abs(sin(Double(index) * 1.9))
            return UInt8(min(1, phrase + beat) * 255)
        }
        return WidgetSnapshot(song: LastSong(
            id: "example", title: "Binta", artist: "Jack Trader", practised: .now.addingTimeInterval(-86_400),
            speed: "slowest 75%", spokenSpeed: "Slowest loop at 75 percent", bars: bars,
            loops: [LoopMark(start: 0.28, end: 0.42, slot: 0), LoopMark(start: 0.43, end: 0.51, slot: 1)]))
    }
}
