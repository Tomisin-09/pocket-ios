import XCTest
@testable import Pocket

/// A sent song's loops laid over the player's own recording (ADR 0395 D3–D7): where each one goes, which ones start
/// ticked, and what lands. *Binta* is 81 seconds where Ade has it.
@MainActor
final class LoopsOntoSongTests: XCTestCase {

    private let chords = SentLoop(name: "Chords", from: 23, upTo: 35)
    private let opener = SentLoop(name: "Solo opener", from: 35, upTo: 41)
    private let verse = SentMarker(label: "Verse", at: 23)

    private func sent(_ loops: [SentLoop]? = nil, _ markers: [SentMarker]? = nil,
                      lasting duration: TimeInterval = 81) -> SongRecord {
        .sent("Binta", by: "Jack Trader", lasting: duration, loops: loops ?? [chords, opener],
              markers: markers ?? [verse])
    }

    private func mine(lasting duration: TimeInterval, loops: [LoopsOntoSong.Part] = [],
                      markers: [LoopsOntoSong.Part] = [], downbeat: TimeInterval? = nil,
                      hasMap: Bool = false) -> LoopsOntoSong.Mine {
        .init(title: "Binta", duration: duration, downbeat: downbeat, loops: loops, markers: markers, hasMap: hasMap)
    }

    private func part(_ name: String, _ start: TimeInterval, _ end: TimeInterval? = nil) -> LoopsOntoSong.Part {
        .init(uid: UUID(), name: name, start: start, end: end)
    }

    /// Where the landed loops are, in seconds on the player's recording.
    private func seconds(_ plan: LoopsOntoSong) -> [[Double]] {
        plan.landing().loops.map { loop in
            [loop.start, loop.end].map { ($0 * plan.mine.duration * 100).rounded() / 100 }
        }
    }

    // MARK: - Where they go

    /// Never by fractions: 28% of a longer recording is a later moment.
    func testALoopKeepsItsSecondsOnALongerRecording() {
        let plan = LoopsOntoSong(sent(), onto: mine(lasting: 84), sender: "Ade")
        XCTAssertTrue(plan.needsLineUp)
        XCTAssertEqual(seconds(plan), [[23, 35], [35, 41]])
    }

    /// Even when the lengths agree, or a loop would drift by the last half second.
    func testASmallDifferenceMovesNothing() {
        let plan = LoopsOntoSong(sent(), onto: mine(lasting: 81.9), sender: "Ade")
        XCTAssertFalse(plan.needsLineUp)
        XCTAssertEqual(seconds(plan), [[23, 35], [35, 41]])
        let near = mine(lasting: 81.9, loops: [part("Chords", 23.6, 35.6)])
        XCTAssertEqual(seconds(LoopsOntoSong(sent(), onto: near, sender: "Ade")), [[23, 35], [35, 41]],
                       "a loop of the same name isn't a reason to move them when there's no screen to move them back")
    }

    func testMovingMovesEveryLoopAndMarker() {
        var plan = LoopsOntoSong(sent(), onto: mine(lasting: 84), sender: "Ade")
        for _ in 0..<24 { plan.move(by: 1) }
        XCTAssertEqual(seconds(plan), [[25.4, 37.4], [37.4, 43.4]])
        XCTAssertEqual(plan.landing().markers.map(\.seconds), [25.4])
        XCTAssertEqual(plan.rows.map(\.part.start), [25.4, 37.4, 25.4])
    }

    /// As far as the lengths differ, and ten seconds more.
    func testAMoveStopsWhereItCouldntBeTheSameRecording() {
        var plan = LoopsOntoSong(sent(), onto: mine(lasting: 84), sender: "Ade")
        plan.move(by: 10_000)
        XCTAssertEqual(plan.tenths, 130)
        plan.move(by: -10_000)
        XCTAssertEqual(plan.tenths, -130)
    }

    func testALoopPastTheEndIsCutToTheSong() {
        let last = SentLoop(name: "Outro", from: 74, upTo: 81)
        let plan = LoopsOntoSong(sent([last], []), onto: mine(lasting: 78), sender: nil)
        XCTAssertEqual(seconds(plan), [[74, 78]])
        XCTAssertNil(plan.leftOffLine)
    }

    func testALoopCutToUnderHalfASecondIsLeftOff() {
        let last = SentLoop(name: "Outro", from: 77.7, upTo: 81)
        let plan = LoopsOntoSong(sent([chords, last], []), onto: mine(lasting: 78), sender: nil)
        XCTAssertEqual(plan.landing().loops.map(\.name), ["Chords"])
        XCTAssertEqual(plan.leftOffLine, "Outro is past the end of your recording, so it’s left off.")
    }

    /// Whatever falls off the front is before the start, and says so.
    func testWhatFallsOffTheFrontSaysSo() {
        let pickup = SentLoop(name: "Pickup", from: 0, upTo: 2.6)
        var plan = LoopsOntoSong(sent([pickup, chords], [SentMarker(label: "Count", at: 1)]),
                                 onto: mine(lasting: 78.6), sender: nil)
        for _ in 0..<24 { plan.move(by: -1) }
        XCTAssertEqual(plan.leftOff.start, ["Pickup", "Count"])
        XCTAssertEqual(plan.leftOffLine, "2 are before the start of your recording, so they’re left off.")
        XCTAssertEqual(plan.landing().loops.map(\.name), ["Chords"])
    }

    func testOneOffEachEndNamesBoth() {
        let pickup = SentLoop(name: "Pickup", from: 0, upTo: 2.6), last = SentMarker(label: "End", at: 81)
        var plan = LoopsOntoSong(sent([pickup], [last]), onto: mine(lasting: 78), sender: nil)
        for _ in 0..<24 { plan.move(by: -1) }
        XCTAssertEqual(plan.leftOffLine, "Pickup is before the start of your recording, so it’s left off. End is past "
                       + "the end of your recording, so it’s left off.")
    }

    /// Somebody's own tiny loop isn't cut short by the rule for a loop this cuts.
    func testAShortLoopStays() {
        let tick = SentLoop(name: "Tick", from: 10, upTo: 10.3)
        XCTAssertEqual(seconds(LoopsOntoSong(sent([tick], []), onto: mine(lasting: 84), sender: nil)), [[10, 10.3]])
    }

    func testAMarkerOffTheRecordingIsLeftOff() {
        let end = SentMarker(label: "End", at: 80.5)
        let plan = LoopsOntoSong(sent([chords], [verse, end]), onto: mine(lasting: 78), sender: nil)
        XCTAssertEqual(plan.landing().markers.map(\.label), ["Verse"])
        XCTAssertEqual(plan.leftOff.end, ["End"])
    }

    /// With nothing to line up there's no moving it, so it says so and can't be ticked.
    func testWithNoLiningUpOnePastTheEndCantBePicked() {
        let last = SentLoop(name: "Last note", from: 80.4, upTo: 81)
        var plan = LoopsOntoSong(sent([chords, last], []), onto: mine(lasting: 80.3), sender: nil)
        XCTAssertFalse(plan.needsLineUp)
        XCTAssertFalse(plan.canPick(last.uid))
        plan.toggle(last.uid)
        XCTAssertEqual(plan.picked, [chords.uid])
    }

    func testNoLengthKeepsTheFractions() {
        let theirs = sent([SentLoop(name: "Half", from: 0.25, upTo: 0.5)], [], lasting: 0)
        for own in [mine(lasting: 0), mine(lasting: 60)] {
            let landed = LoopsOntoSong(theirs, onto: own, sender: nil)
            XCTAssertFalse(landed.needsLineUp)
            XCTAssertEqual(landed.landing().loops.map { [$0.start, $0.end] }, [[0.25, 0.5]])
        }
        let unknown = LoopsOntoSong(sent(), onto: mine(lasting: 0), sender: nil)
        XCTAssertEqual(unknown.landing().markers.map(\.seconds), [23])
    }

    // MARK: - What starts ticked

    func testALoopIAlreadyHaveStartsUnticked() {
        let own = mine(lasting: 81, loops: [part("chords ", 23.2, 34.9)], markers: [part("Verse", 23)])
        let plan = LoopsOntoSong(sent(), onto: own, sender: "Ade")
        XCTAssertEqual(plan.picked, [opener.uid])
        XCTAssertEqual(plan.alreadyMine, [chords.uid, verse.uid])
        XCTAssertEqual(plan.landing().loops.map(\.name), ["Solo opener"])
    }

    /// The same name somewhere else on the song is another loop.
    func testTheSameNameElsewhereIsAnotherLoop() {
        let plan = LoopsOntoSong(sent(), onto: mine(lasting: 81, loops: [part("Chords", 50, 62)]), sender: "Ade")
        XCTAssertEqual(plan.picked, [chords.uid, opener.uid, verse.uid])
    }

    func testARepeatedIdIsTakenOnce() {
        let twin = SentLoop(name: "Twin", from: 50, upTo: 60, uid: chords.uid)
        var echo = SentMarker(label: "Echo", at: 70)
        echo.uid = verse.uid
        let plan = LoopsOntoSong(sent([chords, twin], [verse, echo]), onto: mine(lasting: 81), sender: nil)
        XCTAssertEqual(plan.landing().loops.map(\.name), ["Chords"])
        XCTAssertEqual(plan.landing().markers.map(\.label), ["Verse"])
        XCTAssertEqual(plan.rows.count, 2)
    }

    // MARK: - Where they start

    /// A teacher sends the song again next week, and the loops already lined up say where the new one goes.
    func testASecondSendFindsWhereTheFirstOneWent() {
        let own = mine(lasting: 84, loops: [part("Chords", 25.4, 37.4)])
        let plan = LoopsOntoSong(sent(), onto: own, sender: "Ade")
        XCTAssertEqual(plan.tenths, 24)
        XCTAssertEqual(plan.alreadyMine, [chords.uid], "and it's still the one they have")
        XCTAssertEqual(seconds(plan), [[37.4, 43.4]])
    }

    func testItStartsFromTheTwoOnes() {
        var theirs = sent()
        theirs.downbeatSeconds = 1.1
        XCTAssertEqual(LoopsOntoSong(theirs, onto: mine(lasting: 84, downbeat: 3.5), sender: nil).tenths, 24)
        XCTAssertEqual(LoopsOntoSong(theirs, onto: mine(lasting: 81.5, downbeat: 3.5), sender: nil).tenths, 0,
                       "with one length there's nothing to line up")
    }

    /// Three seconds longer can't start five seconds later: they put the 1 on different bars.
    func testOnesTooFarApartAreIgnored() {
        var theirs = sent()
        theirs.downbeatSeconds = 1
        XCTAssertEqual(LoopsOntoSong(theirs, onto: mine(lasting: 84, downbeat: 6), sender: nil).tenths, 0)
        XCTAssertEqual(LoopsOntoSong(theirs, onto: mine(lasting: 84, downbeat: 0), sender: nil).tenths, 0)
    }

    /// A loop of another part of the song that happens to share a name and a length isn't the one to go by.
    func testAStrayPairDoesntHideTheRightOne() {
        let own = mine(lasting: 84, loops: [part("Chords", 25.4, 37.4), part("Riff", 60, 64)])
        let theirs = sent([chords, SentLoop(name: "Riff", from: 10, upTo: 14)], [])
        let plan = LoopsOntoSong(theirs, onto: own, sender: "Ade")
        XCTAssertEqual(plan.tenths, 24)
        XCTAssertEqual(plan.alreadyMine, [chords.uid])
    }

    /// *Loop 1* is on most songs. Half a minute apart, it's the same loop only when something else says so.
    func testLoopOneAloneIsntProof() {
        let first = SentLoop(name: "Loop 1", from: 10, upTo: 18)
        var theirs = sent([first], [], lasting: 200)
        let own = mine(lasting: 230, loops: [part("Loop 1", 30, 38)])
        XCTAssertEqual(LoopsOntoSong(theirs, onto: own, sender: "Ade").tenths, 0)
        XCTAssertEqual(LoopsOntoSong(theirs, onto: own, sender: "Ade").picked, [first.uid], "it's another part of it")

        let copied = mine(lasting: 230, loops: [part("Loop 1 - Ade copy", 30, 38)])
        XCTAssertEqual(LoopsOntoSong(theirs, onto: copied, sender: "Ade").tenths, 200, "that one did come from Ade")
        theirs.downbeatSeconds = 1
        let agreed = mine(lasting: 230, loops: [part("Loop 1", 30, 38)], downbeat: 21)
        XCTAssertEqual(LoopsOntoSong(theirs, onto: agreed, sender: "Ade").alreadyMine, [first.uid])
    }

    /// Two recordings of nearly one length leave little room for a coincidence, and most loops are never renamed.
    func testLoopOneIsEnoughWhenTheRecordingsAreClose() {
        let first = SentLoop(name: "Loop 1", from: 10, upTo: 18), second = SentLoop(name: "Loop 2", from: 20, upTo: 28)
        let own = mine(lasting: 84, loops: [part("Loop 1", 12.4, 20.4)])
        let plan = LoopsOntoSong(sent([first, second], []), onto: own, sender: "Ade")
        XCTAssertEqual(plan.tenths, 24)
        XCTAssertEqual(plan.picked, [second.uid])
    }

    // MARK: - What they're called

    func testANameIAlreadyUseSaysWhoseItIs() {
        let own = mine(lasting: 81, loops: [part("Loop 1", 50, 60)])
        let theirs = sent([SentLoop(name: "Loop 1", from: 10, upTo: 20)], [])
        XCTAssertEqual(LoopsOntoSong(theirs, onto: own, sender: "Ade").landing().loops.map(\.name),
                       ["Loop 1 - Ade copy"])
        XCTAssertEqual(LoopsOntoSong(theirs, onto: own, sender: nil).landing().loops.map(\.name), ["Loop 1 - copy"])
    }

    /// Only a clash with one of the player's changes a name.
    func testTwoOfTheirsWithOneNameKeepIt() {
        let twice = [SentLoop(name: "Riff", from: 10, upTo: 20), SentLoop(name: "Riff", from: 30, upTo: 40)]
        let plan = LoopsOntoSong(sent(twice, []), onto: mine(lasting: 81), sender: "Ade")
        XCTAssertEqual(plan.landing().loops.map(\.name), ["Riff", "Riff"])
    }

    func testABlankNameStaysBlank() {
        let blank = SentLoop(name: "", from: 10, upTo: 20)
        let plan = LoopsOntoSong(sent([blank], []), onto: mine(lasting: 81), sender: "Ade")
        XCTAssertEqual(plan.landing().loops.map(\.name), [""])
    }
}

// MARK: - Sections, and what the screens say

extension LoopsOntoSongTests {

    /// A verse, a chorus drawn as the same as it, and a loop that repeats through to the chorus's end.
    private func mapped() -> SongRecord {
        let verse = SentMarker(label: "Verse", at: 0, isSection: true)
        let chorus = SentMarker(label: "Chorus", at: 40, isSection: true)
        var record = SongRecord.sent("Binta", loops: [SentLoop(name: "Riff", from: 0, upTo: 4)],
                                     markers: [verse, chorus])
        record.markers[1].sameAsUID = verse.uid
        record.loops[0].repeatsToSectionEnd = true
        record.loops[0].repeatsTo = SongMap.RepeatsTo.through(chorus.uid).stored
        return record
    }

    private func bare(lasting duration: TimeInterval = 81, hasMap: Bool = false) -> LoopsOntoSong.Mine {
        .init(title: "Binta", duration: duration, downbeat: nil, loops: [], markers: [], hasMap: hasMap)
    }

    private func riff() -> SongRecord { .sent("Binta", loops: [SentLoop(name: "Riff", from: 20, upTo: 30)]) }

    func testSectionsAndRepeatsLandOnASongWithout() {
        let record = mapped()
        let landing = LoopsOntoSong(record, onto: bare(), sender: nil).landing()
        XCTAssertEqual(landing.markers.map(\.startsSection), [true, true])
        XCTAssertEqual(landing.markers.map(\.sameAsUID), [nil, record.markers[0].uid])
        XCTAssertEqual(landing.loops.first?.repeatsTo, SongMap.RepeatsTo.through(record.markers[1].uid).stored)
    }

    func testSectionsLandAsMarkersWhenTheSongHasAMap() {
        let landing = LoopsOntoSong(mapped(), onto: bare(hasMap: true), sender: nil).landing()
        XCTAssertEqual(landing.markers.map(\.label), ["Verse", "Chorus"])
        XCTAssertEqual(landing.markers.map(\.startsSection), [false, false])
        XCTAssertEqual(landing.markers.map(\.sameAsUID), [nil, nil])
        XCTAssertEqual(landing.loops.first?.repeatsToSectionEnd, false)
        XCTAssertNil(landing.loops.first?.repeatsTo)
    }

    /// A repeat runs to a section's end, so without that section it would run on through the song.
    func testRepeatsStayBehindWhenASectionDoes() {
        let record = mapped()
        var plan = LoopsOntoSong(record, onto: bare(), sender: nil)
        plan.toggle(record.markers[1].uid)
        XCTAssertEqual(plan.landing().loops.first?.repeatsToSectionEnd, false)
        XCTAssertNil(plan.landing().loops.first?.repeatsTo)
        XCTAssertEqual(plan.landing().markers.map(\.startsSection), [true], "the section that did land is still one")
    }

    /// A recording that starts later starts inside their first section. It lands at 0:00, and the repeats with it.
    func testTheFirstSectionIsCutToTheRecording() {
        let record = mapped()
        var plan = LoopsOntoSong(record, onto: bare(lasting: 78.6), sender: nil)
        for _ in 0..<24 { plan.move(by: -1) }
        XCTAssertEqual(plan.landing().markers.map(\.seconds), [0, 37.6])
        XCTAssertEqual(plan.landing().loops.first?.repeatsToSectionEnd, true)
        XCTAssertNil(plan.leftOffLine)

        for _ in 0..<76 { plan.move(by: -1) }
        XCTAssertEqual(plan.landing().markers.map(\.seconds), [0, 30])
    }

    /// Only one of them can be the section it starts in.
    func testASectionThatsOverBeforeTheRecordingStartsIsLeftOff() {
        let sections = [("Intro", 0), ("Verse", 2), ("Chorus", 40)].map {
            SentMarker(label: $0.0, at: $0.1, isSection: true)
        }
        var plan = LoopsOntoSong(.sent("Binta", markers: sections), onto: bare(lasting: 78), sender: nil)
        for _ in 0..<25 { plan.move(by: -1) }
        XCTAssertEqual(plan.landing().markers.map(\.label), ["Verse", "Chorus"])
        XCTAssertEqual(plan.landing().markers.first?.seconds, 0)
        XCTAssertEqual(plan.leftOffLine, "Intro is before the start of your recording, so it’s left off.")
        for _ in 0..<5 { plan.move(by: 1) }
        XCTAssertEqual(plan.landing().markers.map(\.label), ["Verse", "Chorus"], "Verse starts with the recording")
    }

    /// The chorus is past the end of a short recording, so a repeat through it runs to the end of the song.
    func testARepeatThroughASectionPastTheEndRunsToTheEnd() {
        let landing = LoopsOntoSong(mapped(), onto: bare(lasting: 30), sender: nil).landing()
        XCTAssertEqual(landing.markers.map(\.label), ["Verse"])
        XCTAssertEqual(landing.loops.first?.repeatsToSectionEnd, true)
        XCTAssertEqual(landing.loops.first?.repeatsTo, SongMap.RepeatsTo.songEnd.stored)
    }

    /// What's heard starts where the loop starts, or lining it up by ear puts it late.
    func testAShortLoopPlaysFromItsOwnStart() {
        let tick = LoopsOntoSong.Part(uid: UUID(), name: "Tick", start: 10, end: 10.3)
        XCTAssertEqual(LoopsOntoSong.stretch(of: tick, in: 81), 10...10.3)
        let last = LoopsOntoSong.Part(uid: UUID(), name: "End", start: 81)
        XCTAssertEqual(LoopsOntoSong.stretch(of: last, in: 81), 80.5...81)
        let verse = LoopsOntoSong.Part(uid: UUID(), name: "Verse", start: 20)
        XCTAssertEqual(LoopsOntoSong.stretch(of: verse, in: 81), 20...26)
    }

    func testTheOffsetReadsBothWays() {
        var plan = LoopsOntoSong(riff(), onto: bare(lasting: 90), sender: nil)
        XCTAssertEqual([plan.offsetLabel, plan.offsetSpoken], ["0.0 s", "Not moved"])
        plan.move(by: 24)
        XCTAssertEqual([plan.offsetLabel, plan.offsetSpoken], ["+2.4 s", "2.4 seconds later"])
        plan.move(by: -36)
        XCTAssertEqual([plan.offsetLabel, plan.offsetSpoken], ["\u{2212}1.2 s", "1.2 seconds earlier"])
    }

    func testTheAddedLineCounts() {
        XCTAssertEqual(LoopsOntoSong.addedLine(loops: 2, markers: 2, title: "Binta"),
                       "2 loops and 2 markers are on your Binta.")
        XCTAssertEqual(LoopsOntoSong.addedLine(loops: 1, markers: 0, title: "Binta"), "1 loop is on your Binta.")
        XCTAssertEqual(LoopsOntoSong.addedLine(loops: 0, markers: 1, title: "Binta"), "1 marker is on your Binta.")
        XCTAssertEqual(LoopsOntoSong.addedLine(loops: 1, markers: 1, title: "Binta"),
                       "1 loop and 1 marker are on your Binta.")
    }

    /// Inside the recording, and round all of it, whatever its size.
    func testTheWindowHoldsTheLoop() {
        for (start, end) in [(0.0, 4.0), (23, 35), (76, 81), (0, 81), (10, 80)] {
            let part = LoopsOntoSong.Part(uid: UUID(), name: "Riff", start: start, end: end)
            let window = LoopsOntoSong.window(around: part, in: 81)
            XCTAssertTrue(window.contains(start) && window.contains(end), "\(start)–\(end) in \(window)")
            XCTAssertTrue(window.lowerBound >= 0 && window.upperBound <= 81.001, "\(window)")
        }
        let short = LoopsOntoSong.window(around: .init(uid: UUID(), name: "Riff", start: 40, end: 41), in: 81)
        XCTAssertEqual(short.upperBound - short.lowerBound, 12, accuracy: 0.001)
    }

    func testTheLineUpSaysBothLengths() {
        let loops = LoopsOntoSong(riff(), onto: bare(lasting: 84), sender: "Ade")
        XCTAssertEqual(loops.lineUpLine, "Ade’s recording is 1:21 long and yours is 1:24, so the loops may start in "
                       + "the wrong place. Play one, then move them until it sounds right.")
        let verse = SongRecord.sent("Binta", markers: [SentMarker(label: "Verse", at: 20)])
        let markers = LoopsOntoSong(verse, onto: bare(lasting: 84), sender: nil)
        XCTAssertEqual(markers.lineUpLine, "Their recording is 1:21 long and yours is 1:24, so the markers may sit in "
                       + "the wrong place. Play one, then move them until it sounds right.")
    }
}
