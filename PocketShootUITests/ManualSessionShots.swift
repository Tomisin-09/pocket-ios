import XCTest

/// The manual's **Today's session** figures (ADR 0165, Phase 5) — the goals that steer a session,
/// the editor behind one of them, the question screen, and the session a length builds (ADR 0354).
///
/// Its own pass, on its own erased device, because saving a goal is a one-way door.
///
/// ## Why this is one test and not four
///
/// Every figure here is of a planner in a *later* state than the one before it, and there is no way
/// back short of erasing the device. XCTest orders test methods, not intentions, so split across
/// four tests the earliest state would be shot last: right screen, wrong state, green run. One
/// method that shoots each state as it reaches it is longer than the house style likes and is the
/// only shape that is correct.
///
/// **Two figures were cut in Phase 5** — `reference/planner`, the planner before anything was asked
/// of it, and `sessions/goal-templates`, the ten starting points. The templates are a table in the
/// prose, which is the form that can be checked against the source; a photograph of the same ten
/// rows is a second copy that cannot. Losing the empty-planner figure also cost this class its
/// hardest ordering constraint, since every remaining figure has at least one goal in it.
final class ManualSessionShots: ManualShotCase {

    /// The four figures of Today's session, in the order the states can exist (ADR 0354).
    ///
    /// 1. `sessions/goals` — the Goals sheet, two goals saved on its Today tab
    /// 2. `sessions/goal-editor` — one of them reopened
    /// 3. `sessions/planner` — the question screen, the sentence naming them
    /// 4. `sessions/review` — what a length built
    @MainActor
    func testSessionPlanning() {
        let app = launchForShoot()
        openPlanner(in: app)
        openGoals(in: app)

        // 1. Two goals for today, on the sheet's Today tab.
        //
        // **Every template row is reached by prefix, never by name.** `GoalAuthoringSections` builds
        // each one as a `Button` wrapping a title *and* a blurb, so SwiftUI combines the children and
        // the label is "Build speed, <blurb>" — one element, not two. Exact-match queries find
        // nothing. `element(in:labelStartingWith:)` warns about this in its own doc comment.
        addGoal("Build speed", in: app)
        addGoal("Tighten your timing", in: app)

        scrollIntoFrame(element(in: app, labelStartingWith: "Tighten your timing"),
                        called: "the second goal", in: app)
        // The switch's label is its title and the line under it, combined, so it is taken by prefix.
        capture(app, slug: "sessions/goals",
                assertingOnScreen: "Goals",
                alsoRequiring: ["Add a goal for today"],
                orBeginningWith: ["Use for this session", "Build speed", "Tighten your timing"])

        // 2. One of them **reopened**, which is a different screen from the one a template opens.
        //
        // A goal straight off a template is titled `New goal`. A reopened goal is titled `Edit goal`
        // and carries `Mark as met` and `Delete goal`, which the page beside the figure spends its
        // paragraphs on, so the navigation bar is the assertion that proves which screen is in the
        // picture. The row is taken by its prefix: its *Make long-term* button starts `Make`.
        tap(element(in: app, labelStartingWith: "Tighten your timing"), labelled: "the saved goal",
            revealing: app.buttons["Normal"], called: "the goal editor")

        // **`Delete goal` is not asserted here.** Each skill row carries what it would bring from the
        // library, and on this erased device Tighten your timing's skills each add a fix line, which
        // pushes the last button below the fold (ADR 0216). A figure scrolled to satisfy its caption
        // is of somewhere the reader never is.
        capture(app, slug: "sessions/goal-editor",
                assertingOnScreen: "Edit goal",
                alsoRequiring: ["Priority", "Low", "Normal", "High", "Skills",
                                "Nothing in your library yet", "Add skills", "Mark as met"])

        // Cancel, not Save — the goal is already as this pass wants it.
        tap(app.buttons["Cancel"], labelled: "Cancel",
            revealing: app.buttons["Add a goal for today"], called: "the Goals sheet")

        // 3. The question screen, its sentence now naming the two goals.
        tap(app.navigationBars["Goals"].buttons["Done"], labelled: "Done",
            revealing: app.staticTexts["How long have you got?"], called: "the question screen")
        capture(app, slug: "sessions/planner",
                assertingOnScreen: "Today's session",
                alsoRequiring: ["How long have you got?", "Edit goals"],
                orBeginningWith: ["Quick, 15 minutes", "Full, 60 minutes", "Away from your instrument"])

        // 4. A length builds the session and opens it (ADR 0354 D1). Focused: a warm-up, two blocks
        // and a play-through, which fill the frame. The review screen is a provisional
        // `RoutineDetailView` titled with the **dated draft name** — different every day — so there
        // is no fixed title to gate on and this takes the chromeless path. `Save` in the toolbar is
        // what makes it the review screen rather than a saved routine.
        tap(app.buttons["Focused, 30 minutes"], labelled: "Focused",
            revealing: app.buttons["Save"], called: "the review screen")

        // **`Estimated length` is not asserted.** The review screen is the routine editor, laid out
        // by ADR 0258: Name, About and Practise above the blocks, the Add row after them. The blocks
        // fill the frame from there, and the Progress section the estimate lives in is below the
        // fold — out of the tree, not merely out of sight. **Nor is the Add row**: a Focused session has
        // grown long enough to push that under the fold too (2026-12-31).
        captureChromeless(app, slug: "sessions/review",
                          screen: "the generated session, under review",
                          ownedBy: ["Save"],
                          alsoRequiring: ["Practise"])
    }

    // MARK: - Steps

    /// Save whatever is open in the goal editor and wait for the Goals sheet to come back.
    @MainActor
    private func saveGoal(in app: XCUIApplication) {
        tap(app.buttons["Save"], labelled: "Save",
            revealing: app.buttons["Add a goal for today"], called: "the Goals sheet")
    }

    /// Add a goal for today from a named template, start to finish.
    @MainActor
    private func addGoal(_ template: String, in app: XCUIApplication) {
        // **The gate is the navigation bar, not a row.** `Something else` is the last thing on the
        // picker, under ten title-and-blurb rows, so it begins below the fold and outside the tree —
        // a gate on it reports an opened sheet as one that never opened. The bar is sound because the
        // sheet being left is titled `Goals`. The row itself is taken by prefix.
        tap(app.buttons["Add a goal for today"], labelled: "Add a goal for today",
            revealing: app.navigationBars["New goal"], called: "the goal template picker")
        // Scrolled to before it is tapped: which templates start on screen depends on the name.
        let row = element(in: app, labelStartingWith: template)
        scrollIntoFrame(row, called: "the '\(template)' template", in: app)
        tap(row, labelled: template,
            revealing: app.buttons["Normal"], called: "the goal editor")
        saveGoal(in: app)
        note("added the '\(template)' goal")
    }

    // MARK: - Navigation

    /// Home ▸ `Start today's session`. From Home rather than Practice: Practice draws the same
    /// button (ADR 0354 D7), and with Practice pushed, Home's can still be in the tree.
    @MainActor
    private func openPlanner(in app: XCUIApplication) {
        tapHomeCard("Start today's session", in: app,
                    arrivingAt: app.staticTexts["How long have you got?"])
    }

    /// The question screen's `Edit goals` ▸ the Goals sheet, on its Today tab.
    @MainActor
    private func openGoals(in app: XCUIApplication) {
        tap(app.buttons["Edit goals"], labelled: "Edit goals",
            revealing: app.navigationBars["Goals"], called: "the Goals sheet")
    }
}
