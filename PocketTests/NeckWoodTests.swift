import XCTest
@testable import Pocket

/// The editors' **guitar neck** (ADR 0336 D7): where the wood, wires, inlays and strings go on the board the
/// spots sit on, and the **Names** switch's default and scope.
final class NeckWoodTests: XCTestCase {

    // MARK: - The strings thicken towards the low one

    func testAGuitarsSixStringsGoFromOneToTwoAndAHalfPoints() {
        XCTAssertEqual((0..<6).map { NeckWood.stringWidth($0, of: 6) }, [1, 1, 1.5, 1.5, 2, 2.5])
    }

    func testABassTakesTheThickEnd() {
        XCTAssertEqual((0..<4).map { NeckWood.stringWidth($0, of: 4) }, [1.5, 1.5, 2, 2.5])
        XCTAssertEqual((0..<5).map { NeckWood.stringWidth($0, of: 5) }, [1, 1.5, 1.5, 2, 2.5])
    }

    func testMoreStringsThanSixStayInRange() {
        XCTAssertEqual((0..<7).map { NeckWood.stringWidth($0, of: 7) }, [1, 1, 1, 1.5, 1.5, 2, 2.5])
    }

    // MARK: - A spot sits between two wires, as a fretted note does

    func testTheNutIsBetweenTheOpenColumnAndFretOne() {
        let open = NeckGeometry.center(string: 0, fret: 0, headroom: 0).x
        let first = NeckGeometry.center(string: 0, fret: 1, headroom: 0).x
        XCTAssertGreaterThan(NeckWood.nutX, open + NeckGeometry.cellSize / 2, "clear of the open column's spot")
        XCTAssertLessThan(NeckWood.nutX, first - NeckGeometry.cellSize / 2, "clear of fret 1's")
    }

    func testEveryFretsSpotIsBetweenItsWireAndTheOneBefore() {
        for fret in 1...24 {
            let spot = NeckGeometry.center(string: 2, fret: fret, headroom: 16).x
            let half = NeckGeometry.cellSize / 2
            XCTAssertLessThan(NeckWood.wireX(before: fret), spot - half, "fret \(fret)")
            XCTAssertGreaterThan(NeckWood.wireX(before: fret + 1), spot + half, "fret \(fret)")
        }
    }

    // MARK: - The inlays are a real neck's, on the wood

    func testTheInlaysAreTheFretsARealNeckMarks() {
        let inlays = NeckWood.inlays(stringCount: 6, maxFret: 24, headroom: 16)
        let frets = inlays.map { Int(($0.x - NeckGeometry.cellSize / 2) / NeckGeometry.pitch) }
        XCTAssertEqual(frets, [3, 5, 7, 9, 12, 12, 15, 17, 19, 21, 24, 24])
    }

    func testASingleInlaySitsBetweenTheGAndDStrings() {
        let inlay = NeckWood.inlays(stringCount: 6, maxFret: 12, headroom: 16)[0]
        let gString = NeckGeometry.center(string: 2, fret: 3, headroom: 16)
        let dString = NeckGeometry.center(string: 3, fret: 3, headroom: 16)
        XCTAssertEqual(inlay, CGPoint(x: gString.x, y: (gString.y + dString.y) / 2))
    }

    func testTheTwelfthsTwoSitAStringEitherSideOfTheMiddle() {
        let twelfth = NeckWood.inlays(stringCount: 6, maxFret: 12, headroom: 16).suffix(2)
        let rows = (1...4).map { NeckGeometry.center(string: $0, fret: 12, headroom: 16) }
        XCTAssertEqual(Array(twelfth), [CGPoint(x: rows[0].x, y: (rows[0].y + rows[1].y) / 2),
                                        CGPoint(x: rows[2].x, y: (rows[2].y + rows[3].y) / 2)],
                       "between B and G, and between D and A")
    }

    func testNoInlayPastTheLastFret() {
        XCTAssertEqual(NeckWood.inlays(stringCount: 6, maxFret: 9, headroom: 0).count, 4)
        XCTAssertEqual(NeckWood.inlays(stringCount: 4, maxFret: 22, headroom: 0).count, 10)
    }

    // MARK: - The Names switch (built as proposed, for Tomisin to confirm)

    func testNamesAreOnUntilTurnedOff() {
        XCTAssertTrue(AppSettings.neckShowsNamesDefault)
    }

    func testTheThreeEditorsShareOneSwitch() {
        let keys = Set([NeckEditorVoice.naming, .writing, .drawing].map(AppSettings.neckShowsNamesKey(for:)))
        XCTAssertEqual(keys, [AppSettings.Key.neckShowsNames])
    }

    func testEachEditorHasAnIdOfItsOwnForWhenTheyDont() {
        XCTAssertEqual(Set([NeckEditorVoice.naming, .writing, .drawing].map(\.id)).count, 3)
    }

    func testTheUITestResetClearsTheSwitch() throws {
        let suite = "NeckWoodTests.reset"
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        store.set(false, forKey: AppSettings.Key.neckShowsNames)
        store.set(false, forKey: "\(AppSettings.Key.neckShowsNames).\(NeckEditorVoice.drawing.id)")
        AppSettings.resetNeckNames(store: store)
        XCTAssertNil(store.object(forKey: AppSettings.Key.neckShowsNames))
        XCTAssertNil(store.object(forKey: "\(AppSettings.Key.neckShowsNames).\(NeckEditorVoice.drawing.id)"))
    }
}
