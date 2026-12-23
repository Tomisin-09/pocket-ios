import SwiftUI
import XCTest
@testable import Pocket

/// What stands beside a run on an iPad on its side, and how its step chart finds its height (ADR 0382 D4).
@MainActor
final class RunSidePaneTests: XCTestCase {

    private func chart(steps: Int = 5, at index: Int?) -> RunChart {
        let plateaus = (0..<steps).map { CommandRamp.Plateau(bpm: 80 + $0, intervals: 4) }
        return RunChart(plateaus: plateaus, command: 80, currentIndex: index)
    }

    // MARK: - The paused chart

    func testAPausedChartSaysWhichStepItsOn() {
        XCTAssertEqual(chart(at: 0).stepLine, "Step 1 of 5")
        XCTAssertEqual(chart(at: 4).stepLine, "Step 5 of 5")
        XCTAssertNil(chart(at: nil).stepLine, "stopped, it has no step")
        XCTAssertNil(chart(steps: 1, at: 0).stepLine, "a run of one step has none to count")
    }

    // MARK: - What a block adds under the routine's list

    /// Each run of a block has a screen of its own. The list draws what the one on stage said, and never the last
    /// one's: a rest says nothing at all.
    func testTheListOnlyDrawsWhatTheBlockOnStageSaid() {
        let aside = RoutineBlockAside()
        XCTAssertNil(aside.content(for: "1-1"))
        var opened = 0
        aside.say(.init(words: .init(settings: "70 → 80"), openSettings: { opened += 1 }, save: {}), for: "1-1")
        XCTAssertEqual(aside.content(for: "1-1")?.words.settings, "70 → 80")
        aside.content(for: "1-1")?.openSettings()
        XCTAssertEqual(opened, 1)
        XCTAssertNil(aside.content(for: "2-1"), "the next block")
        XCTAssertNil(aside.content(for: "1-2"), "the next rep")

        aside.say(.init(words: .init(chart: chart(at: 2)), openSettings: {}, save: {}), for: "1-1")
        XCTAssertNil(aside.content(for: "1-1")?.words.settings, "paused, the chart is there instead")
        XCTAssertEqual(aside.content(for: "1-1")?.words.chart?.stepLine, "Step 3 of 5")
    }

    // MARK: - The chart's height

    /// An 11-inch on its side, a fretboard's card over the chart. Laid out once at the phone's height, the chart
    /// goes straight to its own and stays there: what it's measured by leaves its bars out.
    func testTheChartInAPaneSettlesAtOnce() throws {
        var measure = RunScreenMeasure()
        XCTAssertNil(measure.panes(in: nil, at: .large, hasShape: true), "nothing measured yet")
        measure.screen = RunScreenSize(size: CGSize(width: 1210, height: 723), bottomInset: 25)
        measure.shown = 635
        measure.above = 321
        let panes = try XCTUnwrap(measure.panes(in: nil, at: .large, hasShape: true))
        XCTAssertEqual(panes.above, 321)
        XCTAssertEqual(measure.bars(in: panes), RunScreenLayout.phoneStairsHeight)
        var heights: [CGFloat] = []
        for _ in 0..<3 {
            measure.laidOut(chart: measure.bars(in: panes) + 72, in: panes)
            heights.append(measure.bars(in: panes))
        }
        XCTAssertEqual(heights, Array(repeating: panes.lowerHeight - 72, count: 3))
        XCTAssertGreaterThan(heights[0], 170)
    }

    /// A drill with no board draws no card, whatever stood there before.
    func testWithNoShapeNothingStandsOverTheTempo() throws {
        var measure = RunScreenMeasure()
        measure.screen = RunScreenSize(size: CGSize(width: 1210, height: 723), bottomInset: 25)
        measure.above = 321
        let bare = try XCTUnwrap(measure.panes(in: nil, at: .large, hasShape: false))
        let withShape = try XCTUnwrap(measure.panes(in: nil, at: .large, hasShape: true))
        XCTAssertEqual(bare.above, 0)
        XCTAssertGreaterThan(bare.lowerHeight, withShape.lowerHeight)
    }

    /// At the accessibility text sizes a pane holds a word or two a line, so a run keeps one column on any iPad.
    func testTheAccessibilityTextSizesKeepOneColumn() {
        for size in [CGSize(width: 1210, height: 723), CGSize(width: 1376, height: 921)] {
            let screen = RunScreenSize(size: size, bottomInset: 25)
            for text in DynamicTypeSize.allCases {
                XCTAssertEqual(screen.panes(at: text) != nil, text <= .xxxLarge, "\(size) at \(text)")
            }
        }
    }

    /// Upright, or on a phone, the whole column is measured, as before the panes.
    func testInOneColumnTheWholeColumnIsMeasured() {
        var measure = RunScreenMeasure()
        measure.screen = RunScreenSize(size: CGSize(width: 834, height: 1100), bottomInset: 25)
        measure.shown = 1000
        XCTAssertNil(measure.panes(in: nil, at: .large, hasShape: true))
        XCTAssertEqual(measure.bars(in: nil), 96)
        measure.laidOut(column: 700)
        XCTAssertEqual(measure.bars(in: nil), 786 / RunScreenLayout.stairsAspect, accuracy: 0.01)
        measure.laidOut(column: 1050)
        XCTAssertLessThan(measure.bars(in: nil), 786 / RunScreenLayout.stairsAspect, "less room, smaller bars")

        var phone = RunScreenMeasure()
        phone.screen = RunScreenSize(size: CGSize(width: 402, height: 764), bottomInset: 34)
        phone.shown = 640
        phone.laidOut(column: 400)
        XCTAssertEqual(phone.bars(in: nil), 96)
    }
}
