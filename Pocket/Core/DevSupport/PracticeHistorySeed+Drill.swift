#if DEBUG
import Foundation
import SwiftData

/// One drill with a past of its own, for the App Store's pictures of a drill running (`IPadAppStoreShots.testBuildItUp`,
/// `AppStoreShots.testBuildItUpWithTheBand`).
///
/// On an iPad the notes and the last take stand beside the drill (ADR 0382 D4), and a drill just made has neither: the
/// trial pictures of 2026-12-26 had *No notes yet* over *No takes yet*.
///
/// It has a launch argument of its own and is never part of `-seedHistory`: the manual's pictures count the drills in the
/// library and read the whole Journal, and one more of each would change them.
extension PracticeHistorySeed {

    static let drillLaunchArgument = "-seedArpeggioDrill"
    /// Beside the other: the drill has its chords and drums on.
    static let drillBandLaunchArgument = "-seedArpeggioBand"

    /// What the drill's notes say, newest first. The frets are the ones in the picture: the drill stops at the top A, so its
    /// 8th frets are on the low E and the B string, and nowhere else.
    private static let drillNotes = [
        (text: "Little finger lands on the 8th fret in time now, on the low E and the B string.",
         kind: EntryKind.breakthrough, bpm: 80, daysAgo: 1),
        (text: "Rushing on the way back down. Count the bar out loud.",
         kind: EntryKind.struggle, bpm: 76, daysAgo: 3),
        (text: "Up and down four times without looking at the neck.",
         kind: EntryKind.goal, bpm: 72, daysAgo: 6)
    ]

    /// Its takes, oldest first, so the last one recorded is the longest.
    private static let drillTakes: [(daysAgo: Int, seconds: TimeInterval)] = [(6, 38), (1, 52)]

    /// The *A Minor 7 Arpeggio* drill with three notes and two takes, if launched with `-seedArpeggioDrill` and it isn't
    /// there.
    @MainActor
    static func seedArpeggioDrillIfAsked(into context: ModelContext) {
        guard CommandLine.arguments.contains(drillLaunchArgument),
              let drill = PracticePresets.makeExercises(PracticePresets.arpeggioSpecs).first else { return }
        let drills = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        guard !drills.contains(where: { $0.presetSlug == drill.presetSlug }) else { return }

        context.insert(drill)
        if CommandLine.arguments.contains(drillBandLaunchArgument) { drill.setBand(drillBand) }
        for note in drillNotes {
            let entry = JournalEntry.forExercise(text: note.text, kind: note.kind, commandBpmAtEntry: note.bpm,
                                                 commandNotesPerBeatAtEntry: drill.commandNotesPerBeat,
                                                 createdAt: evening(daysAgo: note.daysAgo, hour: 19))
            entry.exercise = drill
            context.insert(entry)
        }
        for (index, made) in drillTakes.enumerated() {
            // Real audio, for the reason `seedTake` gives: the card plays it.
            let uid = UUID(), fileName = RecordingStore.fileName(for: uid)
            guard let url = try? RecordingStore.url(for: fileName),
                  (try? SampleToneGenerator.writeSample(duration: made.seconds, to: url,
                                                        settings: TakeRecorder.settings)) != nil else { continue }
            let take = Recording(fileName: fileName, duration: made.seconds, uid: uid,
                                 createdAt: evening(daysAgo: made.daysAgo, hour: 20), exercise: drill)
            take.takeNumber = index + 1
            context.insert(take)
        }
        context.saveOrLog()
    }

    /// *Rock*, and the chords a minor drill starts with when its player picks a loop for it: Am, Dm, Am, Em (ADR 0369 D1).
    private static var drillBand: BandSetup {
        var chords = ChordsSettings(droneKey: 9)
        chords.loop = chords.loop.startingInMinor()
        chords.followsDrill = false
        chords.isOn = true
        return BandSetup(chords: chords, groove: GrooveSettings(isOn: true))
    }

    private static func evening(daysAgo: Int, hour: Int) -> Date {
        calendarDay(daysAgo: daysAgo).flatMap { Calendar.current.date(byAdding: .hour, value: hour, to: $0) } ?? .now
    }
}
#endif
