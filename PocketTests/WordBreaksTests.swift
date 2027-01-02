import XCTest
@testable import Pocket

/// **Where a long word may be broken** (ADR 0440 D7): at iOS's own places, and never in a word that always fits.
final class WordBreaksTests: XCTestCase {
    private func places(in text: String) -> String {
        WordBreaks.written(into: text).replacingOccurrences(of: WordBreaks.softHyphen, with: "-")
    }

    func testALongWordIsGivenIOSsOwnPlaces() {
        XCTAssertEqual(places(in: "My progressions"), "My pro-gres-sions")
        XCTAssertEqual(places(in: "Strumming lesson"), "Strum-ming lesson")
        XCTAssertEqual(places(in: "Outro turnaround (live)"), "Outro turn-around (live)")
        XCTAssertEqual(places(in: "🎸 Syncopation\nBreakthrough"), "🎸 Syn-co-pa-tion\nBreak-through")
    }

    func testWhatHasNoLongWordIsLeftAsItWas() {
        for text in ["", " ", "Passages and chords", "A♯maj7", "12:10", "Up-to-the-beat", "🎉 Idea", "two  spaces\n"] {
            XCTAssertEqual(WordBreaks.written(into: text), text)
        }
    }
}
