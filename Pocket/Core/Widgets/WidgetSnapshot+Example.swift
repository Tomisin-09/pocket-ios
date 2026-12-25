import Foundation

extension WidgetSnapshot.Reminders {
    /// The starter routine, at half past seven every morning.
    static func example(isLocked: Bool) -> Self {
        let everyMorning = PracticeReminderPlan.Schedule(isOn: true, weekdays: Set(PracticeReminderPlan.weekdayRange),
                                                         hour: 7, minute: 30)
        return Self(routines: [WidgetSnapshot.RemindedRoutine(
            id: UUID(), name: "Morning Routine", size: "6 blocks, about 8 minutes", shortSize: "6 blocks, ~8 min",
            symbols: ["flame", "flame", "pause.fill", "arrow.up.and.down", "pause.fill", "stairs"],
            schedule: everyMorning)], isLocked: isLocked)
    }
}

extension WidgetPuzzles.Showing {
    /// A G on the low E string, to name.
    static let example: Self = {
        let notes = ["F", "G", "A", "B"], place = "Fret 3 on the low E string."
        let neck = WidgetPuzzles.Neck(strings: ["e", "B", "G", "D", "A", "E"], muted: [], first: 0,
                                      dots: [.init(string: 5, fret: 3, role: .asked, answer: "G")])
        let question = WidgetPuzzles.Question(
            id: UUID(), title: "Name this note", neck: neck, spoken: place,
            choices: notes.map { .init(text: $0, spoken: $0) }, answer: 1, right: "G", wrong: "It's G", line: place,
            kept: Data())
        return Self(question: question, pick: nil)
    }()
}

extension WidgetSnapshot {
    /// What the widget gallery shows before there's a song to show: the starter track, practised yesterday.
    static var example: WidgetSnapshot {
        let bars = (0..<72).map { index -> UInt8 in
            let phrase = 0.45 + 0.35 * sin(Double(index) / 72 * .pi)
            let beat = 0.2 * abs(sin(Double(index) * 1.9))
            return UInt8(min(1, phrase + beat) * 255)
        }
        let song = LastSong(
            id: "example", title: "Binta", artist: "Jack Trader", practised: .now.addingTimeInterval(-86_400),
            speed: "slowest 75%", spokenSpeed: "Slowest loop at 75 percent", bars: bars,
            loops: [LoopMark(start: 0.28, end: 0.42, slot: 0), LoopMark(start: 0.43, end: 0.51, slot: 1)])
        return WidgetSnapshot(song: song, reminders: .example(isLocked: false))
    }
}
