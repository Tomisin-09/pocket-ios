#if DEBUG
import Foundation
import SwiftData

/// Three takes of one drill, *Three takes*, for the *Then and now* screen (ADR 0397): forty days ago, ten days ago and
/// now, each a real file of its own length. Put in when a UI test asks, and taken out on every other UI-test launch.
enum ThreeTakesSeed {
    static let drillName = "Three takes"
    private static let made: [(daysAgo: Double, seconds: TimeInterval)] = [(40, 21), (10, 16), (0, 18)]

    @MainActor
    static func apply(to context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument) else { return }
        remove(from: context)
        if arguments.contains(UITestHooks.threeTakesArgument) { add(to: context) }
        context.saveOrLog()
    }

    @MainActor
    private static func add(to context: ModelContext) {
        let drill = Exercise(name: drillName)
        context.insert(drill)
        for (index, made) in made.enumerated() {
            let uid = UUID(), fileName = RecordingStore.fileName(for: uid)
            guard let url = try? RecordingStore.url(for: fileName),
                  (try? SampleToneGenerator.writeSample(duration: made.seconds, to: url,
                                                        settings: TakeRecorder.settings)) != nil else { continue }
            let take = Recording(fileName: fileName, duration: made.seconds, uid: uid,
                                 createdAt: .now.addingTimeInterval(-86_400 * made.daysAgo), exercise: drill)
            take.takeNumber = index + 1
            context.insert(take)
        }
    }

    /// The takes first: deleting a drill leaves its takes behind with no owner (ADR 0151).
    @MainActor
    private static func remove(from context: ModelContext) {
        let drills = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter { $0.name == drillName }
        for take in drills.flatMap(\.recordings) {
            try? RecordingStore.delete(fileName: take.fileName)
            context.delete(take)
        }
        drills.forEach(context.delete)
    }
}
#endif
