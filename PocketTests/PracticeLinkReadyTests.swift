import XCTest
@testable import Pocket

/// What a link leaves out of a practice (ADR 0392 D3): only length. The ids that join one part to another are numbered,
/// so every join has to still be there afterwards, and the routine's own id and its songs' have to be the same ones.
@MainActor
final class PracticeLinkReadyTests: XCTestCase {

    private let sent = Date(timeIntervalSince1970: 1_700_000_000.250)

    /// A song with sections that point at each other, and a routine that plays it: a loop, the song, and a drill twice.
    private func payload() -> SharedPractice {
        let song = Song(title: "Binta", artist: "Jack Trader", duration: 210.123_456,
                        ref: SongRef(id: "b-1", source: .localFile))
        let verse = Marker(seconds: 0.123_456, label: "Verse"), chorus = Marker(seconds: 30, label: "Chorus")
        let second = Marker(seconds: 60, label: "Verse 2")
        for marker in [verse, chorus, second] { marker.startsSection = true }
        second.sameAsUID = verse.uid
        song.markers = [verse, chorus, second]
        let riff = Loop(name: "Riff", start: 1.0 / 3, end: 0.5, speed: 0.8, repeats: 4)
        riff.repeatsToSectionEnd = true
        riff.repeatsTo = second.uid.uuidString
        let lick = Loop(name: "Lick", start: 0.6, end: 0.7, speed: 1, repeats: 2)
        for loop in [riff, lick] { loop.song = song }
        song.loops = [riff, lick]
        let drill = ReceivedRoutineFixture.exercise()
        let routine = Routine(name: "Open mic", dateAdded: ReceivedRoutineFixture.fixedDate)
        routine.items = [RoutineItem.item(lick, order: 0), RoutineItem.item(song, order: 1),
                         RoutineItem.item(drill, order: 2), RoutineItem.item(riff, order: 3),
                         RoutineItem.item(drill, order: 4)]
        return SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)", senderName: "Ade", songs: [song],
                                             exportedAt: sent)
    }

    /// Every join by name, so two payloads with different ids can be compared: what each block plays, what each
    /// section is the same as, how far each loop repeats.
    private func joins(_ payload: SharedPractice) -> [String] {
        let songs = payload.songs ?? []
        let marks = Dictionary(songs.flatMap(\.markers).map { ($0.uid, $0.label) }, uniquingKeysWith: { one, _ in one })
        let loops = Dictionary(songs.flatMap(\.loops).map { ($0.uid, $0.name) }, uniquingKeysWith: { one, _ in one })
        let drills = Dictionary(payload.exercises.map { ($0.uid, $0.name) }, uniquingKeysWith: { one, _ in one })
        let blocks = (payload.routine?.items ?? []).map { item -> String in
            let plays = item.loopUID.flatMap { loops[$0] } ?? item.exerciseUID.flatMap { drills[$0] }
                ?? item.songSourceID
            return "\(item.order) \(plays ?? "nothing")"
        }
        return blocks + songs.flatMap(\.markers).compactMap { mark in
            mark.sameAsUID.map { "\(mark.label) is \(marks[$0] ?? "nothing")" }
        } + songs.flatMap(\.loops).compactMap { loop in
            loop.repeatsTo.map { "\(loop.name) runs to \(UUID(uuidString: $0).flatMap { marks[$0] } ?? $0)" }
        }
    }

    func testEveryJoinIsStillThere() {
        let before = payload(), after = before.readyForLink()
        XCTAssertEqual(joins(before), ["0 Lick", "1 b-1", "2 Spider Walk", "3 Riff", "4 Spider Walk",
                                       "Verse 2 is Verse", "Riff runs to Verse 2"])
        XCTAssertEqual(joins(after), joins(before))
        XCTAssertNotEqual(after.songs?.first?.loops.first?.uid, before.songs?.first?.loops.first?.uid,
                          "nothing was shortened")
    }

    /// They're what the sender's phone would know it by if it ever came back. A link already sent can't be given one.
    func testTheRoutinesIdAndItsSongsStay() {
        let before = payload(), after = before.readyForLink()
        XCTAssertEqual(after.routine?.uid, before.routine?.uid)
        XCTAssertEqual(after.songs?.map(\.sourceID), ["b-1"])
    }

    func testNoTwoPartsShareAnId() {
        let after = payload().readyForLink()
        let ids = (after.songs ?? []).flatMap { $0.loops.map(\.uid) + $0.markers.map(\.uid) }
            + after.exercises.map(\.uid) + (after.routine?.items.map(\.uid) ?? [])
        XCTAssertEqual(ids.count, 11)
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    func testShorteningTwiceIsTheSameAsOnce() {
        let once = payload().readyForLink()
        XCTAssertEqual(once.readyForLink(), once)
    }

    /// Nobody can hear a millisecond, and a loop's edge to a millionth of a song is finer than any edge can be dragged.
    func testTimesAreKeptToTheMillisecond() throws {
        let song = try XCTUnwrap(payload().readyForLink().songs?.first)
        XCTAssertEqual(song.duration, 210.123)
        XCTAssertEqual(song.markers.first?.seconds, 0.123)
        XCTAssertEqual(song.loops.first { $0.name == "Riff" }?.start, 0.333_333)
        XCTAssertEqual(payload().readyForLink().exportedAt, Date(timeIntervalSince1970: 1_700_000_000))
    }

    /// The door can't tell a link from a file: the same names, in the same order, bound to the same things.
    func testItLandsAsTheFileDoes() throws {
        let file = payload()
        let contents = try ArchiveCoding.encode(file.readyForLink(), readable: false)
        let url = try XCTUnwrap(PracticeLink.address(for: contents, path: "r"))
        let byLink = try PracticeLink.contents(of: url).flatMap(ReceivedPracticeBuilder.evaluate(data:)).get()
        let byFile = try ReceivedPracticeBuilder.evaluate(data: ArchiveCoding.encode(file)).get()
        guard case let .routine(link) = byLink, case let .routine(file) = byFile else {
            return XCTFail("not a routine")
        }
        XCTAssertEqual(link.displayName, file.displayName)
        XCTAssertEqual(link.senderName, "Ade")
        XCTAssertEqual(link.exercises.map(\.name), file.exercises.map(\.name))
        XCTAssertEqual(link.exercises.map(\.notes), file.exercises.map(\.notes))
        XCTAssertEqual(link.songs.map(\.displayTitle), file.songs.map(\.displayTitle))
        XCTAssertEqual(link.routine.items.map(\.order), file.routine.items.map(\.order))
    }
}
