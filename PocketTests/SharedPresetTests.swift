import XCTest
@testable import Pocket

/// **A metronome preset, sent and opened** (ADR 0415 D3, D4): what goes, what's refused and why, what the preview says and
/// where it lands. Over **uninserted** models, as the other receive tests are.
@MainActor
final class SharedPresetTests: XCTestCase {

    /// Everything on, with nothing in it as a new metronome has it, so nothing is left out of what's written.
    private var busy: MetronomePresetSetting {
        var band = BandSetup(clickOn: true, clickLevel: 0.65)
        band.drone.isOn = true
        band.drone.level = 0.31
        band.chords.isOn = true
        band.chords.level = 0.42
        band.chords.loop = ChordLoop(bars: [LoopBar(LoopChord(letter: 5, quality: .minor)),
                                            LoopBar(LoopChord(letter: 6, accidental: -1), split: LoopSplit(
                                                beat: 2, chord: LoopChord(letter: 4, quality: .dom7))),
                                            LoopBar()],
                                     key: 9, rhythm: .push)
        band.groove.isOn = true
        band.groove.level = 0.53
        return setting(96, .standard, beats: [.accent, .ghost, .off, .beat], subdivision: .eighths, swing: .medium,
                       band: band)
    }

    private func setting(_ bpm: Int, _ meter: TimeSignature, beats: [BeatState]? = nil, grouping: [Int]? = nil,
                         subdivision: Subdivision = .none, swing: Swing = .straight,
                         band: BandSetup? = nil) -> MetronomePresetSetting {
        MetronomePresetSetting(bpm: bpm, signature: meter, beats: beats ?? BeatState.defaults(for: meter),
                               grouping: grouping ?? meter.defaultGrouping, subdivision: subdivision, swing: swing,
                               band: band)
    }

    /// `busy` with its band changed.
    private func busy(_ change: (inout BandSetup) -> Void) -> MetronomePresetSetting {
        guard var band = busy.band else { return busy }
        change(&band)
        return setting(96, .standard, beats: busy.beats, subdivision: .eighths, swing: .medium, band: band)
    }

    private func sent(_ setting: MetronomePresetSetting, named name: String = "Slow shuffle") -> SentToolkitItem {
        SharedToolkitBuilder.item(MetronomePreset(name: name, setting: setting), appVersion: "1.7")
    }

    private func read(_ payload: SharedPractice) throws -> Result<ReceivedPractice, ReceiveFailure> {
        ReceivedPracticeBuilder.evaluate(data: try ArchiveCoding.encode(payload))
    }

    private func item(_ sent: SentToolkitItem, from sender: String? = nil) throws -> ReceivedToolkitItem {
        var payload = sent.payload
        payload.senderName = sender
        guard case let .toolkit(item) = try read(payload).get() else {
            throw ReceivedRoutineFixture.UnexpectedKind(name: sent.name)
        }
        return item
    }

    /// The failure a changed file gets, or `nil` when it opens.
    private func refusal(_ change: (inout MetronomePresetRecord) -> Void) throws -> ReceiveFailure? {
        var payload = sent(busy).payload
        var record = try XCTUnwrap(payload.metronomePresets?.first)
        change(&record)
        payload.metronomePresets = [record]
        if case let .failure(reason) = try read(payload) { return reason }
        return nil
    }

    private func json(_ text: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8))
    }

    // MARK: - There and back

    /// Every choice the metronome has, one at a time: each meter in each of its groupings, each state a beat can be in,
    /// each subdivision and swing, and everything there is to pick for the drone, the chords and the groove.
    private var everyChoice: [MetronomePresetSetting] {
        var all = [busy, setting(40, .standard), busy { $0.clickOn = false }]
        for meter in TimeSignature.presets {
            all.append(setting(120, meter, band: busy.band))
            all += meter.groupings.map { setting(120, meter, grouping: $0, band: busy.band) }
        }
        all += BeatState.allCases.map { setting(90, .standard, beats: [$0, .beat, $0, .accent]) }
        for subdivision in Subdivision.allCases {
            let swings = Swing.applies(to: subdivision) ? Swing.allCases : [.straight]
            all += swings.map { setting(90, .standard, subdivision: subdivision, swing: $0) }
        }
        all += DroneSound.allCases.map { sound in busy { $0.drone.sound = sound } }
        all += DroneVoicing.allCases.map { voicing in busy { $0.drone.voicing = voicing } }
        all += DroneRegister.allCases.map { register in busy { $0.drone.register = register } }
        all += (0..<12).map { key in busy { ($0.drone.followsChords, $0.drone.pitchClass) = (false, key) } }
        all += ChordGrip.Quality.allCases.map { quality in
            busy { $0.chords.loop.bars[0].chord?.quality = quality }
        }
        for sound in ChordSound.allCases {
            all += ChordRhythm.shelves(for: sound).flatMap(\.rhythms).map { rhythm in
                busy { ($0.chords.loop.sound, $0.chords.loop.picked) = (sound, rhythm) }
            }
        }
        all.append(busy { $0.chords.loop.own.tap(1, beatsPerBar: 4) })
        all += DrumGroove.all.map { groove in busy { $0.groove.groove = groove.id } }
        all.append(busy { $0.groove.fills = true })
        return all
    }

    /// By file, and by link, which packs it smaller.
    func testEveryChoiceArrivesAsItWasSent() throws {
        XCTAssertGreaterThanOrEqual(everyChoice.count, 90)
        for setting in everyChoice {
            XCTAssertEqual(try item(sent(setting)).content, .preset(setting), "\(setting)")
            let message = try XCTUnwrap(PracticeLinkMessage(sent(setting).payload), "\(setting)")
            XCTAssertEqual(try item(behind: message).content, .preset(setting), "by link: \(setting)")
        }
    }

    /// A link has its own page on the site, and its own words above it.
    func testItGoesAsALink() throws {
        let message = try XCTUnwrap(PracticeLinkMessage(sent(busy).payload))
        XCTAssertEqual(message.url.path, "/m")
        XCTAssertEqual(message.words, "Slow shuffle: a metronome preset for Red Moon.")
        XCTAssertEqual(try item(behind: message).name, "Slow shuffle")
    }

    private func item(behind message: PracticeLinkMessage) throws -> ReceivedToolkitItem {
        let read = try PracticeLink.contents(of: message.url).flatMap(ReceivedPracticeBuilder.evaluate(data:)).get()
        guard case let .toolkit(item) = read else {
            throw ReceivedRoutineFixture.UnexpectedKind(name: message.words)
        }
        return item
    }

    /// The most a metronome holds: 64 bars, each split, no two alike beside each other. Whichever way it goes, it goes whole.
    func testTheLongestOneArrivesWhole() throws {
        let qualities = ChordGrip.Quality.allCases
        let long = busy { band in
            band.chords.loop.bars = (0..<ChordLoop.mostBars).map { bar in
                LoopBar(LoopChord(letter: bar % 7, accidental: bar % 3 - 1, quality: qualities[bar % qualities.count]),
                        split: LoopSplit(beat: 1 + bar % 3, chord: LoopChord(letter: (bar * 5) % 7, quality: .min7)))
            }
        }
        XCTAssertEqual(try item(sent(long)).content, .preset(long))
        let link = PracticeLinkMessage(sent(long).payload)
        let note = SendWay.note(.preset, chosen: .link, fitsInALink: link != nil)
        XCTAssertEqual(note, link == nil
            ? "This preset is too big for a link, so it goes as a file."
            : "The preset is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy.")
    }

    /// One saved before presets kept the band (ADR 0364) goes as what it plays: the click alone.
    func testOneFromBeforeTheBandGoesAsTheClickAlone() throws {
        let plain = setting(84, .standard)
        XCTAssertNil(sent(plain).payload.metronomePresets?.first?.metronomeSetup)
        XCTAssertEqual(try item(sent(plain)).content, .preset(plain))
    }

    /// The id and the date are the sender's own.
    func testTheSendersIdAndDateStayBehind() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let mine = MetronomePreset(name: "Slow shuffle", setting: busy)
        mine.createdAt = now.addingTimeInterval(-9_000_000)
        let record = try XCTUnwrap(SharedToolkitBuilder.item(mine, appVersion: "1.7", now: now)
            .payload.metronomePresets?.first)
        XCTAssertNotEqual(record.uid, mine.uid)
        XCTAssertEqual(record.createdAt, now)
        XCTAssertNil(sent(busy).payload.senderName, "who it's from is for the screen to say")
    }

    /// A setting a later build added is kept on this phone, and doesn't go: the other phone would be told it's too old for
    /// a preset this one wrote.
    func testWhatALaterBuildLeftInOneStaysBehind() throws {
        let mine = MetronomePreset(name: "Slow shuffle", setting: busy)
        guard case var .object(fields) = try XCTUnwrap(JSONValue.decoding(mine.metronomeSetupPayload)) else {
            return XCTFail("a setup is an object")
        }
        fields["withdrawal"] = .string("two bars")
        mine.metronomeSetupPayload = try JSONEncoder().encode(JSONValue.object(fields))
        XCTAssertEqual(try item(SharedToolkitBuilder.item(mine, appVersion: "1.7")).content, .preset(busy))
    }

    // MARK: - What's refused

    func testOneWithNothingInItSaysWhatIsMissing() throws {
        for nothing in [nil, []] as [[MetronomePresetRecord]?] {
            var payload = sent(busy).payload
            payload.metronomePresets = nothing
            guard case let .failure(reason) = try read(payload) else { return XCTFail("it opened") }
            XCTAssertEqual(reason, .incomplete(.preset))
        }
    }

    /// **Never half-played** (ADR 0415 D4). Every word in the file changed for one this build doesn't know, and every part
    /// of it given a setting this build hasn't got, one at a time. Each would play as something else, or drop the setting
    /// without a word.
    func testAnythingThisBuildDoesntKnowIsRefusedWhereverItIs() throws {
        let setup = try XCTUnwrap(sent(busy).payload.metronomePresets?.first?.metronomeSetup)
        let changed = setup.withEachWordChanged(to: "later") + setup.withEachPartGiven("later", .integer(1))
        XCTAssertGreaterThanOrEqual(changed.count, 30, "\(changed.map(\.place))")
        for change in changed {
            XCTAssertEqual(try refusal { $0.metronomeSetup = change.value }, .newer, change.place)
        }
        XCTAssertNil(try refusal { $0.metronomeSetup = setup }, "untouched, it opens")
    }

    func testAMeterAGrooveOrARowThisBuildHasntGotIsRefused() throws {
        XCTAssertEqual(try refusal { ($0.beatsPerBar, $0.noteValue) = (5, 8) }, .newer)
        XCTAssertEqual(try refusal { $0.beatsPerBar = 99 }, .newer)
        for value in [64, 3, 0, -4] {
            XCTAssertEqual(try refusal { $0.noteValue = value }, .newer, "4/\(value) isn't 4/4")
        }
        XCTAssertEqual(try refusal { $0.beatsPerBar = 3 }, .newer, "a row of four in a bar of three")
        let swung = try json(#"{"subdivision":"triplets","swing":"hard"}"#)
        XCTAssertEqual(try refusal { $0.metronomeSetup = swung }, .newer, "triplets don't swing")
        let odd = setting(90, TimeSignature.forStored(beats: 5, noteValue: 8, accentBeats: [0, 3]))
        XCTAssertFalse(ToolkitContent.preset(odd).canBeSent, "and none is offered that would be")
        XCTAssertFalse(ToolkitContent.preset(busy { $0.groove.groove = DrumGroove.Name("bossa") }).canBeSent)
        XCTAssertTrue(ToolkitContent.preset(busy).canBeSent)
    }

    func testOneThatIsntAPresetOrIsFarTooLongIsRefused() throws {
        XCTAssertEqual(try refusal { $0.metronomeSetup = .string("a preset") }, .corrupt)
        let bars = Array(repeating: JSONValue.null, count: ReceivedPracticeLimits.mostContentItems + 1)
        let long = JSONValue.object(["band": .object(["chords": .object(["loop": .object(["bars": .array(bars)])])])])
        XCTAssertEqual(try refusal { $0.metronomeSetup = long }, .tooLarge)
        let cut = JSONValue.object(["band": .object(["chords": .object(["loop": .object([
            "bars": .array(Array(bars.prefix(ChordLoop.mostBars + 1))), "key": .integer(0)])])])])
        XCTAssertEqual(try refusal { $0.metronomeSetup = cut }, .newer, "a bar over what a loop holds here")
    }
}

// MARK: - From a stranger

extension SharedPresetTests {

    /// A number that's only out of range is held (ADR 0356 D2), as in anything else that's sent.
    func testNumbersAreHeldToWhatTheMetronomeHas() throws {
        var payload = sent(busy).payload
        payload.metronomePresets?[0].bpm = 9_999
        payload.metronomePresets?[0].metronomeSetup = try json(#"""
        {"band":{"click":{"on":true,"level":40},"drone":{"on":true,"key":99,"level":-3,"followsChords":false},
         "chords":{"on":true,"loop":{"key":14,"rhythm":"push","sound":"keys","guitarRhythm":"folk",
         "bars":[{"chord":{"letter":99,"accidental":7,"quality":"major"},"split":{"beat":-5}}]}}}}
        """#)
        guard case let .toolkit(landed) = try read(payload).get(), case let .preset(held) = landed.content else {
            return XCTFail("it didn't open")
        }
        XCTAssertEqual(held.bpm, StandaloneMetronomeEngine.bpmRange.upperBound)
        let band = try XCTUnwrap(held.band)
        XCTAssertEqual([band.clickLevel, band.drone.level], [1, 0])
        XCTAssertTrue((0..<12).contains(band.drone.pitchClass))
        XCTAssertEqual(band.chords.loop.key, 2)
        XCTAssertEqual(band.chords.loop.bars, [LoopBar(LoopChord(letter: 6, accidental: 1),
                                                       split: LoopSplit(beat: 1, chord: nil))])
    }

    /// A metronome keeps its click's level between visits and never the switch, so a click sent turned right down would leave
    /// the player's own silent from then on, with its switch on.
    func testAClickSentTurnedRightDownArrivesOff() throws {
        for isOn in [true, false] {
            let silent = busy { ($0.clickOn, $0.clickLevel) = (isOn, 0) }
            let off = busy { ($0.clickOn, $0.clickLevel) = (false, 1) }
            XCTAssertEqual(try item(sent(silent)).content, .preset(off))
            XCTAssertEqual(off.parts.first, .init(name: "Click", value: "Off"), "and the card says so")
        }
        let quiet = busy { $0.clickLevel = 0.05 }
        XCTAssertEqual(try item(sent(quiet)).content, .preset(quiet), "a quiet one is what they sent")
    }

    func testItsNameIsOneLineOfTheLengthOneIsGivenHere() throws {
        var payload = sent(busy).payload
        payload.metronomePresets?[0].name = "  Slow\nshuffle\u{202E} for the end of the night  "
        guard case let .toolkit(landed) = try read(payload).get() else { return XCTFail("it didn't open") }
        XCTAssertEqual(landed.name, "Slow shuffle for the end")
        payload.metronomePresets?[0].name = " \n "
        guard case let .toolkit(unnamed) = try read(payload).get() else { return XCTFail("it didn't open") }
        XCTAssertEqual(unnamed.displayName, "Untitled preset")
        XCTAssertEqual(ReceivedToolkitBuilder.landing(unnamed, among: []).name, "Untitled preset")
    }

    // MARK: - Where it lands

    /// Its name has 24 characters to fit in, and *Slow shuffle - Ade copy* takes most of them.
    func testItKeepsItsNameBesideOneOfTheSame() throws {
        let received = try item(sent(busy), from: "Ade")
        XCTAssertEqual(ReceivedToolkitBuilder.landing(received, among: []), ToolkitLanding(name: "Slow shuffle"))
        let mine = ToolkitShelfItem(name: "Slow shuffle", content: .preset(setting(60, .standard)))
        let landing = ReceivedToolkitBuilder.landing(received, among: [mine])
        XCTAssertEqual(landing, ToolkitLanding(name: "Slow shuffle", clashes: true))
        XCTAssertEqual(ToolkitCopy.clash(received, landing: landing),
                       "You have a preset called Slow shuffle already. This one goes beside it.")
    }

    func testOneThePlayerHasAlreadyIsntAddedAgain() throws {
        let received = try item(sent(busy), from: "Ade")
        func shelf(_ name: String, _ setting: MetronomePresetSetting) -> [ToolkitShelfItem] {
            [ToolkitShelfItem(name: name, content: .preset(setting))]
        }
        XCTAssertTrue(ReceivedToolkitBuilder.landing(received, among: shelf("Slow shuffle", busy)).isHere)
        XCTAssertFalse(ReceivedToolkitBuilder.landing(received, among: shelf("Mine", busy)).isHere,
                       "one they've renamed is theirs, so this lands beside it")
        let louder = busy { $0.drone.level = 0.9 }
        XCTAssertFalse(ReceivedToolkitBuilder.landing(received, among: shelf("Slow shuffle", louder)).isHere)
    }

    func testTheRowIsTheReceiversOwn() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000), sent = sent(busy)
        let row = try XCTUnwrap(ReceivedToolkitBuilder.landed(try item(sent), named: "Slow shuffle", at: now)
            as? MetronomePreset)
        XCTAssertEqual(row.name, "Slow shuffle")
        XCTAssertEqual(row.createdAt, now)
        XCTAssertEqual(row.setting, busy)
        XCTAssertNotEqual(row.uid, sent.payload.metronomePresets?.first?.uid)
    }

    // MARK: - What the preview says

    func testTheCardNamesTheBarAndEveryPartThatPlays() throws {
        XCTAssertEqual(busy.bar, "4/4 · Custom · ♫ · Swing medium")
        XCTAssertEqual(setting(90, .standard).bar, "4/4")
        XCTAssertEqual(busy.parts.map(\.name), ["Drone", "Chords", "Groove"])
        XCTAssertEqual(busy.parts.first { $0.name == "Chords" }?.value, "Am–B♭–G7 · Push")
        XCTAssertEqual(busy { $0.clickOn = false }.parts.first, .init(name: "Click", value: "Off"))
        XCTAssertEqual(busy { ($0.drone.isOn, $0.chords.isOn) = (false, false) }.parts.map(\.name), ["Groove"])
        XCTAssertTrue(setting(90, .standard).parts.isEmpty, "the click alone")
    }

    /// A groove with none in the preset's meter rests, so it isn't said to play.
    func testAGrooveThatRestsIsntNamed() throws {
        let five = try XCTUnwrap(TimeSignature.presets.first { $0.name == "5/4" })
        let resting = try XCTUnwrap(DrumGroove.all.first { !$0.fits(beatsPerBar: five.beats) })
        var band = BandSetup()
        band.groove.isOn = true
        band.groove.groove = resting.id
        XCTAssertTrue(setting(90, five, band: band).parts.isEmpty)
        XCTAssertEqual(setting(90, .standard, band: band).parts.map(\.value),
                       resting.fits(beatsPerBar: 4) ? [resting.title] : [])
    }

    func testSendingSaysWhatGoes() {
        XCTAssertEqual(ToolkitCopy.what(sent(busy).content, preference: .default), busy.summary)
        XCTAssertEqual(SendToolkitSheet.fileName(for: "Slow shuffle"), "Slow shuffle.redmoonpractice")
    }
}

// MARK: - The file, changed one place at a time

/// A copy of a preset's setup with one thing in it changed, and where.
private struct ChangedSetup {
    let place: String
    let value: JSONValue
}

private extension JSONValue {
    /// A copy for each word in it, with that word changed.
    func withEachWordChanged(to word: String, at place: String = "") -> [ChangedSetup] {
        if case .string = self { return [ChangedSetup(place: place, value: .string(word))] }
        return inside(at: place) { $0.withEachWordChanged(to: word, at: $1) }
    }

    /// A copy for each object in it, itself first, with one more key in that object.
    func withEachPartGiven(_ key: String, _ value: JSONValue, at place: String = "") -> [ChangedSetup] {
        var copies: [ChangedSetup] = []
        if case var .object(fields) = self {
            fields[key] = value
            copies.append(ChangedSetup(place: "\(place).\(key)", value: .object(fields)))
        }
        return copies + inside(at: place) { $0.withEachPartGiven(key, value, at: $1) }
    }

    /// A copy of this for each changed copy of something inside it.
    private func inside(at place: String, changing: (JSONValue, String) -> [ChangedSetup]) -> [ChangedSetup] {
        var copies: [ChangedSetup] = []
        switch self {
        case let .array(items):
            for index in items.indices {
                for change in changing(items[index], "\(place)[\(index)]") {
                    var changed = items
                    changed[index] = change.value
                    copies.append(ChangedSetup(place: change.place, value: .array(changed)))
                }
            }
        case let .object(fields):
            for (key, field) in fields.sorted(by: { $0.key < $1.key }) {
                for change in changing(field, "\(place).\(key)") {
                    var changed = fields
                    changed[key] = change.value
                    copies.append(ChangedSetup(place: change.place, value: .object(changed)))
                }
            }
        case .null, .bool, .integer, .number, .string:
            break
        }
        return copies
    }
}
