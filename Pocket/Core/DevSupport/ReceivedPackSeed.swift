#if DEBUG
import Foundation
import SwiftData

/// A sent song to receive, for the UI test of the receive door (ADR 0236 D4): *Pack test* by Jack Trader,
/// with a section marker and a loop, sent by *Tester*. Or, under `-receiveRoutinePack`, the routine *Pack
/// routine* with that song (D6): *Pack drill*, a block on its loop and a block playing the whole song. Or, under
/// `-receiveExercise`, *Pack drill* alone (ADR 0399).
///
/// Written by the code that writes a real one (`SharedSongBuilder`, `SharedPracticeBuilder`, then
/// `ExportStaging.write`, as the send screens do), so it's a `.redmoonpractice` with no audio in it (ADR
/// 0355 D2, D3), and opened by the host as a tapped file is. What the test drives from the preview onward
/// is the real path: the version check, the preview, the landing, and a song that arrives without audio.
/// A UI test can't hand the app a file of its own. The name is from when this built a `.redmoonpack`.
enum ReceivedPackSeed {

    static let title = "Pack test"
    static let routineName = "Pack routine"
    static let drillName = "Pack drill"
    static let sender = "Tester"
    /// The player's own *Pack test* (ADR 0395). Its audio is the generated tone, as the demo song's is.
    static let ownSourceID = "uitest-pack-own"

    /// The file to open at launch, when the launch asks for one.
    @MainActor
    static func packIfAsked(arguments: [String] = CommandLine.arguments) -> URL? {
        guard arguments.contains(UITestHooks.launchArgument) else { return nil }
        let routine = arguments.contains(UITestHooks.receiveRoutinePackArgument)
        guard routine || arguments.contains(UITestHooks.receivePackArgument) else { return nil }
        let shooting = arguments.contains(ScreenshotSeed.launchArgument)

        let song = shooting ? shootSong(theyHave: arguments.contains(UITestHooks.loopsForMySongArgument)) : testSong()
        guard let riff = song.loops.first else { return nil }
        let from = shooting ? shootSender : sender
        let version = shooting ? SupportDiagnostics.currentAppVersion(bundle: Bundle.main) : "UI test"
        guard routine else {
            let payload = SharedSongBuilder.payload(song, senderName: from, appVersion: version)
            return write(payload, named: SharedPracticeFile.fileName(for: song.title, fallback: "song"))
        }
        let name = shooting ? shootRoutineName : routineName
        let sitting = Routine(name: name)
        sitting.items = [RoutineItem.item(riff, order: 1), RoutineItem.item(song, order: 2)]
        // Not in the manual's shoot, which has a routine of its own.
        if !shooting { sitting.items.append(RoutineItem.item(drill(), order: 0)) }
        let payload = SharedPracticeBuilder.routine(sitting, appVersion: version, senderName: from,
                                                    songs: [song])
        return write(payload, named: SharedPracticeFile.fileName(for: name))
    }

    /// Whether the return-from-background drill has been handed over yet: once per launch.
    @MainActor private static var handedOverOnReturn = false

    /// *Pack drill* on its own, when the launch asks for it: at launch, or on the app's first return.
    @MainActor
    static func exerciseIfAsked(onReturn: Bool = false, arguments: [String] = CommandLine.arguments) -> URL? {
        let hook = onReturn ? UITestHooks.receiveExerciseOnReturnArgument : UITestHooks.receiveExerciseArgument
        guard arguments.contains(UITestHooks.launchArgument), arguments.contains(hook) else { return nil }
        if onReturn {
            guard !handedOverOnReturn else { return nil }
            handedOverOnReturn = true
        }
        return write(SharedPracticeBuilder.exercise(drill(), appVersion: "UI test"),
                     named: SharedPracticeFile.fileName(for: drillName, fallback: "exercise"))
    }

    private static func write(_ payload: SharedPractice, named fileName: String) -> URL? {
        guard let data = try? ArchiveCoding.encode(payload) else { return nil }
        return try? ExportStaging.write(data, as: fileName)
    }

    // MARK: - What the file holds

    /// The manual's sender and routine (`-seedScreenshots`): a song a teacher sent, not a test fixture. The
    /// leftover sweep below still matches *Pack test* and *Pack routine* only, so it can never take the
    /// shoot's own Slow Bend for a leftover. The shoot cancels on the song's preview, so nothing of it lands.
    static let shootSender = "Jack Trader"
    static let shootRoutineName = "Low Road, start to finish"
    /// The song that's sent. Not Slow Bend, so the preview is of a song the library doesn't have.
    static let shootRoutineSong = "Low Road"

    private static func drill() -> Exercise {
        Exercise.commandAnchored(name: drillName, command: 80, notesPerBeat: 2)
    }

    private static func testSong() -> Song {
        let song = Song(title: title, artist: "Jack Trader", bpm: 120, duration: 8,
                        ref: SongRef(id: "uitest-pack", source: .localFile))
        let verse = Marker(seconds: 0, label: "Verse")
        verse.startsSection = true
        song.markers = [verse]
        let riff = Loop(name: "Riff", start: 0.25, end: 0.5, speed: 0.8, repeats: 4)
        riff.song = song
        if !song.loops.contains(where: { $0 === riff }) { song.loops.append(riff) }
        return song
    }

    /// The demo song as somebody else has it. *Low Road*, which nothing in the shoot's library is, or for **Add these
    /// loops?** the Slow Bend it does have: three seconds shorter, with a teacher's loops on it. *Low Road* has an id of its
    /// own as well as a title: with Slow Bend's, the door says the player already has it (`SongMatch`).
    private static func shootSong(theyHave: Bool) -> Song {
        let song = Song.sample()
        guard theyHave else {
            song.title = shootRoutineSong
            song.sourceID = "shoot-low-road"
            return song
        }
        song.duration -= 3
        song.loops = [Loop(name: "Chords", start: 0.12, end: 0.42, speed: 0.8, repeats: 4),
                      Loop(name: "Solo opener", start: 0.42, end: 0.62, speed: 0.7, repeats: 4)]
        song.markers = [Marker(seconds: 3.2, label: "Verse"), Marker(seconds: 11.3, label: "Solo start")]
        return song
    }

    /// Take any received *Pack test*, *Pack routine* and *Pack drill* back out on a UI-test launch that didn't ask for
    /// one, so the next test finds the library it expects. By name, since a received song's id is minted
    /// fresh.
    @MainActor
    static func removeLeftovers(from context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument),
              ![UITestHooks.receivePackArgument, UITestHooks.receiveRoutinePackArgument,
                UITestHooks.receiveExerciseArgument].contains(where: arguments.contains) else { return }
        takeOut(from: context)
    }

    /// Before the file opens. What an earlier launch landed comes out first: a *Pack test* already here is a song the player
    /// has, and the door would ask about it. Then, when the launch asks, the player's own goes in.
    @MainActor
    static func prepareLibrary(in context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument),
              !arguments.contains(ScreenshotSeed.launchArgument) else { return }
        takeOut(from: context)
        let sameLength = arguments.contains(UITestHooks.loopsForMySongSameLengthArgument)
        guard sameLength || arguments.contains(UITestHooks.loopsForMySongArgument) else { return }
        let song = Song(title: title, artist: "Jack Trader", bpm: 120, duration: sameLength ? 8 : 10,
                        amplitudes: Song.demoAmplitudes(count: 512),
                        ref: SongRef(id: ownSourceID, source: .localFile, bookmark: nil))
        context.insert(song)
        let mine = Loop(name: "Mine", start: 0.6, end: 0.8, speed: 1, repeats: 4)
        context.insert(mine)
        song.loops.append(mine)
        context.saveOrLog()
    }

    @MainActor
    private static func takeOut(from context: ModelContext) {
        let songs = ((try? context.fetch(FetchDescriptor<Song>())) ?? []).filter { $0.title.hasPrefix(title) }
        let routines = ((try? context.fetch(FetchDescriptor<Routine>())) ?? []).filter { $0.name == routineName }
        let drills = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter { $0.name == drillName }
        guard !songs.isEmpty || !routines.isEmpty || !drills.isEmpty else { return }
        routines.forEach(context.delete)
        drills.forEach(context.delete)
        songs.forEach(context.delete)
        context.saveOrLog()
    }
}
#endif
