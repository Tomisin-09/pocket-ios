import SwiftData
import SwiftUI

/// A varied home preview seed: a song with a speed (ADR 0359) and a relative last-practice time
/// (`nil` ⇒ never practised, so it lands after the practised ones and out of the resume card).
private struct HomePreviewSeed {
    let title: String
    let artist: String
    /// Every loop's command tempo, so the song's speed; `nil` clears the loops.
    let speed: Double?
    let practicedOffset: TimeInterval?

    static let library: [HomePreviewSeed] = [
        .init(title: "Slow Bend", artist: "Jack Trader", speed: 0.7, practicedOffset: -3600 * 5),
        .init(title: "Blue Hour", artist: "The Allmans", speed: 0.9, practicedOffset: -86400 * 2),
        .init(title: "Apex", artist: "Arc", speed: 1.0, practicedOffset: -86400 * 9),
        .init(title: "Red Moon", artist: "Zydeco Trio", speed: 0.55, practicedOffset: nil),
        .init(title: "3 Strikes", artist: "", speed: nil, practicedOffset: nil)
    ]

    /// A fully seeded in-memory container for the "with history" previews — shared by the
    /// compact and the regular-width (ADR 0105) variants so they stay in lockstep.
    @MainActor static func seededContainer() -> ModelContainer {
        // swiftlint:disable:next force_try
        let container = try! ModelContainer(
            for: Song.self, Routine.self, RoutineItem.self, Exercise.self, Loop.self,
            configurations: .init(isStoredInMemoryOnly: true))
        let now = Date()
        for seed in library {
            let song = Song.sample()
            song.title = seed.title
            song.artist = seed.artist
            if let speed = seed.speed { song.loops.forEach { $0.commandTempo = speed } } else { song.loops = [] }
            song.lastPracticed = seed.practicedOffset.map { now.addingTimeInterval($0) }
            container.mainContext.insert(song)
        }
        let drill = Exercise(name: "Alternating picking", currentTempo: 70, commandTempo: 96)
        container.mainContext.insert(drill)
        for (name, offset) in [("Morning warm-up", -3600.0), ("Speed builder", -86400.0 * 3)] {
            let routine = Routine(name: name)
            routine.items = [RoutineItem.item(drill, kind: .warmup, order: 0),
                             RoutineItem.rest(order: 1),
                             RoutineItem.item(drill, order: 2)]
            routine.lastPracticed = now.addingTimeInterval(offset)
            container.mainContext.insert(routine)
        }
        container.mainContext.saveOrLog()
        return container
    }
}

#Preview("Home — with history") {
    HomeView(root: RootNavigation()).modelContainer(HomePreviewSeed.seededContainer())
}

// An 11-inch iPad both ways up (ADR 0382): the sidebar beside Home with its sections in one row, and Home
// with the sidebar behind its button. The layout reads the size it's given, so a frame is enough.
#Preview("iPad — on its side") {
    RootView()
        .modelContainer(HomePreviewSeed.seededContainer())
        .frame(width: 1194, height: 834)
}

#Preview("iPad — upright") {
    RootView()
        .modelContainer(HomePreviewSeed.seededContainer())
        .frame(width: 834, height: 1194)
}

#Preview("Home — first launch") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(
        for: Song.self, Routine.self, RoutineItem.self, Exercise.self, Loop.self,
        configurations: .init(isStoredInMemoryOnly: true))
    return HomeView(root: RootNavigation()).modelContainer(container)
}
