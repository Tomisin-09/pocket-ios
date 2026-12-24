import Foundation

/// What a received routine will hold once it's added, **read off the landing itself** and not off the file, so what the
/// preview lists and what lands can't disagree (ADR 0393 D2).
struct ReceivedRoutineContents: Equatable {
    var lines: [RoutineBlockLine] = []
    var minutes = 0

    var sizeLine: String { RoutineSizeLine.text(blocks: lines.count, minutes: minutes) }
    /// Whether a line says *not on this device*, which the preview then explains.
    var hasNotSent: Bool { lines.contains(where: \.wasNotSent) }

    /// The *Added* alert's words. `planIsOff` decides where it says the routine is.
    static func added(name: String, songs: Int, planIsOff: Bool) -> String {
        let place = planIsOff ? "in Practice, under Sent to you" : "in your routines"
        switch songs {
        case 0:
            return "“\(name)” is \(place)."
        case 1:
            return "“\(name)” is \(place), and its song is in your songs. Open the song and choose your copy of the "
                + "recording to play it."
        default:
            return "“\(name)” is \(place), and its \(songs) songs are in your songs. Open each and choose your copy of "
                + "its recording to play it."
        }
    }
}

@MainActor
extension ReceivedRoutineContents {
    init(_ landing: HydratedRoutine) {
        lines = landing.items.map { RoutineBlockLine($0, wording: .preview) }
        minutes = PracticePlanner.estimatedMinutes(forBlocks: landing.items)
    }
}
