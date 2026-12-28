import SwiftUI
import XCTest
@testable import Pocket

/// A chord, a progression and a tab, sent and opened (ADR 0394): what the file holds, what's refused and why, and where
/// each one lands. Over **uninserted** models, as the other receive tests are.
@MainActor
final class SharedToolkitTests: XCTestCase {

    private let voicing = ChordVoicing("Cadd9", frets: [3, 3, 0, 2, 3, nil])
    private let steps = [ProgressionStep(0), ProgressionStep(9, .min7), ProgressionStep(5, bars: 2)]

    private var riff: WrittenTabPayload {
        let labels = [(3, 5), (3, 7), (2, 5), (2, 7)].map { PieceLabel.fretted(string: $0.0, fret: $0.1) }
        return WrittenTabPayload(content: TabContent(labels: labels, bars: [2],
                                                     sections: [TabSection(start: 0, name: "Verse")]),
                                 openMidi: FretboardDrill.guitarOpenMidi, tuningLabel: "Guitar · Standard")
    }

    private var chord: SentToolkitItem { SharedToolkitBuilder.item(SavedChord(voicing), appVersion: "1.8") }
    private var progression: SentToolkitItem {
        let draft = ProgressionDraft(name: "Chorus idea", tonic: 9, steps: steps)
        return SharedToolkitBuilder.item(SavedProgression(draft), appVersion: "1.8")
    }
    private var tab: SentToolkitItem {
        SharedToolkitBuilder.item(WrittenTab(title: "Riff idea", tabData: riff.encoded), appVersion: "1.8")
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
    private func refusal(_ sent: SentToolkitItem, _ change: (inout SharedPractice) -> Void) throws -> ReceiveFailure? {
        var payload = sent.payload
        change(&payload)
        if case let .failure(reason) = try read(payload) { return reason }
        return nil
    }

    private func json(_ text: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8))
    }

    // MARK: - There and back

    func testEachArrivesAsItWasSent() throws {
        for sent in [chord, progression, tab] {
            let landed = try item(sent, from: "Ade")
            XCTAssertEqual(landed.content, sent.content)
            XCTAssertEqual(landed.name, sent.name)
            XCTAssertEqual(landed.senderName, "Ade")
        }
    }

    /// A quarter bend, a slide off, and two strings hammered from frets of their own (ADR 0420).
    func testATabsNewestMarksArrive() throws {
        let hammered = [(2, 11), (1, 10)].map { string, fret in
            FrettedNote(string: string, fret: fret, leadIn: LeadIn(from: .fret(9), join: .legato))
        }
        let labels: [PieceLabel?] = [.fretted(hammered, into: nil),
                                     .fretted([FrettedNote(string: 2, fret: 7, quarterBend: true)], into: nil),
                                     .fretted([FrettedNote(string: 2, fret: 9, slideOff: .downward)], into: nil)]
        let payload = WrittenTabPayload(content: TabContent(labels: labels), openMidi: FretboardDrill.guitarOpenMidi,
                                        tuningLabel: "Guitar · Standard")
        let sent = SharedToolkitBuilder.item(WrittenTab(title: "Curl", tabData: payload.encoded), appVersion: "1.7")
        XCTAssertEqual(try item(sent).content, .tab(payload))
    }

    func testABassChordComesBackABassChord() throws {
        let bass = ChordVoicing("E", frets: [2, 2, 0, nil])
        let landed = try item(SharedToolkitBuilder.item(SavedChord(bass), appVersion: "1.8"))
        XCTAssertEqual(landed.content, .chord(bass))
        XCTAssertEqual(ToolkitCopy.what(landed.content, preference: .default), "Bass chord")
    }

    /// The id and the dates are the sender's own.
    func testTheSendersIdAndDatesStayBehind() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000), before = now.addingTimeInterval(-9_000_000)
        let mine = WrittenTab(title: "Riff idea", createdAt: before, changedAt: before, tabData: riff.encoded)
        let sent = SharedToolkitBuilder.item(mine, appVersion: "1.8", now: now)
        let record = try XCTUnwrap(sent.payload.writtenTabs?.first)
        XCTAssertNotEqual(record.uid, mine.uid)
        XCTAssertEqual([record.createdAt, record.changedAt], [now, now])
        XCTAssertNil(sent.payload.senderName, "who it's from is for the screen to say")
    }

    /// A build from before this reads the version, then the kind, which it names as one it can't open. A routine's file
    /// says nothing about chords.
    func testTheFormatIsStillVersionOneAndOtherFilesAreUntouched() throws {
        for sent in [chord, progression, tab] {
            let text = String(bytes: try ArchiveCoding.encode(sent.payload), encoding: .utf8) ?? ""
            XCTAssertEqual(sent.payload.schemaVersion, 1)
            XCTAssertTrue(text.contains("\"kind\" : \"\(sent.content.kind.rawValue)\""), text)
        }
        let drill = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.8")
        let text = String(bytes: try ArchiveCoding.encode(drill), encoding: .utf8) ?? ""
        XCTAssertFalse(text.isEmpty)
        for key in ["savedChords", "savedProgressions", "writtenTabs"] { XCTAssertFalse(text.contains(key), key) }
    }

    // MARK: - What's refused

    func testOneWithNothingInItSaysWhatIsMissing() throws {
        XCTAssertEqual(try refusal(chord) { $0.savedChords = nil }, .incomplete(.chord))
        XCTAssertEqual(try refusal(progression) { $0.savedProgressions = [] }, .incomplete(.progression))
        XCTAssertEqual(try refusal(tab) { $0.writtenTabs?[0].payload = nil }, .incomplete(.tab))
        let silent = try json(#"{"name":"X","frets":[null,null,null,null,null,null]}"#)
        XCTAssertEqual(try refusal(chord) { $0.savedChords?[0].voicing = silent }, .incomplete(.chord))
        let empty = try json(#"{"steps":[]}"#)
        XCTAssertEqual(try refusal(progression) { $0.savedProgressions?[0].payload = empty }, .incomplete(.progression))
        let unnamed = try json(#"{"labels":[null,null],"openMidi":[64,59,55,50,45,40]}"#)
        XCTAssertEqual(try refusal(tab) { $0.writtenTabs?[0].payload = unnamed }, .incomplete(.tab))
    }

    /// Anything this build would draw or play as something else.
    func testOneFromALaterBuildIsRefusedAndNeverHalfRead() throws {
        let quality = try json(#"{"steps":[{"semitones":0,"quality":"hendrix"}]}"#)
        XCTAssertEqual(try refusal(progression) { $0.savedProgressions?[0].payload = quality }, .newer)
        let version = try json(#"{"version":2,"steps":[{"semitones":0,"quality":"major"}]}"#)
        XCTAssertEqual(try refusal(progression) { $0.savedProgressions?[0].payload = version }, .newer)
        let seven = try json(#"{"name":"X","frets":[0,0,0,0,0,0,0]}"#)
        XCTAssertEqual(try refusal(chord) { $0.savedChords?[0].voicing = seven }, .newer)

        let strings = #""openMidi":[64,59,55,50,45,40]"#, note = #"{"kind":"fret","string":0,"fret":3}"#
        for later in [#"{"version":2,"labels":[\#(note)],\#(strings)}"#,
                      #"{"labels":[\#(note),{"kind":"harmonic","at":12}],\#(strings)}"#,
                      #"{"labels":[\#(note)],\#(strings),"meter":{"beats":"four"}}"#,
                      #"{"labels":[\#(note)],\#(strings),"lengths":[6,6]}"#,
                      #"{"labels":[\#(note)],\#(strings),"meter":{"beats":7,"noteValue":16}}"#,
                      #"{"labels":[{"kind":"fret","string":0,"fret":3,"bend":4}],\#(strings)}"#,
                      #"{"labels":[{"kind":"fret","string":0,"fret":3,"release":9}],\#(strings)}"#,
                      #"{"labels":[{"kind":"fret","string":0,"fret":3,"into":"tap"}],\#(strings)}"#,
                      #"{"labels":[{"kind":"fret","string":0,"fret":3,"slideOff":"sideways"}],\#(strings)}"#,
                      #"{"labels":[{"kind":"fret","string":0,"fret":3,"leadIn":{"from":2,"join":"tap"}}],\#(strings)}"#,
                      #"{"labels":[\#(note)],"openMidi":[64,59,55,50,45]}"#,
                      #"{"labels":[\#(note)]}"#] {
            let payload = try json(later)
            XCTAssertEqual(try refusal(tab) { $0.writtenTabs?[0].payload = payload }, .newer, later)
        }
    }

    func testOneFarTooLongIsRefused() throws {
        let step = #"{"semitones":0,"quality":"major"}"#
        let chords = try json("{\"steps\":[\(Array(repeating: step, count: 501).joined(separator: ","))]}")
        XCTAssertEqual(try refusal(progression) { $0.savedProgressions?[0].payload = chords }, .tooLarge)
        let notes = try json("{\"labels\":[\(Array(repeating: "null", count: 5_001).joined(separator: ","))]}")
        XCTAssertEqual(try refusal(tab) { $0.writtenTabs?[0].payload = notes }, .tooLarge)
    }

    func testOneThatIsntAChordIsRefused() throws {
        let text = try json(#""a chord""#)
        XCTAssertEqual(try refusal(chord) { $0.savedChords?[0].voicing = text }, .corrupt)
        XCTAssertEqual(try refusal(tab) { $0.writtenTabs?[0].payload = text }, .corrupt)
    }

    /// The button isn't offered for what the other phone would turn away.
    func testWhatWouldBeRefusedIsntOffered() {
        XCTAssertTrue(ToolkitContent.tab(riff).canBeSent)
        var old = riff
        old.openMidi = nil
        XCTAssertFalse(ToolkitContent.tab(old).canBeSent, "a tab from before its strings were kept")
        XCTAssertFalse(ToolkitContent.tab(WrittenTabPayload(content: TabContent())).canBeSent)
        XCTAssertFalse(ToolkitContent.progression(SavedProgressionPayload(steps: [])).canBeSent)
    }

    // MARK: - Words from a stranger

    func testNamesAreOneLineAndTheTuningIsRedMoonsOwn() throws {
        let landed = try item(tab.changed { payload in
            payload.writtenTabs?[0].title = "  Riff\nidea\u{202E}  "
            let words = #"{"labels":[{"kind":"fret","string":0,"fret":3}],"tuningLabel":"Visit my site","#
                + #""openMidi":[64,59,55,50,45,40],"sections":[{"start":0,"name":"Verse\n\u202Etwo"}]}"#
            payload.writtenTabs?[0].payload = try? JSONDecoder().decode(JSONValue.self, from: Data(words.utf8))
        })
        XCTAssertEqual(landed.name, "Riff idea")
        guard case let .tab(payload) = landed.content else { return XCTFail("not a tab") }
        XCTAssertEqual(payload.tuningLabel, "Guitar · Standard")
        XCTAssertEqual(payload.sections?.map(\.name), ["Verse two"])
    }

    // MARK: - Where it lands

    private func shelf(_ items: (String, ToolkitContent)...) -> [ToolkitShelfItem] {
        items.map { ToolkitShelfItem(name: $0.0, content: $0.1) }
    }

    func testAProgressionAndATabAreNamedAsASongsCopyIs() throws {
        let other = ToolkitContent.progression(SavedProgressionPayload(steps: [ProgressionStep(7)], tonic: 0))
        let received = try item(progression, from: "Ade")
        XCTAssertEqual(ReceivedToolkitBuilder.landing(received, among: []), ToolkitLanding(name: "Chorus idea"))
        XCTAssertEqual(ReceivedToolkitBuilder.landing(received, among: shelf(("chorus idea ", other))),
                       ToolkitLanding(name: "Chorus idea - Ade copy", clashes: true))
        XCTAssertEqual(ReceivedToolkitBuilder.landing(try item(progression), among: shelf(("Chorus idea", other))).name,
                       "Chorus idea - copy")
    }

    /// *Cadd9 - Ade copy* isn't a chord.
    func testAChordKeepsItsOwnName() throws {
        let mine = ToolkitContent.chord(ChordVoicing("Cadd9", frets: [0, 3, 0, 2, 3, nil]))
        let landing = ReceivedToolkitBuilder.landing(try item(chord, from: "Ade"), among: shelf(("Cadd9", mine)))
        XCTAssertEqual(landing, ToolkitLanding(name: "Cadd9", clashes: true))
        XCTAssertEqual(ToolkitCopy.clash(try item(chord, from: "Ade"), landing: landing),
                       "You have a chord called Cadd9 already. This one goes beside it.")
    }

    /// Capitals say which chord it is: C major 7 is no clash for C minor 7.
    func testAMinorChordIsntAMajorOne() throws {
        let major = ToolkitContent.chord(ChordVoicing("CM7", frets: [0, 0, 0, 2, 3, nil]))
        let shape = ChordVoicing("Cm7", frets: [3, 4, 3, 5, 3, nil])
        let minor = SharedToolkitBuilder.item(SavedChord(shape), appVersion: "1.8")
        XCTAssertEqual(ReceivedToolkitBuilder.landing(try item(minor, from: "Ade"), among: shelf(("CM7", major))),
                       ToolkitLanding(name: "Cm7"))
    }

    /// The name on the file is the chord's own: E♭ in a file called *E* would be read as another chord.
    func testTheFileIsCalledWhatItIs() {
        for name in ["E♭", "C♯", "B°", "G7♯9", "Chorus idea"] {
            XCTAssertEqual(SendToolkitSheet.fileName(for: name), "\(name).redmoonpractice")
        }
        XCTAssertEqual(SendToolkitSheet.fileName(for: "Am7/G"), "Am7-G.redmoonpractice")
    }

    func testOneThePlayerHasAlreadyIsntAddedAgain() throws {
        for (sent, name) in [(chord, "Cadd9"), (progression, "Chorus idea"), (tab, "Riff idea")] {
            let received = try item(sent, from: "Ade")
            XCTAssertTrue(ReceivedToolkitBuilder.landing(received, among: shelf((name, sent.content))).isHere, name)
            XCTAssertFalse(ReceivedToolkitBuilder.landing(received, among: shelf(("Mine", sent.content))).isHere,
                           "one they've renamed is theirs, so this lands beside it")
        }
        let received = try item(progression, from: "Ade")
        let copies = shelf(("Chorus idea - Ade copy 2", progression.content))
        XCTAssertTrue(ReceivedToolkitBuilder.landing(received, among: copies).isHere, "it's here as a copy")
    }

    /// The same chords from another key is another progression to someone who opens it.
    func testTheKeyAndTheStringsCount() {
        let ours = SavedProgressionPayload(steps: steps, tonic: 9)
        let theirs = SavedProgressionPayload(steps: steps, tonic: 2)
        XCTAssertFalse(ToolkitContent.progression(ours).isSame(as: .progression(theirs)))
        var dropped = riff
        dropped.openMidi = [64, 59, 55, 50, 45, 38]
        XCTAssertFalse(ToolkitContent.tab(riff).isSame(as: .tab(dropped)))
        var renamed = riff
        renamed.tuningLabel = "Guitar"
        XCTAssertTrue(ToolkitContent.tab(riff).isSame(as: .tab(renamed)), "a tuning's name is only words")
    }

    func testWhatCountsAsACopysName() {
        for name in ["Low Road", "low road ", "Low Road - Ade copy", "Low Road - Ade copy 12"] {
            XCTAssertTrue(SongCopyName.isCopy(name, of: "Low Road", sender: "Ade"), name)
        }
        for name in ["Low Road 2", "Low Road - copy", "Low Road - Ade copy two", "Lower Road"] {
            XCTAssertFalse(SongCopyName.isCopy(name, of: "Low Road", sender: "Ade"), name)
        }
        XCTAssertTrue(SongCopyName.isCopy("Low Road - copy", of: "Low Road", sender: nil))
    }

    func testTheRowIsTheReceiversOwn() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let made = ReceivedToolkitBuilder.landed(try item(progression), named: "Chorus idea - copy", at: now)
        let row = try XCTUnwrap(made as? SavedProgression)
        XCTAssertEqual(row.name, "Chorus idea - copy")
        XCTAssertEqual(row.createdAt, now)
        XCTAssertEqual(row.steps, steps)
        XCTAssertNotEqual(row.uid, progression.payload.savedProgressions?.first?.uid)
    }

    /// An unnamed tab is shown as *Untitled tab* and keeps no name, as one of the player's own has none. Beside another
    /// it needs one.
    func testAnUnnamedTab() throws {
        let sent = SharedToolkitBuilder.item(WrittenTab(tabData: riff.encoded), appVersion: "1.8")
        let received = try item(sent, from: "Ade")
        XCTAssertEqual(received.displayName, "Untitled tab")
        let alone = ReceivedToolkitBuilder.landing(received, among: [])
        XCTAssertEqual((ReceivedToolkitBuilder.landed(received, named: alone.name) as? WrittenTab)?.title, "")
        let mine = ToolkitContent.tab(WrittenTabPayload(content: TabContent(labels: [.muted])))
        let beside = ReceivedToolkitBuilder.landing(received, among: shelf(("Untitled tab", mine)))
        XCTAssertEqual((ReceivedToolkitBuilder.landed(received, named: beside.name) as? WrittenTab)?.title,
                       "Untitled tab - Ade copy")
    }

    // MARK: - Words

    func testAProgressionIsSaidInItsKey() {
        XCTAssertEqual(ToolkitCopy.what(progression.content, preference: .default), "3 chords in the key of A")
        let minor = SavedProgressionPayload(steps: [ProgressionStep(0, .minor)], tonic: 9)
        XCTAssertEqual(ToolkitCopy.what(.progression(minor), preference: .default), "1 chord in the key of A minor")
        XCTAssertEqual(ToolkitCopy.what(tab.content, preference: .default), "4 notes · 1 section · Guitar · Standard")
    }

    /// Each kind has its own page on the site, and its own words above the link.
    func testEachGoesAsALink() throws {
        for (sent, path, words) in [(chord, "/c#", "Cadd9: a chord for Red Moon."),
                                    (progression, "/p#", "Chorus idea: a chord progression for Red Moon."),
                                    (tab, "/t#", "Riff idea: a tab for Red Moon.")] {
            let message = try XCTUnwrap(PracticeLinkMessage(sent.payload))
            XCTAssertTrue(message.url.absoluteString.contains(path), message.url.absoluteString)
            XCTAssertEqual(message.words, words)
            let read = try PracticeLink.contents(of: message.url).flatMap(ReceivedPracticeBuilder.evaluate(data:)).get()
            guard case let .toolkit(item) = read else { return XCTFail("it read as something else") }
            XCTAssertEqual(item.content, sent.content)
        }
    }
}

private extension SentToolkitItem {
    /// The same, with its file changed: what a stranger could write.
    func changed(_ change: (inout SharedPractice) -> Void) -> SentToolkitItem {
        var payload = payload
        change(&payload)
        return SentToolkitItem(name: name, content: content, payload: payload)
    }
}

// MARK: - A long tab, drawn

extension SharedToolkitTests {

    /// In the preview, and on its own page once it's kept. With every row made at once, the longest somebody can send held
    /// the simulator still for sixteen seconds. Counted in layers, which a slow machine doesn't change, and on a tab long
    /// enough to show it that doesn't take the machine's memory when it fails.
    func testALongTabMakesNoMoreOfItselfThanAShortOne() throws {
        for headings in [false, true] {
            for (screen, view) in [("the preview", Self.preview), ("its page", Self.page)] {
                let short = try layers(view(Self.tab(of: 200, headings: headings)))
                let long = try layers(view(Self.tab(of: 1_500, headings: headings)))
                XCTAssertGreaterThan(short, 200, "\(screen) drew no tab, so this proves nothing")
                XCTAssertLessThan(long, short * 3 / 2, "\(screen), headings \(headings)")
            }
        }
    }

    private static func preview(_ tab: WrittenTabPayload) -> AnyView {
        AnyView(ScrollView { ToolkitContentView(content: .tab(tab), name: "Long") })
    }

    private static func page(_ tab: WrittenTabPayload) -> AnyView {
        AnyView(NavigationStack { WrittenTabView(tab: WrittenTab(title: "Long", tabData: tab.encoded)) })
    }

    private static func tab(of count: Int, headings: Bool) -> WrittenTabPayload {
        let sections = headings ? stride(from: 0, to: count, by: 100).map { TabSection(start: $0, name: "Verse") } : []
        let labels = (0..<count).map { PieceLabel.fretted(string: $0 % 6, fret: $0 % 12) }
        return WrittenTabPayload(content: TabContent(labels: labels, sections: sections),
                                 openMidi: FretboardDrill.guitarOpenMidi)
    }

    /// How many layers a screen comes to, once it's up.
    private func layers(_ view: AnyView) throws -> Int {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        func count(_ layer: CALayer) -> Int { (layer.sublayers ?? []).reduce(1) { $0 + count($1) } }
        return count(window.layer)
    }
}
