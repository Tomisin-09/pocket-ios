import SwiftUI
import XCTest
@testable import Pocket

/// **The shape's card in two panes** (ADR 0382 D4), measured from the views themselves: it is the same height before
/// Start and after, so nothing under it moves, and the heights `RunPanes` counts on are the views'. If one of them
/// grew, the drill would no longer come to the height its pane shows, and the screen would scroll.
@MainActor
final class RunShapeCardTests: XCTestCase {

    private let width: CGFloat = 716
    private let scale: CGFloat = 1.371
    private var shape: RunShapeSize {
        RunShapeSize(scale: scale, width: width - 2 * RunPanes.cardPadding, height: 330)
    }

    private func height(_ view: some View) -> CGFloat {
        let sized = view.environment(\.runShapeSize, shape).environment(\.dynamicTypeSize, .large)
        return UIHostingController(rootView: sized).sizeThatFits(in: CGSize(width: width, height: 2000)).height
    }

    private func playing(_ exercise: Exercise, engine: StandaloneMetronomeEngine,
                         underChords: Bool = false) -> CGFloat {
        height(ExerciseTemplateSurface(engine: engine, exercise: exercise)
            .modifier(RunShapeCardFrame(engine: engine, title: exercise.shapeTitle,
                                        keepsNote: exercise.kind == .fretboard, isUnderChordCard: underChords)))
    }

    private func exercise(_ template: ExerciseTemplate = .basic, _ setUp: (Exercise) -> Void = { _ in }) -> Exercise {
        let exercise = Exercise(name: "Drill", currentTempo: 70, commandTempo: 96, template: template)
        setUp(exercise)
        return exercise
    }

    func testAFretboardsCardIsAsTallAsCounted() {
        let card = height(FretboardExercisePreview(drill: .spiderWalk, editShape: {}))
        let counted = 2 * RunPanes.cardPadding + RunPanes.cardTitle + RunPanes.cardNote + scale * RunPanes.boardHeight
        XCTAssertEqual(card, counted, accuracy: 1.5)
    }

    func testStartKeepsEachCardsHeight() {
        let engine = StandaloneMetronomeEngine()
        let sheet = StrumChordSheet.popGroove
        func check(_ exercise: Exercise, before: some View, _ title: String, line: UInt = #line) {
            let before = height(before)
            XCTAssertEqual(exercise.shapeTitle, title, line: line)
            XCTAssertEqual(playing(exercise, engine: engine), before, accuracy: 1, title, line: line)
            XCTAssertGreaterThan(before, 100, "\(title): nothing was drawn", line: line)
        }
        check(exercise(.warmup) { $0.setFretboardContent(.custom(.spiderWalk)) },
              before: FretboardExercisePreview(drill: .spiderWalk, editShape: {}), "Fretboard")
        check(exercise(.strumming) { $0.setStrumPattern(.folk) },
              before: StrumPatternPreview(pattern: .folk, editShape: {}), "Strum pattern")
        check(exercise(.chords) { $0.setChordProgression(sheet.chordProgression) },
              before: ChordProgressionPreview(progression: sheet.chordProgression, editShape: {}), "Chord progression")
        check(exercise(.strumChords) { $0.setStrumChordSheet(sheet) },
              before: StrumChordsPreview(sheet: sheet, editShape: {}), "Strum & chords")
    }

    /// **Hear** beside Edit shape (ADR 0414 D3) takes no height of its own, in two panes or on a phone.
    func testHearLeavesTheCardAsTallAsItWas() {
        let player = HearPlayer()
        let progression = StrumChordSheet.popGroove.chordProgression
        XCTAssertEqual(height(FretboardExercisePreview(drill: .spiderWalk, editShape: {}, player: player)),
                       height(FretboardExercisePreview(drill: .spiderWalk, editShape: {})), accuracy: 0.5)
        XCTAssertEqual(height(ChordProgressionPreview(progression: progression, editShape: {}, player: player)),
                       height(ChordProgressionPreview(progression: progression, editShape: {})), accuracy: 0.5)
        let phone = CGSize(width: 354, height: 2000)
        XCTAssertEqual(
            UIHostingController(rootView: FretboardExercisePreview(drill: .spiderWalk, editShape: {}, player: player))
                .sizeThatFits(in: phone).height,
            UIHostingController(rootView: FretboardExercisePreview(drill: .spiderWalk, editShape: {}))
                .sizeThatFits(in: phone).height, accuracy: 0.5)
    }

    /// At every text size each card keeps to the width it's given, down to the smallest phone's, and so does a strumming
    /// pattern of any length: a card wider than the phone pushed the whole run off both its sides (ADR 0414 D5).
    func testNoCardIsWiderThanTheScreenAtAnyTextSize() {
        let sheet = StrumChordSheet.popGroove
        let player = HearPlayer()
        // The finest resolution in 4/4, 6/8 and 12/8.
        let dense = [4, 6, 12].map { StrumPattern.folk.resized(slotsPerBeat: 4, beatsPerBar: $0) }
        for screen in [320, 375, 402] as [CGFloat] {
            let width = screen - 2 * RunPanes.margin
            for typeSize in DynamicTypeSize.allCases {
                func check(_ card: some View, _ what: String, line: UInt = #line) {
                    let host = UIHostingController(rootView: card.environment(\.dynamicTypeSize, typeSize))
                    let size = host.sizeThatFits(in: CGSize(width: width, height: 4000))
                    // Within a point: a row of cells is rounded up to whole pixels one by one.
                    XCTAssertLessThanOrEqual(size.width, width + 1, "\(what), \(typeSize), \(screen)", line: line)
                }
                check(FretboardExercisePreview(drill: .spiderWalk, editShape: {}, player: player), "Fretboard")
                check(StrumPatternPreview(pattern: .folk, editShape: {}), "Strum pattern")
                for pattern in dense {
                    check(StrumPatternPreview(pattern: pattern, editShape: {}), "\(pattern.slotCount) strokes")
                }
                check(ChordProgressionPreview(progression: sheet.chordProgression, editShape: {}, player: player),
                      "Chord progression")
                check(StrumChordsPreview(sheet: sheet, editShape: {}), "Strum & chords")
            }
        }
    }

    /// Under the band's chord card the shape's card has no title and no line, and the two together are what
    /// `RunPanes` leaves room for.
    func testTheChordCardIsAsTallAsCounted() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        let chords = try XCTUnwrap(engine.chords)
        let card = height(RunChordCardView(engine: engine, chords: chords)) + 18
        XCTAssertLessThanOrEqual(card, RunPanes.chordCard + 1)
        XCTAssertGreaterThan(card, RunPanes.chordCard - 6)
        let drill = exercise(.warmup) { $0.setFretboardContent(.custom(.spiderWalk)) }
        XCTAssertEqual(playing(drill, engine: engine, underChords: true),
                       2 * RunPanes.cardPadding + scale * RunPanes.boardHeight, accuracy: 1)
    }

    /// On a phone the card draws nothing round the shape while it plays.
    func testOnAPhoneTheShapeStandsByItself() {
        let engine = StandaloneMetronomeEngine()
        let drill = exercise(.warmup) { $0.setFretboardContent(.custom(.spiderWalk)) }
        let surface = ExerciseTemplateSurface(engine: engine, exercise: drill)
        let framed = surface.modifier(RunShapeCardFrame(engine: engine, title: "Fretboard", keepsNote: true))
        let size = CGSize(width: 354, height: 2000)
        XCTAssertEqual(UIHostingController(rootView: framed).sizeThatFits(in: size).height,
                       UIHostingController(rootView: surface).sizeThatFits(in: size).height)
    }

    func testABeatDotsDrillHasNoCard() {
        XCTAssertNil(exercise().shapeTitle)
    }
}
