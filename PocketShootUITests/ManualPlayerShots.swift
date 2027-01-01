import XCTest

/// The manual's **song player** figures (ADR 0165, Phase 5) — the screen itself, its speed bar, the
/// loop controls popover, and the states the transport takes.
///
/// The sheets that open *from* here — Edit loop, Automator, Set tempo — are `ManualLoopSheetShots`.
/// Both ride in the `player` pass, on Binta, which is the song every player figure in the manual is
/// shot on (`ScreenshotSeed+Binta`: its real waveform, its two markers, two loops and three snags).
///
/// ## Two things about this screen shape every test below
///
/// **It has no navigation bar.** There is a `Back to library` chevron and a title strip, and no
/// `navigationTitle` anywhere — so `capture`'s usual gate has nothing to resolve a title inside, and
/// every figure of the player itself goes through `captureChromeless`. The sheets over it do have
/// bars, and use the ordinary path.
///
/// **The Loops panel is expanded on arrival.** That is not something these tests do; it is the
/// screen's default, which is why `song-player/portrait-idle`, `reference/player` and
/// `reference/loops-panel` are one frame rather than three. The first two describe the same picture
/// at different lengths and the third is a crop of it.
final class ManualPlayerShots: ManualShotCase {

    /// `song-player/portrait-idle` · `reference/player` · `reference/loops-panel` ·
    /// `gestures/speed-bar` — the player as it opens, idle, nothing looping.
    ///
    /// Four markers, one frame, and every one of their subjects is asserted in it rather than assumed
    /// — which is the condition for sharing a frame at all. The speed bar band, the waveform and its
    /// ruler, the transport, and both loop rows: if the screen ever grows enough that the panel falls
    /// off the bottom, this fails instead of filing a `role: panel` crop that lies outside its master.
    ///
    /// `Playback speed 1.00 times` is the state, not decoration. `gestures/speed-bar` asks for the
    /// bar at 100%, and the same bar at any other speed photographs identically apart from two
    /// numbers.
    ///
    /// **Which is why the speed is set here rather than assumed** — see `resetSpeed`. This figure
    /// failed on a driven run wanting `Playback speed 1.00 times`, on a player that had opened at
    /// 0.75× because an earlier test in the same pass had practised the song.
    @MainActor
    func testPlayerIdle() {
        let app = launchForShoot()
        openHeroSong(in: app)
        resetSpeed(in: app)

        captureChromeless(app, slug: "song-player/portrait-idle",
                          screen: "the song player",
                          ownedBy: ["Back to library"],
                          alsoRequiring: ["Playback speed 1.00 times", "83 beats per minute",
                                          "Metronome click", "Loop controls", "Waveform", "Song position",
                                          "Loops, expanded", "Play Chords", "Play Solo opener"],
                          orBeginningWith: ["Binta, Jack Trader"],
                          alsoServing: ["reference/player", "reference/loops-panel",
                                        "gestures/speed-bar"])
    }

    /// `looping/speed-bar` — the same bar with the speed pulled below 100%.
    ///
    /// `0.75×` is a preset rather than a drag of the slider: a slider drag lands where the gesture
    /// happens to end, so the readout it produces is not reproducible and the figure would show a
    /// different number every shoot.
    ///
    /// The effective BPM is asserted as `62`, which is 83 × 0.75 rounded — the whole point of the figure is
    /// that the readout follows the speed, so a bar that showed the original tempo at three-quarter
    /// speed would be exactly the wrong picture and would still be a picture of the speed bar.
    @MainActor
    func testSpeedReduced() {
        let app = launchForShoot()
        openHeroSong(in: app)

        let threeQuarters = app.buttons["0.75×"]
        tap(threeQuarters, labelled: "the 0.75× preset",
            revealing: app.buttons["Playback speed 0.75 times"], called: "the reduced speed readout")

        captureChromeless(app, slug: "looping/speed-bar",
                          screen: "the song player, slowed",
                          ownedBy: ["Back to library"],
                          alsoRequiring: ["Playback speed 0.75 times", "62 beats per minute"])
    }

    /// `gestures/loop-controls-popover` — the nine-row popover.
    ///
    /// All nine rows are required in frame. The manual carries a count tripwire for this popover
    /// (`loop-controls-rows = 9` in `gestures.md`, checked by C8 against the source), so the figure
    /// and the prose are already pinned to each other; asserting every row here means the *image*
    /// cannot drift from the count either.
    @MainActor
    func testLoopControlsPopover() {
        let app = launchForShoot()
        openHeroSong(in: app)

        let controls = app.buttons["Loop controls"]
        tap(controls, labelled: "Loop controls",
            revealing: app.staticTexts["Make a loop"], called: "the loop controls popover")

        captureChromeless(app, slug: "gestures/loop-controls-popover",
                          screen: "the loop controls popover",
                          ownedBy: ["Make a loop"],
                          alsoRequiring: ["…or draw it", "Fine-tune", "Re-edit later", "Move around",
                                          "Change the skip", "Set the tempo", "Carry the tempo",
                                          "Follow"])
    }

    /// `gestures/carry-tempo` — the sheet a held BPM readout opens (ADR 0170).
    ///
    /// **The readout is not a button.** It is an `Other` labelled `83 beats per minute`, so
    /// `app.buttons[…]` finds nothing — which is exactly how the first walk of this screen reported
    /// the readout missing from a player it was standing on. Resolved through `descendants` instead.
    ///
    /// The sheet has a navigation bar of its own, so this one takes the ordinary capture path even
    /// though the screen underneath it does not have one.
    @MainActor
    func testCarryTempo() {
        let app = launchForShoot()
        openHeroSong(in: app)
        // 83 below is the song's tempo at **full speed**, and the readout carries the number as
        // shown — so the speed has to be known before the number can be asserted. See `resetSpeed`.
        resetSpeed(in: app)

        let readout = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ENDSWITH %@", "beats per minute")).firstMatch
        hold(readout, labelled: "the BPM readout",
             revealing: app.navigationBars["Carry this tempo"], called: "the carry-tempo sheet")

        // Both destinations, by the labels the buttons actually carry — they name the tempo being
        // carried, which is the sheet's whole claim, so a prefix would let a sheet that had lost the
        // number pass.
        capture(app, slug: "gestures/carry-tempo",
                assertingOnScreen: "Carry this tempo",
                alsoRequiring: ["Take 83 beats per minute to the metronome",
                                "Start a new exercise at 83 beats per minute"])
    }

    /// `looping/loop-active` · `getting-started/loop-active` — the transport in its looping form.
    ///
    /// Gated on `Looping Chords`, which is the transport's own label once a loop is active and
    /// does not exist before. `Deactivate loop` is the control the active form adds, and requiring it
    /// is what separates this from a player that is merely playing. `Back 10 seconds` is required
    /// alongside it because ADR 0192 is exactly the claim that the skip pair survives into this
    /// state — the figure would be wrong, not merely different, if it were the old rewind glyph.
    ///
    /// `getting-started/loop-active` additionally asks for the loop's span drawn across the waveform.
    /// That is drawn, not labelled — there is no accessibility element for it — so it is the one part
    /// of this figure that can only be checked by opening the image.
    @MainActor
    func testLoopActive() {
        let app = launchForShoot()
        openHeroSong(in: app)

        let play = app.buttons["Play Chords"]
        tap(play, labelled: "Play Chords",
            revealing: app.buttons["Deactivate loop"], called: "the active loop transport")

        captureChromeless(app, slug: "looping/loop-active",
                          screen: "the song player, looping",
                          ownedBy: ["Looping Chords"],
                          alsoRequiring: ["Deactivate loop", "Back 10 seconds", "Waveform"],
                          alsoServing: ["getting-started/loop-active"])
    }

    /// `looping/multi-select` — the Loops panel in selection mode with two loops selected.
    ///
    /// Selection begins on a **long press of the panel header**, not on a row and not from a menu
    /// (`CollapsiblePanelHeader.onBeginSelection`, a 0.4s press). Once it is on, a tap on a row
    /// toggles rather than activates — which is why both loops are selected by tapping them here and
    /// the play controls are not touched.
    @MainActor
    func testMultiSelect() {
        let app = launchForShoot()
        openHeroSong(in: app)

        let header = app.buttons["Loops, expanded"]
        hold(header, labelled: "the Loops panel header",
             revealing: app.buttons["Done selecting"], called: "selection mode")

        // Exact, not a prefix: Binta's *Chords start* marker begins with the first loop's name.
        for loop in ["Chords", "Solo opener"] {
            let row = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == %@", loop)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: Self.shootTimeout),
                          "no '\(loop)' row to select.\n\(stepLog)")
            row.tap()
            note("selected '\(loop)'")
        }

        captureChromeless(app, slug: "looping/multi-select",
                          screen: "the Loops panel selecting",
                          ownedBy: ["Done selecting"],
                          alsoRequiring: ["Chords, selected", "Solo opener, selected"])
    }

    /// `looping/ab-forming` — the A/B strip with A dropped and B not yet set.
    ///
    /// One tap of `Loop` drops A at the playhead and plays on (`tapAB` → `.armed`), so the forming
    /// state is a single gesture away: no waiting, no second tap, nothing to race.
    ///
    /// Gated on the strip's own caption, `Tap Loop again to set the end` — the `.armed` case of
    /// `abSpanLabel`, a string that exists in no other state and on no other screen. The Loop
    /// control's `isSelected` trait would not do as a gate: it lights for a **closed** span too, so
    /// it cannot tell "A dropped" from "A↔B set", which is the entire subject of this figure.
    ///
    /// `ABSpanBar` hides ▶ and `Save as loop` until the span closes (`isSet`), so while forming the
    /// strip is a prompt and an ✕ — which is why `Clear loop` is the control required in the frame
    /// and `Save loop` is deliberately not.
    ///
    /// The A itself is **drawn** on the waveform (`formingMarker`) with no accessibility element of
    /// its own, so that half of the figure can only be confirmed by opening the image.
    ///
    /// A span is ephemeral until `Save as loop` — nothing is written — so this belongs in the
    /// read-only player pass and leaves Binta with the loops the seed gave it.
    @MainActor
    func testABForming() {
        let app = launchForShoot()
        openHeroSong(in: app)

        // The caption is reached by prefix rather than as `app.staticTexts[…]`: whether a `Text`
        // inside a strip that also holds buttons surfaces as its own static text is SwiftUI's call,
        // not ours, and a gate that might not resolve when the thing *did* happen is worthless.
        tap(app.buttons["Loop"], labelled: "the Loop control",
            revealing: element(in: app, labelStartingWith: "Tap Loop again to set the end"),
            called: "the A/B strip, forming")

        captureChromeless(app, slug: "looping/ab-forming",
                          screen: "the song player with a forming A/B span",
                          ownedBy: ["Tap Loop again to set the end"],
                          alsoRequiring: ["Clear loop"])
    }

    /// `reference/snags-panel` — the song player's Snags panel open, three rows, one with its line.
    ///
    /// On Binta since 2026-10-03, with the rest of the player's figures: it was the map pass's Slow Bend,
    /// whose waveform is drawn in code. Loops folded first, so the panel comes up under the waveform
    /// with less dragging; a swipe on the player lands on the waveform and scrubs, so the panels are
    /// raised from below it (`raisePanels`).
    @MainActor
    func testSnagsPanel() {
        let app = launchForShoot()
        openHeroSong(in: app)

        let loops = app.buttons["Loops, expanded"]
        XCTAssertTrue(loops.waitForExistence(timeout: Self.shootTimeout), "no Loops panel header.\n\(stepLog)")
        loops.tap()
        note("folded Loops")
        XCTAssertTrue(app.buttons["Loops, collapsed"].waitForExistence(timeout: Self.shootTimeout),
                      "Loops didn't fold.\n\(stepLog)")

        let header = app.buttons["Snags, collapsed"]
        XCTAssertTrue(header.waitForExistence(timeout: Self.shootTimeout),
                      "no Snags panel — did Binta's snags seed?\n\(stepLog)")
        awaitHittable(header)
        header.tap()
        note("opened Snags")

        // The last row, the solo's, in the picture: the panel can run past the bottom once it's open.
        let last = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Snag at ' AND label ENDSWITH ', Solo opener'"))
        raisePanels(until: { self.isInFrame(last, of: app) }, called: "the solo's snag", in: app)

        captureChromeless(app, slug: "reference/snags-panel", screen: "the song player's Snags panel",
                          ownedBy: ["Snags, expanded", ScreenshotSeedText.bintaSnagLine])
    }

    /// `song-player/landscape` — the player on its side, with the drawer that holds its loops and markers open (ADR 0042).
    @MainActor
    func testPlayerOnItsSide() {
        let app = launchForShoot()
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        openHeroSong(in: app)
        resetSpeed(in: app)

        XCUIDevice.shared.orientation = .landscapeLeft
        let menu = app.buttons["Loops and markers"]
        XCTAssertTrue(menu.waitForExistence(timeout: Self.shootTimeout), "the player didn't turn.\n\(stepLog)")
        awaitHittable(menu)
        menu.tap()
        note("turned the player on its side and opened its drawer")

        captureChromeless(app, slug: "song-player/landscape", screen: "the song player on its side",
                          ownedBy: ["Back to library", "Waveform"],
                          alsoRequiring: ["Loops, expanded", "Play Chords", "Play Solo opener"],
                          orBeginningWith: ["Markers,", "Snags,"])
    }

    // MARK: - Navigation

    /// Put the speed bar back to 1.00× before a figure that names a speed or a tempo.
    ///
    /// **A song does not open at full speed.** `WaveformPracticeModel` sets `speed` from
    /// `song.resumeSpeed` on load (ADR 0044 — "the speed you last practised it at"), and
    /// `Song.lastPracticedSpeed` is persisted. Binta's `Chords` is seeded at `speed: 0.75`,
    /// so any earlier test in this pass that arms it changes the state every later figure opens in.
    ///
    /// **The passes cannot fix this and are not meant to.** A pass isolates one *area* per erased
    /// device, which stops a routine's history from landing in the library figures. These are all
    /// legitimately player-area tests sharing one device by design; what leaks between them is a
    /// per-song field, not a cross-area write.
    ///
    /// So the state is set rather than inherited. `Reset` is a `PresetPill` in the speed bar that is
    /// always present — `isSelected` when the speed is already 1.0 — so this is safe to call
    /// unconditionally, and it is a control the manual documents rather than a back door.
    ///
    /// The read-back is the point: a lost tap here photographs exactly as confidently as a landed
    /// one, and the two figures that need this both assert a number the wrong speed would change.
    @MainActor
    private func resetSpeed(in app: XCUIApplication) {
        let reset = app.buttons["Reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: Self.shootTimeout),
                      "no 'Reset' pill on the speed bar.\n\(stepLog)")
        awaitHittable(reset)
        reset.tap()
        note("tapped Reset on the speed bar")

        // `element(in:labelStartingWith:)`, not `app.staticTexts[…]`: the readout is a `Button`
        // wrapping its `Text` (it opens numeric entry), so a type-pinned query finds nothing and
        // would report a landed tap as a lost one.
        XCTAssertTrue(element(in: app, labelStartingWith: "Playback speed 1.00")
            .waitForExistence(timeout: Self.shootTimeout), """
            tapped 'Reset' and the speed bar did not read 1.00× — every figure below this names a \
            number that the speed changes, so shooting on would file the right screen at the wrong \
            speed.
            \(stepLog)
            """)
    }
}
