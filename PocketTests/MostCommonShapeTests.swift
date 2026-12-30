import XCTest
@testable import Pocket

/// **Another scale, root or layout opens on its most common shape** (ADR 0429). The editors make the change, then put the run
/// there. Which box that is in each scale and key is `RootToRootTests`' and `PublishedShapesTests`'. Pure, SwiftUI-free.
final class MostCommonShapeTests: XCTestCase {

    /// In every scale, key and layout, from any shape. Nothing else about the run changes.
    func testAScaleGoesToItsMostCommonShapeAndKeepsTheRest() {
        for scale in GuitarScale.allCases {
            for layout in scale.supportedLayouts {
                for position in 1...ScaleRun.positionCount(for: layout, scale: scale) {
                    for root in 0..<12 {
                        let run = ScaleRun(scale: scale, rootPitchClass: root, position: position, octaves: 1,
                                           roundTrip: false, notesPerBeat: 3, layout: layout, sequence: .groupsOfThree,
                                           startsFromLowestRoot: false, oneOctave: .upper, repeats: .onBeatOne,
                                           rootToRoot: .never)
                        var moved = run.onItsMostCommonShape
                        XCTAssertTrue(isMostCommon(moved), "\(scale) on \(root), \(layout) \(position)")
                        moved.position = position
                        XCTAssertEqual(moved, run, "it changed more than the shape")
                    }
                }
            }
        }
    }

    /// The badge says which box. Off the box there's none: three per string it's the pattern that starts on the root, and of
    /// the two diagonals the better known, which slides on the A and G strings.
    private func isMostCommon(_ run: ScaleRun) -> Bool {
        switch run.layout {
        case .box: return run.isMostCommon
        case .threePerString:
            return run.ascendingNotes.first.map { CAGEDShape.degree(of: $0, root: run.rootPitchClass) } == 0
        case .extended: return run.extendedShape == .agSlide
        }
    }

    func testAnArpeggioGoesToItsMostCommonShapeAndKeepsTheRest() {
        for quality in ArpeggioQuality.allCases {
            for position in 1...CAGEDShape.allCases.count {
                for root in 0..<12 {
                    let run = ArpeggioRun(quality: quality, rootPitchClass: root, position: position, octaves: 1,
                                          roundTrip: false, notesPerBeat: 3, sequence: .groupsOfThree,
                                          startsFromLowestRoot: false, oneOctave: .upper, repeats: .onBeatOne,
                                          rootToRoot: .never)
                    var moved = run.onItsMostCommonShape
                    XCTAssertTrue(moved.isMostCommon, "\(quality) on \(root), box \(position)")
                    moved.position = position
                    XCTAssertEqual(moved, run, "it changed more than the shape")
                }
            }
        }
    }
}
