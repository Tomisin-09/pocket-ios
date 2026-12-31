import XCTest
@testable import Pocket

/// The address a practice travels in (ADR 0392 D2, D4): what goes in comes back, a link sent earlier still opens, and
/// one that was cut, changed or never ours is refused in words a player can act on.
@MainActor
final class PracticeLinkTests: XCTestCase {

    private let base = "\(PracticeLink.site)/r"

    private func read(_ address: String) throws -> Result<Data, ReceiveFailure> {
        PracticeLink.contents(of: try XCTUnwrap(URL(string: address), address))
    }

    private func assertDamaged(_ address: String, _ what: String, line: UInt = #line) throws {
        XCTAssertEqual(try read(address), .failure(.corrupt), what, line: line)
    }

    private func written(_ payload: SharedPractice, path: String) throws -> (contents: Data, url: URL) {
        let contents = try ArchiveCoding.encode(payload.readyForLink(), readable: false)
        return (contents, try XCTUnwrap(PracticeLink.address(for: contents, path: path)))
    }

    // MARK: - For ever

    /// One changed byte in this file and every link ever sent stops opening.
    func testTheWordsBothEndsKnowAreTheOnesTheyWereWrittenWith() {
        XCTAssertEqual(PracticeLink.dictionary.count, 14_986)
        XCTAssertEqual(ZipArchiveReader.crc32(PracticeLink.dictionary), 0xcf41_558d)
    }

    func testALinkSentEarlierStillOpens() throws {
        let contents = try read(PracticeLinkFixture.routine).get()
        XCTAssertEqual(contents.count, 1_757)
        guard case let .routine(received) = try ReceivedPracticeBuilder.evaluate(data: contents).get() else {
            return XCTFail("it held something else")
        }
        XCTAssertEqual(received.routine.name, "Pack routine")
        XCTAssertEqual(received.senderName, "Tester")
        XCTAssertEqual(received.songs.map(\.displayTitle), ["Pack test"])
        XCTAssertEqual(received.routine.items.first?.loopUID, received.songs.first?.record.loops.first?.uid)
        XCTAssertEqual(received.routine.items.last?.songSourceID, received.songs.first?.record.sourceID)
    }

    func testAPresetSentEarlierStillOpens() throws {
        let contents = try read(PracticeLinkFixture.preset).get()
        guard case let .toolkit(received) = try ReceivedPracticeBuilder.evaluate(data: contents).get(),
              case let .preset(setting) = received.content else { return XCTFail("it held something else") }
        XCTAssertEqual(received.name, "Slow shuffle")
        XCTAssertEqual(received.senderName, "Ade")
        XCTAssertEqual(setting.bpm, 96)
        XCTAssertEqual(setting.bar, "4/4 · Custom · ♫ · Swing medium")
        XCTAssertEqual(setting.parts.map(\.name), ["Click", "Drone", "Chords", "Groove"])
        XCTAssertEqual(setting.parts.last?.value, "Rock")
        XCTAssertEqual(setting.band?.chords.loop.summary(beatsPerBar: 4), "Am–B♭–G7 · Push")
    }

    // MARK: - There and back

    func testEachKindComesBackAsItWent() throws {
        let song = Song(title: "Binta", artist: "Jack Trader", duration: 210, ref: SongRef(id: "b", source: .localFile))
        let kinds: [(SharedPractice, String)] = [
            (ReceivedRoutineFixture.shared(ReceivedRoutineFixture.routine().routine), "r"),
            (SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.7 (16)"), "e"),
            (SharedSongBuilder.payload(song, senderName: "Ade", appVersion: "1.7 (16)"), "s")
        ]
        for (payload, path) in kinds {
            XCTAssertEqual(payload.kind?.linkPath, path)
            let (contents, url) = try written(payload, path: path)
            XCTAssertEqual(url.path, "/" + path)
            XCTAssertEqual(try PracticeLink.contents(of: url).get(), contents, path)
            let back = try ArchiveCoding.decode(SharedPractice.self, from: contents)
            XCTAssertEqual(back, payload.readyForLink(), path)
        }
    }

    /// The button on the page is the same link at the app's other address (ADR 0411).
    func testALinkReadsTheSameAtTheSecondAddress() throws {
        let second = PracticeLinkFixture.routine.replacingOccurrences(of: "://www.", with: "://open.")
        XCTAssertTrue(second.hasPrefix("https://open.redmoonpracticestudio.co.uk/r#1"), second)
        XCTAssertEqual(try read(second).get(), try read(PracticeLinkFixture.routine).get())
    }

    /// Apple's link finder gives up on a run of over 300 letters and digits, and ends the link at the `#`.
    func testTheAddressIsOneALinkFinderKeepsWhole() throws {
        let payload = ReceivedRoutineFixture.shared(ReceivedRoutineFixture.routine().routine)
        let address = try written(payload, path: "r").url.absoluteString
        XCTAssertLessThanOrEqual(address.count, PracticeLink.longest)
        let letters = try XCTUnwrap(address.split(separator: "#").last)
        XCTAssertGreaterThan(letters.count, 300, "too short to show anything")
        XCTAssertLessThanOrEqual(try XCTUnwrap(letters.split(separator: ".").map(\.count).max()), 101)
        XCTAssertTrue(address.last.map { $0.isLetter || $0.isNumber } == true)

        let words = "Pack routine: a practice routine for Red Moon.\n\(address)"
        let finder = try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let found = finder.matches(in: words, range: NSRange(words.startIndex..., in: words)).compactMap(\.url)
        XCTAssertEqual(found.map(\.absoluteString), [address])
    }

    func testWhatWontFitIsNoLink() throws {
        let noise = Data((0..<4_000).map { UInt8(truncatingIfNeeded: $0 &* 197 ^ ($0 >> 3) &* 91) })
        XCTAssertNil(PracticeLink.address(for: noise, path: "r"))
        XCTAssertNotNil(PracticeLink.address(for: Data("{}".utf8), path: "r"))
        XCTAssertNil(PracticeLink.address(for: Data("{}".utf8), path: "r", dictionary: Data()),
                     "one packed without the words opens nowhere else")
    }

    // MARK: - Refused

    func testALinkThatWasCutIsRefused() throws {
        let whole = PracticeLinkFixture.routine
        try assertDamaged(base, "no #")
        try assertDamaged(base + "#", "nothing after it")
        try assertDamaged(base + "#1", "the format alone")
        try assertDamaged(base + "#about", "somebody's anchor")
        try assertDamaged(String(whole.dropLast()), "one character short")
        try assertDamaged(String(whole.prefix(whole.count / 2)), "cut in half")
        try assertDamaged(whole + "OK", "letters added")
        try assertDamaged(whole.lowercased(), "lower-cased")
    }

    /// DEFLATE has no check of its own: most of these unpack to something.
    func testOneChangedCharacterIsRefusedWhereverItIs() throws {
        let whole = Array(PracticeLinkFixture.routine)
        let first = try XCTUnwrap(whole.firstIndex(of: "#")) + 2
        for index in first..<whole.count {
            var changed = whole
            changed[index] = whole[index] == "A" ? "B" : "A"
            try assertDamaged(String(changed), "character \(index)")
        }
    }

    func testWhatAChatAppLeavesAfterItIsIgnored() throws {
        let contents = try read(PracticeLinkFixture.routine).get()
        for after in [".", ")", "”", ":~:text=hello", "%20and"] {
            XCTAssertEqual(try? read(PracticeLinkFixture.routine + after).get(), contents, after)
        }
    }

    func testANewerFormatSaysToUpdate() throws {
        let newer = PracticeLinkFixture.routine.replacingOccurrences(of: "#1", with: "#2")
        guard case let .failure(reason) = try read(newer) else { return XCTFail("it opened") }
        XCTAssertEqual(reason.linkMessage,
                       "This link was made by a newer version of Red Moon. Update the app and try again.")
    }

    /// A short link can hold a very long practice: thirty million zeros fit in 39,000 characters.
    func testALinkCantFillThePhone() throws {
        func unpacked(_ count: Int) throws -> Data {
            let packed = try PracticeLinkPacking.packed(Data(count: count), dictionary: PracticeLink.dictionary)
            return try PracticeLinkPacking.unpacked(packed, dictionary: PracticeLink.dictionary,
                                                    atMost: PracticeLink.largestContents)
        }
        XCTAssertEqual(try unpacked(262_144).count, 262_144)
        XCTAssertThrowsError(try unpacked(262_145)) { XCTAssertEqual($0 as? PracticeLinkPacking.Failure, .tooLarge) }
        XCTAssertEqual(try read(base + "#1" + String(repeating: "A", count: 70_000)), .failure(.tooLarge))
    }

    func testAnythingAfterTheEndIsRefused() throws {
        let packed = try PracticeLinkPacking.packed(Data("{}".utf8), dictionary: PracticeLink.dictionary)
        XCTAssertThrowsError(try PracticeLinkPacking.unpacked(packed + Data([0]), dictionary: PracticeLink.dictionary,
                                                              atMost: 100))
    }

    /// Each says *link*, and what to do about it where there's something to do.
    func testNoneOfTheRefusalsCallsItAFile() {
        let every: [ReceiveFailure] = [.corrupt, .tooLarge, .futureVersion(message: "x"), .unsupportedKind]
            + SharedPracticeKind.allCases.map(ReceiveFailure.incomplete)
        for reason in every {
            let said = reason.linkMessage
            XCTAssertTrue(said.hasPrefix("Part of this link") || said.hasPrefix("This link"), said)
            XCTAssertFalse(reason.linkMessage.contains("file"), reason.linkMessage)
        }
    }
}
