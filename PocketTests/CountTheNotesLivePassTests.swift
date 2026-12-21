import XCTest
@testable import Pocket

/// Playing the loop again once a pass is counted, which Save works through (ADR 0374 D5). Two views tell the
/// model that a run has started: the live row, as it appears on the sheet, and the screen behind the sheet.
/// SwiftUI doesn't say which goes first, so neither order may take the counted pass.
@MainActor
final class CountTheNotesLivePassTests: XCTestCase {

    private func modelWithACountedPass() -> CountTheNotesModel {
        let model = CountTheNotesModel(loop: Loop(name: "Lick", start: 0.1, end: 0.2, speed: 1, repeats: 1))
        model.loopStarted()
        model.noteLive(runPass: 0)
        for elapsed in [1.0, 2, 3] {
            model.tap(clock: LoopClockReading(elapsed: elapsed, regionStart: 10, passLength: 10, rate: 1,
                                              outputLatency: 0))
        }
        model.loopStopped()
        return model
    }

    private func assertTheCountedPassIsStillThere(in model: CountTheNotesModel, line: UInt = #line) {
        XCTAssertEqual(model.targetPass?.count, 3, "Save has nothing to save", line: line)
        XCTAssertEqual(model.finishedRows.map(\.id), [1], "the counted pass left the list", line: line)
        XCTAssertEqual(model.liveCount, 0, "the pass playing now shows the last run's count", line: line)
    }

    func testTheScreenBehindSaysSoFirst() {
        let model = modelWithACountedPass()
        model.loopStarted()
        model.noteLive(runPass: 0)
        assertTheCountedPassIsStillThere(in: model)
    }

    func testTheLiveRowSaysSoFirst() {
        let model = modelWithACountedPass()
        model.noteLive(runPass: 0)
        model.loopStarted()
        assertTheCountedPassIsStillThere(in: model)
    }

    /// The new run's own taps go to a pass of their own, whichever said so first.
    func testTheNewRunsTapsAreTheirOwnPass() {
        let model = modelWithACountedPass()
        model.noteLive(runPass: 0)
        model.loopStarted()
        model.tap(clock: LoopClockReading(elapsed: 1, regionStart: 10, passLength: 10, rate: 1, outputLatency: 0))
        XCTAssertEqual(model.liveCount, 1)
        XCTAssertEqual(model.targetPass?.count, 3, "Save still means the pass that's finished")
    }
}
