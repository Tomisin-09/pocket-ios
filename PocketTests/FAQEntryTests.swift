import XCTest
@testable import Pocket

/// The Toolkit **Help & FAQs** catalog + search (ADR 0145). Mirrors `GlossaryTermTests` — static
/// content, so the tests guard its integrity and the pure search filter `FAQView` drives.
///
/// Two of these are policy guards rather than integrity checks, and they are the reason this file
/// matters more than its glossary twin: **D6** (no price or trial length may be hardcoded in help copy)
/// and **D5** (the mastery/command-tempo answer quotes `PracticeFieldInfo` rather than restating it).
/// Both are the kind of thing that stays correct until someone edits copy in a hurry.
///
/// What no test can check is whether an answer is *true*. Read them against the shipped app.
final class FAQEntryTests: XCTestCase {

    // MARK: - Catalog integrity

    func testCatalogIsNonEmpty() {
        XCTAssertFalse(FAQEntry.all.isEmpty)
    }

    func testQuestionsAreUnique() {
        // `id` is the question, and `FAQView` keys its expansion set on it — a duplicate would open
        // two rows at once.
        let questions = FAQEntry.all.map(\.question)
        XCTAssertEqual(questions.count, Set(questions).count, "Duplicate FAQ questions")
    }

    func testEveryEntryHasAQuestionAndAnswer() {
        for entry in FAQEntry.all {
            XCTAssertFalse(entry.question.trimmingCharacters(in: .whitespaces).isEmpty)
            XCTAssertFalse(entry.answer.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    func testEveryAreaHasAtLeastOneEntry() {
        // The grouped list drops empty areas; an area declared but never used would just be dead code.
        for area in FAQEntry.Area.allCases {
            XCTAssertTrue(FAQEntry.all.contains { $0.area == area }, "No entries in \(area.rawValue)")
        }
    }

    // MARK: - Search filter (pure — drives FAQView)

    func testEmptyQueryReturnsEverything() {
        XCTAssertEqual(FAQEntry.matching("").count, FAQEntry.all.count)
        XCTAssertEqual(FAQEntry.matching("   ").count, FAQEntry.all.count)
    }

    func testSearchMatchesQuestionCaseInsensitively() {
        XCTAssertFalse(FAQEntry.matching("ramp").isEmpty)
        XCTAssertFalse(FAQEntry.matching("RAMP").isEmpty)
    }

    func testSearchMatchesInsideAnswers() {
        // "Spotify" is named in an answer's body as well as its question; "iCloud Drive" is only ever
        // in bodies. Searching the second must still hit — which is what force-expanding matches in
        // `FAQView` is for.
        let hits = FAQEntry.matching("iCloud Drive")
        XCTAssertFalse(hits.isEmpty, "Expected an answer mentioning iCloud Drive")
        XCTAssertTrue(hits.allSatisfy { $0.answer.localizedCaseInsensitiveContains("iCloud Drive") },
                      "Every hit should have matched in its answer, not its question")
    }

    func testSearchReturnsEmptyForNonsense() {
        XCTAssertTrue(FAQEntry.matching("zzzznotathing").isEmpty)
    }

    // MARK: - D6: no price, no trial length (ADR 0145 D6)

    func testNoAnswerHardcodesAPriceOrTrialLength() {
        // The plan's prices and the monthly's free week are App Store Connect's (ADR 0256 D1): the
        // wall and Settings ▸ Your plan write them as the storefront has them. So help copy that names
        // either goes wrong when they change. Kept as a check because a price is the kind of sentence
        // that creeps back in.
        let forbidden = try? NSRegularExpression(
            pattern: "\\d+[- ](day|week|month)|free (day|week|month)|(a|one) (week|month) free|£|\\$|€")
        XCTAssertNotNil(forbidden)
        for entry in FAQEntry.all {
            let range = NSRange(entry.answer.startIndex..., in: entry.answer)
            let hit = forbidden?.firstMatch(in: entry.answer, range: range)
            XCTAssertNil(hit, "“\(entry.question)” names a price or trial length — ADR 0145 D6 "
                         + "forbids it, and the plan's prices are the storefront's (ADR 0256).")
        }
    }

    func testNoAnswerCallsTheirPriceTheFoundingPrice() {
        // ADR 0320: the founding price lasts the first days on sale (ADR 0319), and the build that
        // carries this help is still on phones after it ends. The listing and the site say the
        // schedule; the app says only that the price you join at is yours.
        XCTAssertFalse(FAQEntry.all.isEmpty)
        for entry in FAQEntry.all {
            XCTAssertFalse(entry.answer.localizedCaseInsensitiveContains("founding"),
                           "“\(entry.question)” says founding, which is false after the window (ADR 0320).")
        }
    }

    // MARK: - D5: quoted copy, so the surfaces can't drift

    func testMasteryAnswerQuotesTheInAppExplanations() {
        let answer = FAQEntry.all.first { $0.question.localizedCaseInsensitiveContains("mastery") }
        XCTAssertNotNil(answer, "The mastery vs command tempo entry is mandated (docs/backlog.md)")
        XCTAssertTrue(answer?.answer.contains(PracticeFieldInfo.commandTempo) == true,
                      "Must quote PracticeFieldInfo.commandTempo verbatim, not paraphrase it (D5)")
        // Since ADR 0359 the loop's mastery text is gone; the exercise's command text says the two axes.
        XCTAssertTrue(answer?.answer.contains(PracticeFieldInfo.exerciseCommandTempo) == true,
                      "Must quote PracticeFieldInfo.exerciseCommandTempo verbatim, not paraphrase it (D5)")
    }

    // MARK: - The tab letters answer quotes the tab

    func testTabLettersAnswerWritesWhatTheTabWrites() {
        // Each example in the answer is checked twice: the tab really writes it for that note, and the
        // answer really shows it as a token of its own. So a change to how `TabLine` writes a mark fails
        // here instead of leaving the help explaining a tab nobody sees.
        let answer = FAQEntry.all.first { $0.question == "What do the letters in the tab mean?" }?.answer
        XCTAssertNotNil(answer, "The tab letters entry is gone")
        let examples: [(note: FrettedNote, written: String)] = [
            (FrettedNote(string: 2, fret: 7, leadIn: LeadIn(from: .fret(5), join: .legato)), "5h7"),
            (FrettedNote(string: 2, fret: 5, leadIn: LeadIn(from: .fret(7), join: .legato)), "7p5"),
            (FrettedNote(string: 2, fret: 7, leadIn: LeadIn(from: .fret(5), join: .slide)), "5/7"),
            (FrettedNote(string: 2, fret: 5, leadIn: LeadIn(from: .fret(7), join: .slide)), "7\\5"),
            (FrettedNote(string: 2, fret: 7, leadIn: LeadIn(from: .below, join: .slide)), "/7"),
            (FrettedNote(string: 2, fret: 5, leadIn: LeadIn(from: .above, join: .slide)), "\\5"),
            (FrettedNote(string: 2, fret: 5, bend: 2), "5b7"),
            (FrettedNote(string: 2, fret: 5, bend: 2, releases: true), "5b7r5"),
            (FrettedNote(string: 2, fret: 5, bend: 2, preBent: true), "5pb7"),
            (FrettedNote(string: 2, fret: 5, bend: 2, releases: true, preBent: true), "5pb7r5"),
            (FrettedNote(string: 2, fret: 5, quarterBend: true), "5b¼"),
            (FrettedNote(string: 2, fret: 7, vibrato: true), "7~"),
            (FrettedNote(string: 2, fret: 7, slideOff: .upward), "7/"),
            (FrettedNote(string: 2, fret: 7, slideOff: .downward), "7\\")
        ]
        for example in examples {
            XCTAssertEqual(TabLine.cell(example.note), example.written)
            XCTAssertTrue(shows(answer ?? "", example.written), "The answer doesn't show \(example.written)")
        }
        XCTAssertTrue(shows(answer ?? "", PieceLabel.mutedTab), "The answer doesn't show the muted mark")
    }

    /// `tab` stands alone in `text`: not just inside a longer example, so `5b7` isn't found in `5b7r5`.
    private func shows(_ text: String, _ tab: String) -> Bool {
        let pattern = "(^|\\s)" + NSRegularExpression.escapedPattern(for: tab) + "($|[\\s,.;:])"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    // MARK: - The support address (the fallback behind the contact form)

    func testSupportAddressAppearsInAnAnswerAsPlainText() {
        // The Contact Support row is now an in-app form (ADR 0161), not a `mailto:` — but the address
        // still has to be readable and copyable inside the catalog itself, because the form can fail
        // and `SupportSendError.rejected` sends the player here. Deleting it from the answer would
        // remove the only remaining way to reach us.
        XCTAssertTrue(FAQEntry.all.contains { $0.answer.contains(FAQEntry.supportAddress) },
                      "No answer carries \(FAQEntry.supportAddress) as plain text")
    }

    func testHelpAnswerDoesNotPromiseMail() {
        // The old answer said the row "opens it in Mail". It doesn't any more, and a help answer that
        // describes a door that isn't there is worse than one that says nothing (the beta guide
        // already taught us this one).
        let answer = FAQEntry.all.first { $0.question.contains("get help") }
        XCTAssertNotNil(answer)
        XCTAssertFalse(answer?.answer.contains("in Mail") == true,
                       "The Contact Support row no longer opens Mail (ADR 0161)")
    }
}
