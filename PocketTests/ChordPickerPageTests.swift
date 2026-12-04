import XCTest
@testable import Pocket

/// The chord picker's **pages** (ADR 0335): which pages a neck has, which page a shape lives on, where
/// *Add* and a swap open, and what the page header, an empty page and a search say. Pure, so it is tested
/// here: a wrong answer opens the sheet on the wrong page, and nothing on screen says why.
final class ChordPickerPageTests: XCTestCase {

    // MARK: - The pages

    func testGuitarHasTheSevenSetsInTheOrderThePickerHadThem() {
        XCTAssertEqual(ChordPickerPage.pages(for: .guitar),
                       [.myChords, .movable, .triads, .shells, .open, .susSixths, .jazz])
    }

    func testBassHasItsOwnChordsAndItsOwnShapes() {
        // Six-string geometry has no four-string reading (ADR 0164), so none of guitar's shape pages.
        XCTAssertEqual(ChordPickerPage.pages(for: .bass), [.myChords, .bass])
    }

    func testEveryPageHasItsOwnNameAndTab() {
        let pages = ChordPickerPage.allCases
        XCTAssertEqual(Set(pages.map(\.title)).count, pages.count)
        XCTAssertEqual(Set(pages.map(\.tabLabel)).count, pages.count)
        XCTAssertEqual(ChordPickerPage.susSixths.tabLabel, "Sus & 6ths")
        XCTAssertEqual(ChordPickerPage.susSixths.title, "Sus, 6ths, 9ths, dim & aug")
        XCTAssertEqual(ChordPickerPage.movable.tabLabel, "Movable")
        XCTAssertEqual(ChordPickerPage.open.title, "Open shapes")
    }

    // MARK: - Where a shape lives

    func testEachSetOfGripsIsItsOwnPage() {
        for grip in ChordGrip.tier1 { XCTAssertEqual(ChordPickerPage.page(of: grip), .movable) }
        for grip in ChordGrip.triads { XCTAssertEqual(ChordPickerPage.page(of: grip), .triads) }
        for grip in ChordGrip.shells { XCTAssertEqual(ChordPickerPage.page(of: grip), .shells) }
        for grip in ChordGrip.tier2 { XCTAssertEqual(ChordPickerPage.page(of: grip), .susSixths) }
        for grip in ChordGrip.tier3 { XCTAssertEqual(ChordPickerPage.page(of: grip), .jazz) }
    }

    func testEveryGripTheSwapCanMarkHasAPage() {
        // A grip a swap recognises but no page holds would open the sheet somewhere it isn't.
        for grip in ChordPicker.placeableGrips {
            XCTAssertNotNil(ChordPickerPage.page(of: grip), "\(grip.quality) \(grip.name) has no page")
        }
    }

    // MARK: - Where Add opens (D3)

    func testAddOpensWhereTheLastChordWasPicked() {
        XCTAssertEqual(ChordPickerPage.opening(remembered: "shells", instrument: .guitar), .shells)
        XCTAssertEqual(ChordPickerPage.opening(remembered: "myChords", instrument: .bass), .myChords)
    }

    func testAddOpensOnTheShapesUntilAChordHasBeenPicked() {
        // An empty My chords is no first page for a new player.
        XCTAssertEqual(ChordPickerPage.opening(remembered: "", instrument: .guitar), .movable)
        XCTAssertEqual(ChordPickerPage.opening(remembered: "", instrument: .bass), .bass)
    }

    func testARememberedPageTheNeckHasNotGotIsIgnored() {
        XCTAssertEqual(ChordPickerPage.opening(remembered: "shells", instrument: .bass), .bass)
        XCTAssertEqual(ChordPickerPage.opening(remembered: "bass", instrument: .guitar), .movable)
        XCTAssertEqual(ChordPickerPage.opening(remembered: "Shells", instrument: .guitar), .movable,
                       "a raw value is matched exactly")
    }

    // MARK: - Where a swap opens (D4)

    func testASwappedShapeOpensOnItsOwnPageAtAnyRoot() {
        for grip in ChordPicker.placeableGrips {
            for root in [0, 7] {
                let current = ChordPickerCurrent(grip.voicing(rootPitchClass: root))
                XCTAssertEqual(ChordPickerPage.swapping(current, instrument: .guitar),
                               ChordPickerPage.page(of: grip),
                               "\(grip.quality) \(grip.name) at \(root)")
            }
        }
    }

    func testASwappedOpenShapeOpensOnOpenUnlessAShapeMakesItToo() {
        // An F barre is the E-shape at F as well as an open-library chord: the shape wins, because it is
        // marked at every root and the open chip only where it sits.
        for voicing in ChordVoicing.library {
            let current = ChordPickerCurrent(voicing)
            let expected = current.grip.flatMap(ChordPickerPage.page(of:)) ?? .open
            XCTAssertEqual(ChordPickerPage.swapping(current, instrument: .guitar), expected, voicing.name)
        }
        XCTAssertEqual(ChordPickerPage.swapping(ChordPickerCurrent(.cMajor), instrument: .guitar), .open)
        XCTAssertEqual(ChordPickerPage.swapping(ChordPickerCurrent(.fBarre), instrument: .guitar), .movable)
    }

    func testASwappedBassShapeOpensOnBassShapes() throws {
        for shape in BassChordShape.all {
            let voicing = try XCTUnwrap(shape.voicings().first, shape.name)
            XCTAssertEqual(ChordPickerPage.swapping(ChordPickerCurrent(voicing), instrument: .bass), .bass,
                           shape.name)
        }
    }

    func testAChordOfThePlayersOwnOpensOnMyChords() {
        // A chord built in the placer matches no shape and no open chord: saved, it is marked there.
        let own = ChordVoicing("Mine", frets: [0, nil, nil, 9, nil, 8])
        XCTAssertNil(ChordPickerCurrent(own).grip)
        XCTAssertEqual(ChordPickerPage.swapping(ChordPickerCurrent(own), instrument: .guitar), .myChords)
    }

    // MARK: - The header

    func testTheArrowsStopAtEitherEnd() {
        let guitar = ChordPickerPage.pages(for: .guitar)
        XCTAssertNil(ChordPickerPage.myChords.neighbours(in: guitar).previous)
        XCTAssertEqual(ChordPickerPage.myChords.neighbours(in: guitar).next, .movable)
        XCTAssertEqual(ChordPickerPage.shells.neighbours(in: guitar).previous, .triads)
        XCTAssertEqual(ChordPickerPage.shells.neighbours(in: guitar).next, .open)
        XCTAssertEqual(ChordPickerPage.jazz.neighbours(in: guitar).previous, .susSixths)
        XCTAssertNil(ChordPickerPage.jazz.neighbours(in: guitar).next, "the pages don't wrap round")
        let bass = ChordPickerPage.pages(for: .bass)
        XCTAssertEqual(ChordPickerPage.bass.neighbours(in: bass).previous, .myChords)
        XCTAssertNil(ChordPickerPage.bass.neighbours(in: bass).next)
    }

    func testTheCaptionSaysWhereThePageSitsAndWhatItHolds() {
        let guitar = ChordPickerPage.pages(for: .guitar)
        XCTAssertEqual(ChordPickerPage.movable.caption(in: guitar, count: 12), "2 of 7 · 12 shapes")
        XCTAssertEqual(ChordPickerPage.open.caption(in: guitar, count: 1), "5 of 7 · 1 shape")
        XCTAssertEqual(ChordPickerPage.myChords.caption(in: guitar, count: 3), "1 of 7 · 3 chords")
        XCTAssertEqual(ChordPickerPage.myChords.caption(in: guitar, count: 1), "1 of 7 · 1 chord")
        XCTAssertEqual(ChordPickerPage.bass.caption(in: ChordPickerPage.pages(for: .bass), count: 9),
                       "2 of 2 · 9 shapes")
    }

    func testASwapsOwnPageNamesTheChordBeingSwapped() {
        let guitar = ChordPickerPage.pages(for: .guitar)
        XCTAssertEqual(ChordPickerPage.shells.caption(in: guitar, count: 12, swapping: "Cm7"),
                       "4 of 7 · swapping Cm7")
    }

    // MARK: - An empty page (D5) and a search (D2)

    func testAnEmptyPageSaysWhy() {
        XCTAssertEqual(ChordPickerPage.myChords.emptyMessage(rootName: nil, hasSavedChords: false).title,
                       "No saved chords yet")
        XCTAssertEqual(ChordPickerPage.myChords.emptyMessage(rootName: "D♭", hasSavedChords: false).title,
                       "No saved chords yet", "nothing saved at all says so, whatever the root")
        XCTAssertEqual(ChordPickerPage.myChords.emptyMessage(rootName: "D♭", hasSavedChords: true).title,
                       "No saved D♭ chords")
        XCTAssertEqual(ChordPickerPage.open.emptyMessage(rootName: "D♭", hasSavedChords: true).title,
                       "No open D♭ chords")
        XCTAssertTrue(ChordPickerPage.open.emptyMessage(rootName: "D♭", hasSavedChords: true).detail
            .contains("Any"), "an empty page at a root points back to Any")
    }

    func testTheSearchLineCountsMatchesAndPages() {
        XCTAssertEqual(ChordPickerPage.searchSummary(matches: 6, pages: 3), "6 matches on 3 pages")
        XCTAssertEqual(ChordPickerPage.searchSummary(matches: 1, pages: 1), "1 match on 1 page")
    }

    // MARK: - The remembered page's keys

    func testEachNeckKeepsItsOwnPageAndTheResetClearsBoth() throws {
        let guitarKey = AppSettings.chordPickerPageKey(for: .guitar)
        let bassKey = AppSettings.chordPickerPageKey(for: .bass)
        XCTAssertNotEqual(guitarKey, bassKey)
        let suite = "ChordPickerPageTests"
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        store.set("shells", forKey: guitarKey)
        store.set("myChords", forKey: bassKey)
        AppSettings.resetChordPickerPages(store: store)
        XCTAssertNil(store.string(forKey: guitarKey))
        XCTAssertNil(store.string(forKey: bassKey))
    }
}
