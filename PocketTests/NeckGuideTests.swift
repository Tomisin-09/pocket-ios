import XCTest
@testable import Pocket

/// Draw your own's guide on the shared neck (ADR 0107, ADR 0336 D1): which spots it marks, and its root.
final class NeckGuideTests: XCTestCase {

    private let gMinor = NeckGuide(pitchClasses: [7, 9, 10, 0, 2, 3, 5], root: 7)

    func testItMarksTheRootTheTonesAndNothingElse() {
        XCTAssertEqual(gMinor.mark(pitchClass: 7), .root)
        XCTAssertEqual(gMinor.mark(pitchClass: 10), .tone)
        XCTAssertNil(gMinor.mark(pitchClass: 11), "B isn't in G natural minor")
    }

    func testAnyOctaveOfAPitchReadsTheSame() {
        XCTAssertEqual(gMinor.mark(pitchClass: 55), .root, "MIDI 55 is a G")
        XCTAssertEqual(gMinor.mark(pitchClass: -5), .root, "-5 wraps to 7")
    }

    // MARK: - The pill (ADR 0337 D2)

    func testThePillSaysOffUntilAScaleIsPickedWhateverTheKey() {
        XCTAssertEqual(FretboardDrillEditor.guideTitle(scale: nil, root: 9, spelling: .sharps), "Off")
    }

    func testThePillSaysTheKeyThenTheScaleSpelledAsAsked() {
        XCTAssertEqual(FretboardDrillEditor.guideTitle(scale: "Minor Pentatonic", root: 9, spelling: .sharps),
                       "A Minor Pentatonic")
        XCTAssertEqual(FretboardDrillEditor.guideTitle(scale: "Dorian", root: 1, spelling: .sharps), "C♯ Dorian")
        XCTAssertEqual(FretboardDrillEditor.guideTitle(scale: "Dorian", root: 1, spelling: .flats), "D♭ Dorian")
    }

    // MARK: - Kept on the phone (ADR 0337 D6)

    func testTheArpeggiosListIsToldApartFromTheScales() {
        XCTAssertTrue(ScaleReference.isArpeggios(ScaleReference.arpeggios))
        XCTAssertFalse(ScaleReference.isArpeggios(ScaleReference.all))
        XCTAssertFalse(ScaleReference.isArpeggios([]), "an empty list is no one's")
    }

    func testTheScalesAndTheArpeggiosEachKeepTheirOwnGuide() {
        XCTAssertEqual(AppSettings.drawGuideKey(arpeggios: false), AppSettings.Key.drawGuideScale)
        XCTAssertEqual(AppSettings.drawGuideKey(arpeggios: true), AppSettings.Key.drawGuideArpeggio)
        XCTAssertNotEqual(AppSettings.Key.drawGuideScale, AppSettings.Key.drawGuideArpeggio)
    }

    /// What's kept is a name, read back against the canvas's own list: one the list doesn't hold is off.
    func testAKeptNameIsOnlyAGuideOnTheListThatHasIt() {
        XCTAssertTrue(ScaleReference.all.contains { $0.name == "Minor Pentatonic" })
        XCTAssertFalse(ScaleReference.arpeggios.contains { $0.name == "Minor Pentatonic" })
    }

    func testTheUITestResetClearsBothGuidesAndTheKey() throws {
        let suite = "NeckGuideTests.reset"
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let keys = [AppSettings.Key.drawGuideScale, AppSettings.Key.drawGuideArpeggio, AppSettings.Key.drawGuideRoot]
        store.set("Minor Pentatonic", forKey: keys[0])
        store.set("Minor 7", forKey: keys[1])
        store.set(9, forKey: keys[2])
        AppSettings.resetDrawGuide(store: store)
        for key in keys { XCTAssertNil(store.object(forKey: key), key) }
    }
}
