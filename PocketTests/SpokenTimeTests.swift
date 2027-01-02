import SwiftUI
import XCTest
@testable import Pocket

/// **A place in a recording, as VoiceOver says it and moves it** (ADR 0440 D8).
@MainActor
final class SpokenTimeTests: XCTestCase {

    /// The words iOS's own formatter has, for every second of an hour and a bit.
    func testItSaysWhatIOSsFormatterSays() {
        for seconds in 0...4_000 {
            let theirs = Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .wide)
                .locale(Locale(identifier: "en_GB")))
            XCTAssertEqual(SpokenTime.said(TimeInterval(seconds)), theirs)
        }
        XCTAssertEqual(SpokenTime.said(59.6), "1 minute", "rounded as the time on screen is")
        XCTAssertEqual(SpokenTime.said(-3), "0 seconds")
    }

    /// VoiceOver names a sign: *80 right arrow 87*, *tilde 6 min*.
    func testASignIsSaidInWords() {
        XCTAssertEqual(SpokenWords.said("Command 80 → 87 BPM · 8ths"), "Command 80 to 87 BPM · 8ths")
        XCTAssertEqual(SpokenWords.said("3 blocks · ~6 min"), "3 blocks · about 6 minutes")
        XCTAssertEqual(SpokenWords.said("~1 min"), "about 1 minute")
        XCTAssertEqual(SpokenWords.said("~11 min"), "about 11 minutes")
        XCTAssertEqual(SpokenWords.said("≈ 1 min 40 s · 32 bars"), "about 1 minute 40 s · 32 bars")
        XCTAssertEqual(SpokenWords.said("Runs ~5 min in this session · your saved setting is ~12 min."),
                       "Runs about 5 minutes in this session · your saved setting is about 12 minutes.")
        for plain in ["A minor", "Exercise 1 mint", "vibrato ~", "12 minor bars"] {
            XCTAssertEqual(SpokenWords.said(plain), plain)
        }
    }

    func testAnEdgeIsSaidToTheHalfSecond() {
        XCTAssertEqual([0, 0.5, 1, 12.5, 12.6, 65.5].map(SpokenTime.saidToTheHalf),
                       ["0 seconds", "0.5 seconds", "1 second", "12.5 seconds", "12.5 seconds",
                        "1 minute, 5.5 seconds"])
    }

    func testASwipeStaysInsideTheRecording() {
        XCTAssertEqual(SpokenTime.stepped(10, .increment, in: 60), 15)
        XCTAssertEqual(SpokenTime.stepped(10, .decrement, in: 60), 5)
        XCTAssertEqual(SpokenTime.stepped(58, .increment, in: 60), 60)
        XCTAssertEqual(SpokenTime.stepped(2, .decrement, in: 60), 0)
        XCTAssertEqual(SpokenTime.stepped(3, .increment, by: SpokenTime.trimStep, in: 60), 3.5)
    }

    /// The edges of a trim, swiped as far as they go, never cross and never leave the take. They're moved as a drag moves them.
    func testATrimsEdgesNeverCross() {
        let length: TimeInterval = 8, floor = WaveformGesture.minWidth(forDuration: length)
        var span = (start: 0.0, end: 1.0)
        func swipe(_ handle: WaveformGesture.Handle, _ direction: AccessibilityAdjustmentDirection) {
            let place = (handle == .start ? span.start : span.end) * length
            let target = SpokenTime.stepped(place, direction, by: SpokenTime.trimStep, in: length) / length
            span = WaveformGesture.movingHandle(handle, toFraction: target, start: span.start, end: span.end,
                                                minWidth: floor)
        }
        for _ in 0..<40 {
            swipe(.start, .increment)
            XCTAssertLessThanOrEqual(span.start + floor, span.end + 0.0001)
        }
        XCTAssertGreaterThan(span.start, 0.9, "the start never moved")
        for _ in 0..<40 { swipe(.start, .decrement) }
        XCTAssertEqual(span.start, 0)
        for _ in 0..<40 {
            swipe(.end, .decrement)
            XCTAssertLessThanOrEqual(span.start + floor, span.end + 0.0001)
        }
        XCTAssertLessThan(span.end, 0.1, "the end never moved")
        for _ in 0..<40 { swipe(.end, .increment) }
        XCTAssertEqual(span.end, 1)
    }

    /// A chip that's a switch has a tick while it's on (ADR 0440 D9), and nothing beside it moves as it's pressed.
    func testAChipThatsOnIsAsWideAsOneThatsOff() {
        for (title, symbol) in [("Follow", "scope"), ("Grid", "grid"), ("Click", "metronome"), ("Bars", "grid")] {
            for size in [DynamicTypeSize.xSmall, .large, .accessibility5] {
                func width(_ isOn: Bool) -> CGFloat {
                    UIHostingController(rootView: ToggleChip(isOn: isOn) {} content: {
                        SwitchChipLabel(title: title, symbol: symbol, isOn: isOn)
                    }.dynamicTypeSize(size)).sizeThatFits(in: CGSize(width: 1_000, height: 200)).width
                }
                XCTAssertEqual(width(true), width(false), "\(title) at \(size)")
                XCTAssertGreaterThan(width(true), 40)
            }
        }
    }
}
