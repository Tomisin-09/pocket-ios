import SwiftUI
import XCTest
@testable import Pocket

/// **A round of puzzles stands in the column** (ADR 0413 D9): the question and its answer, the bar over them, and the end.
/// Every puzzle's page is a `QuizPage`, so the one with the fewest frets stands for them all.
extension ReadablePageTests {

    func testARoundOfPuzzles() async throws {
        let question = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: 3), options: .openPosition)
        let model = QuizRoundModel(items: [QuizRound.Item(question: .nameTheNote(question), isBack: false)],
                                   quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, tapPause: .none)
        let page = NameTheNotePage(model: model, question: question, isBack: false)
        let bar = QuizRoundBar(progress: model.progress, isAnswered: false, isFullScreen: nil, turn: {}, close: {})
        try await fillsTheColumn(page, "A puzzle", rows: 100..<780, scrolls: false)
        try await fillsTheColumn(atTheTop(bar), "The bar over it", rows: 4..<300, scrolls: false)
        model.settle(false, plays: false)
        try await fillsTheColumn(page, "Its answer", rows: 500..<780, scrolls: false)

        model.next(in: context)
        XCTAssertTrue(model.progress.isOver)
        let end = QuizEndView(model: model, anotherRound: {}, done: {})
        try await fillsTheColumn(end, "A round's end", rows: 100..<600)
        try await fillsTheColumn(end, "Another round, under it", rows: 660..<780)
    }

    /// Every answer right puts the big green tick on the end, and one missed leaves it off (ADR 0419).
    func testTheEndHasItsTickOnlyWithEveryAnswerRight() async throws {
        let allRight = try await greenOnTheEnd(of: [true, true])
        XCTAssertGreaterThan(allRight, 2_000, "every answer right and no tick")
        let oneMissed = try await greenOnTheEnd(of: [true, false])
        XCTAssertEqual(oneMissed, 0, "a tick with one missed")
    }

    /// How many points of a round's end are the tick's green, once two looks agree.
    private func greenOnTheEnd(of answers: [Bool]) async throws -> Int {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = .dark
        window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        window.rootViewController = UIHostingController(rootView: handed(
            QuizEndView(model: roundOver(answers), anotherRound: {}, done: {}).background(PocketColor.background)))
        window.isHidden = false
        defer { window.isHidden = true }
        var last = -1
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(200))
            let next = try green(in: window)
            if next == last { break }
            last = next
        }
        return last
    }

    /// A Name the note round played to its end.
    func roundOver(_ answers: [Bool]) -> QuizRoundModel {
        let items = answers.indices.map { index in
            let spot = NeckSpot(string: 5, fret: index % 12)
            return QuizRound.Item(question: .nameTheNote(NameTheNoteQuestion(spot: spot, options: .everything)),
                                  isBack: false)
        }
        let model = QuizRoundModel(items: items, quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, tapPause: .none)
        for right in answers {
            model.settle(right, plays: false)
            model.next(in: context)
        }
        XCTAssertTrue(model.progress.isOver)
        return model
    }

    private func green(in window: UIWindow) throws -> Int {
        let width = Int(window.bounds.width), height = Int(window.bounds.height)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let picture = UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let sheet = try XCTUnwrap(CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8,
                                            bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        sheet.draw(try XCTUnwrap(picture.cgImage), in: CGRect(x: 0, y: 0, width: width, height: height))
        return stride(from: 0, to: pixels.count, by: 4).filter { pixel in
            pixels[pixel + 1] > 160 && pixels[pixel] < 110 && pixels[pixel + 2] < 130
        }.count
    }

    /// A guide is one page whichever puzzle it's for (ADR 0418). Over a round that's been turned on its side, it's as wide
    /// as the round.
    func testAPuzzlesGuide() async throws {
        let guide = QuizGuideView(quiz: .twoNotes, instrument: .guitar, spelling: .sharps)
        try await fillsTheColumn(guide, "A guide")
        try await fillsATurnedPhone(guide, "A guide over a turned round")
    }
}
