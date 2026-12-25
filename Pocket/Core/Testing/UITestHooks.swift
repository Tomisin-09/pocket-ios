/// The contract between the app and `PocketUITests` — the launch argument XCUITest passes in, and
/// the accessibility identifiers the app puts up for it to wait on (ADR 0146 pass 2).
///
/// **This file is compiled into both targets** (see `project.yml`). A UI test runs in its own
/// process and cannot `@testable import` the app, so the only alternative is the same string
/// literal written out twice — and a renamed identifier that silently stops matching doesn't fail
/// fast, it hangs for the full timeout and then fails with a message about the *wrong* thing. That
/// is the exact failure mode this pass exists to remove, so the constant is shared rather than
/// duplicated.
///
/// It holds strings only: no `CommandLine`, no app types, nothing that would mean something
/// different when compiled into the test bundle.
enum UITestHooks {
    /// Passed by `UITestCase.launchApp()`. Read app-side through `UITestRuntime.isActive`, never by
    /// spelling the literal out at the call site.
    static let launchArgument = "-uiTesting"

    /// `-failSaveIn <file>`: under `-uiTesting`, in a Debug build, the first save made from that file
    /// fails (ADR 0318), so a UI test can see *Couldn’t save* and watch *Try again* work. The file is a
    /// `#fileID`, like `Pocket/QuickJournalSheet.swift`.
    static let failSaveInArgument = "-failSaveIn"

    /// A **Darwin notification** a UI test posts to stand in for a call (ADR 0323): under `-uiTesting`,
    /// in a Debug build, the app answers it by posting the `AVAudioSession` interruption the system
    /// would, so a test can watch every transport pause. Nothing else can make an interruption on a
    /// simulator. A Darwin name rather than a launch argument because the test picks the moment: after
    /// it has pressed play.
    static let interruptAudioNotification = "redmoon.uitest.interruptAudio"

    /// `-shotHour <0…23>`: the hour Home's greeting is computed from, for the manual's shoot.
    ///
    /// Home reads the wall clock, and the shoot fakes the status bar to 09:41 — two clocks that
    /// disagree the moment a run crosses a bucket boundary, producing "Late session" under a
    /// morning status bar. That contradiction lives entirely in the pixels, where no assertion
    /// reaches it, so `shoot-manual.sh` used to defend it by refusing to run outside 05:00–11:59.
    ///
    /// A wall-clock gate is the wrong shape for it twice over: it makes a deterministic artefact
    /// depend on when you happened to run it, and it cannot express a figure that needs a
    /// *different* hour — `getting-started/home` asks for an evening greeting and was therefore
    /// unshootable at any time of day. Naming the hour makes both figures reproducible and retires
    /// the gate. Read app-side through `UITestRuntime.shotHour`.
    static let shotHourArgument = "-shotHour"

    /// `-oracleDoor`: puts the **Red Moon Oracle**'s tile back on Home (ADR 0211).
    ///
    /// The Oracle's mechanism is finished and its voice is not, so ADR 0211 closes its door rather
    /// than shipping a reading nobody wanted to read. The screen, the coordinator, the guards and
    /// their tests all stay; only the way in is gone. This argument is what `OracleUITests` walks
    /// through, so the smoke coverage keeps running against a feature no player can reach.
    ///
    /// **It is a second argument rather than `-uiTesting` alone, and that is the whole point.** The
    /// shoot passes `-uiTesting` too (see `shotHourArgument`), so gating the tile on the test flag
    /// would put it back into `reference/home` and `getting-started/home` — figures that would then
    /// show a destination the release build does not have. A figure that lies is the one defect the
    /// manual's checks cannot see, so the door the harness opens is deliberately narrower than the
    /// harness itself. Read app-side through `UITestRuntime.oracleDoorIsOpen`.
    static let oracleDoorArgument = "-oracleDoor"

    /// `-walkthrough`: lets the **first-song walkthrough** run under test (ADR 0149), armed afresh.
    ///
    /// `-uiTesting` alone suppresses it, for the reason the intake is suppressed: a card over the
    /// practice screen would sit on top of every control the rest of the suite drives, and on top of
    /// every figure the manual shoots there. The one test that walks it asks for it by name — a
    /// second argument, like `oracleDoorArgument`, so the shoot can never pick it up by accident.
    /// Read app-side through `UITestRuntime.walkthroughIsOpen`.
    static let walkthroughArgument = "-walkthrough"

    /// `-gestureHints`: lets the song player's hold tips show under `-uiTesting` (ADR 0244), with every
    /// tag back in play. `-uiTesting` alone keeps them off for the walkthrough's reason: a tag over the
    /// song player sits on the controls the suite drives and in the figures the manual shoots there.
    /// Read app-side through `UITestRuntime.gestureHintsAreOpen`.
    static let gestureHintsArgument = "-gestureHints"

    /// `-practiceLinks`: lets the send screens offer **Link** under `-uiTesting` (ADR 0392 D8). Without it a UI test
    /// sees what a release shows until links are switched on. Read app-side through `UITestRuntime.practiceLinksAreOn`.
    static let practiceLinksArgument = "-practiceLinks"
    /// `-openPracticeLink <address>`: at launch, opens that address on the receive door as if it had been tapped in a
    /// message. Debug builds only, with or without `-uiTesting`, so a real link can be tried on a simulator by hand.
    static let openPracticeLinkArgument = "-openPracticeLink"

    /// `-seedNamingPiece`: puts a song in whose *Verse riff* has a saved piece, so a test can open
    /// **Name the notes** (ADR 0235, build order 4). Without it, a `-uiTesting` launch takes that song
    /// back out, so the rest of the suite starts from the library it expects. Read app-side through
    /// `NamingPieceSeed.action(for:)`.
    static let namingPieceArgument = "-seedNamingPiece"
    /// `-seedWatchPiece`: the same song, with its six notes placed on the neck, so a test can open **Watch
    /// it on the neck** (ADR 0254), whose doors stay hidden for a piece with nothing on the neck. Read
    /// app-side through `NamingPieceSeed.action(for:)`.
    static let watchPieceArgument = "-seedWatchPiece"
    /// `-seedGrownLoop`: the same song, with *Verse riff*'s piece counted over only the first half of the loop,
    /// as if the loop had been made longer since, so a test can **Count the new part** (ADR 0376 D3). Read
    /// app-side through `NamingPieceSeed.action(for:)`.
    static let grownLoopArgument = "-seedGrownLoop"
    /// `-seedOverhang`: the same song, with two notes of *Verse riff*'s piece past the loop's end, as if the
    /// loop had been made shorter since, so a test can **Take them out** (ADR 0376 D6).
    static let overhangArgument = "-seedOverhang"
    /// `-keepSeededSong`: leaves that song as the last launch left it, so a test can close the app and open it
    /// again to see what was saved (ADR 0318 D9). Every other launch puts the song back or takes it out.
    static let keepSeededSongArgument = "-keepSeededSong"
    /// `-seedPhraseDrill`: puts in *Phrase test*, a drawn drill five bars long with the holds every new drill
    /// stores, so a test can step a hold by the drill's phrase (ADR 0367). Without it, a `-uiTesting` launch
    /// takes the drill back out. Read app-side through `PhraseDrillSeed.action(for:)`.
    static let phraseDrillArgument = "-seedPhraseDrill"
    /// `-seedPuzzlesRoutine`: puts in *Puzzles routine*, one Puzzles block of two reps, so a test can play a saved
    /// round in a routine (ADR 0380 D5). Without it, a `-uiTesting` launch takes the routine and its exercise
    /// back out. Read app-side through `PuzzlesRoutineSeed.action(for:)`.
    static let puzzlesRoutineArgument = "-seedPuzzlesRoutine"
    /// `-seedOwnPracticeRoutine`: the same, for *Own practice routine*, one *Your own practice* block to leave words half
    /// written in, and *Short run routine*, one drill that ends under a quick note (ADR 0400). Read app-side through
    /// `OwnPracticeRoutineSeed.action(for:)`.
    static let ownPracticeRoutineArgument = "-seedOwnPracticeRoutine"
    /// `-receiveSongPack`: at launch, writes a sent song (*Pack test*, sent by *Tester*) as Send this song
    /// writes one, a `.redmoonpractice` with no audio (ADR 0355 D2), and opens it on the receive door the
    /// way a tapped file arrives. The name is from when it was a `.redmoonpack` (ADR 0236 D8). A UI test
    /// can't hand the app a file, and this is the whole receive path from that point on. Without it, a
    /// `-uiTesting` launch takes any received *Pack test* back out, so the starter track's card, which
    /// needs an empty library, still shows for the tests that want it. Read app-side through
    /// `ReceivedPackSeed`.
    static let receivePackArgument = "-receiveSongPack"
    /// `-receiveLoopsForMySong`: beside `-receiveSongPack`, never instead of it, puts a *Pack test* of the player's own in
    /// the library first (ADR 0395), two seconds longer than the one that arrives and with one loop, *Mine*. So the test
    /// can put the sent loops on it. Read app-side through `ReceivedPackSeed.prepareLibrary(in:)`.
    static let loopsForMySongArgument = "-receiveLoopsForMySong"
    /// The same, with the player's *Pack test* as long as the one that arrives, so there's nothing to line up.
    static let loopsForMySongSameLengthArgument = "-receiveLoopsForMySongSameLength"
    /// `-receiveRoutinePack`: the same, for a routine sent with its song (ADR 0236 D6, ADR 0355 D3): *Pack
    /// routine*, a block on *Pack test*'s loop and a block playing the song. Without it, a `-uiTesting` launch takes
    /// any received *Pack routine* back out with the song.
    static let receiveRoutinePackArgument = "-receiveRoutinePack"
    /// `-receiveExercise`: the same, for *Pack drill* sent on its own (ADR 0399). `-receiveExerciseOnReturn` opens it the
    /// first time the app comes back from the background instead, over whatever the test left open.
    static let receiveExerciseArgument = "-receiveExercise"
    static let receiveExerciseOnReturnArgument = "-receiveExerciseOnReturn"
    /// `-receiveToolkit chord` (or `progression`, or `tab`): the same, for one of those (ADR 0394). Without it, a
    /// `-uiTesting` launch takes any that landed back out. Read app-side through `ReceivedToolkitSeed`.
    static let receiveToolkitArgument = "-receiveToolkit"
    /// `-receiveToolkitOnReturn chord`: the same, opened the first time the app comes back from the background, over
    /// whatever the test left open.
    static let receiveToolkitOnReturnArgument = "-receiveToolkitOnReturn"
    /// `-receiveSharedAudio`: at launch, writes a short tone, *Shared tone.m4a*, and opens it on the
    /// receive door the way an audio file shared from another app arrives (ADR 0273). Without it, a
    /// `-uiTesting` launch takes any *Shared tone* song back out, for the starter track's card as above.
    /// Read app-side through `SharedAudioSeed`.
    static let receiveSharedAudioArgument = "-receiveSharedAudio"
    /// `-receiveSharedAudioOnReturn`: the same file, opened the first time the app comes back from the
    /// background instead of at launch, so a test can leave another screen open first and see the *Added*
    /// alert's **Open** (ADR 0273 D3).
    static let receiveSharedAudioOnReturnArgument = "-receiveSharedAudioOnReturn"
    /// `-restoreSampleCopy`: **Restore from a copy…** is handed files without opening the system's picker, first
    /// one that isn't an archive, then two copies with a drill and a take in each (ADR 0188 S3). Every
    /// `-uiTesting` launch takes those drills back out. Read app-side through `RestoreCopySeed`.
    static let restoreCopyArgument = "-restoreSampleCopy"
    /// `-tapReminderOnReturn`: the first time the app comes back from the background, a practice reminder
    /// for *Morning Routine* has just been tapped (ADR 0186 D6), over whichever screen the test left open. With
    /// `-seedPuzzlesRoutine`, every return after that taps one for *Puzzles routine*. A UI test can't be sure of
    /// a real banner. Read app-side through `ReminderTapSeed`.
    static let tapReminderOnReturnArgument = "-tapReminderOnReturn"
    /// `-tapWidget <song|metronome|tuner|routine|start|practice>`: at launch, that widget has just been tapped (ADR 0396 D4),
    /// and `-tapWidgetOnReturn` the same on each return from the background. The last three are the reminder's: its routine,
    /// its Start, and one with nothing set (ADR 0406). A UI test can't be sure of the Home Screen.
    /// Read app-side through `WidgetTapSeed`.
    static let tapWidgetArgument = "-tapWidget"
    static let tapWidgetOnReturnArgument = "-tapWidgetOnReturn"
    /// `-startClickOutside <launch|leaving>`: the Metronome widget's ▶ is pressed before Red Moon has a screen, or each
    /// time it goes to the background (ADR 0405). Read app-side through `WidgetTapSeed`.
    static let startClickOutsideArgument = "-startClickOutside"
    /// `-seedSongMap`: with `-seedScreenshots`, the shoot's Slow Bend is the one `SongMapPreview` lays out
    /// (sections, chords and notes pieces, a named riff) with three snags on it, one carrying a line. The
    /// manual's song map, Name the notes, Pieces and Snags figures are all of that song. Its own pass, so
    /// no other figure sees a Slow Bend that differs from the demo song. Read app-side through
    /// `ScreenshotSeed.heroSong()`.
    static let songMapArgument = "-seedSongMap"

    /// `-plan free`: runs a `-uiTesting` launch **without** Red Moon's plan (ADR 0256 D9), so a test can
    /// meet the wall. `-uiTesting` alone runs on Pay once, the way every test drove the unlocked app
    /// before, because the suite tests features rather than the gate. `-plan monthly` is the third
    /// state. Read app-side through `UITestRuntime.planOverride`, in Debug builds only.
    static let planArgument = "-plan"
    /// `-plan`'s values.
    static let planFree = "free"
    static let planMonthly = "monthly"
    /// The App Store hasn't answered, as at the start of every launch a player makes, and never does.
    static let planUnanswered = "unanswered"
    /// The wall's headline (ADR 0256 D3). Its words change for a returning player (D4), so a test
    /// finds the wall by this rather than by what it says.
    static let planWallHeadline = "plan.wallHeadline"

    // MARK: The iPad's sidebar (ADR 0382 D3).

    static let sidebar = "sidebar"
    /// A row, by the name it draws (`Song library`, `Settings`, …).
    static func sidebarRow(_ title: String) -> String { "sidebar.row.\(title)" }
    /// The button that opens it, on whichever screen is up, and the one on the sidebar that closes it.
    static let showSidebar = "sidebar.show"
    static let hideSidebar = "sidebar.hide"

    /// A run's step chart, the bars and the tempo over them (`RoutineStairs`), which an iPad draws in proportion
    /// to its width (ADR 0382 D4).
    static let runStairs = "run.stairs"

    // MARK: The quizzes (ADR 0378). Found by these, never by their words, which are working names.

    /// Home's Learn tile beside Toolkit.
    static let quizzesTile = "home.quizzesTile"
    /// A row's tick, and its arrow (or lock), by `Quiz.rawValue` (`nameTheNote`, `twoNotes`, …).
    static func quizRow(_ rawValue: String) -> String { "quizzes.row.\(rawValue)" }
    static func quizOptions(_ rawValue: String) -> String { "quizzes.options.\(rawValue)" }
    /// The bar's length pills, by the number of questions, and *Start*.
    static func quizLength(_ count: Int) -> String { "quizzes.length.\(count)" }
    static let quizStart = "quizzes.start"
    /// A settings sheet's *Done*, and the chips in it (ADR 0404 D4–D6): an interval's by semitones, Two notes' same
    /// note 0, and a kind's and a scale's by raw value.
    static let quizSheetDone = "quizzes.sheetDone"
    static func quizIntervalChip(_ semitones: Int) -> String { "quizzes.interval.\(semitones)" }
    static func quizKindPick(_ kind: String) -> String { "quizzes.kind.\(kind)" }
    static func quizScalePick(_ scale: String) -> String { "quizzes.scale.\(scale)" }
    /// A tile under an answer, by its place: a chord tone, or a Triads note.
    static func quizTile(_ index: Int) -> String { "quiz.tile.\(index)" }
    /// A round: its close button, counter, *Full screen* (ADR 0404 D7), title, *From an earlier round*, big play button
    /// and hint.
    static let quizEndRound = "quiz.endRound"
    static let quizCounter = "quiz.counter"
    static let quizFullScreen = "quiz.fullScreen"
    static let quizTitle = "quiz.title"
    static let quizFromAnEarlierRound = "quiz.fromAnEarlierRound"
    static let quizPlay = "quiz.play"
    static let quizHint = "quiz.hint"
    /// An answer, by its value: a note's pitch class, an interval's semitones, an inversion's or an option's
    /// place, a chord tone's semitones.
    static func quizChip(_ value: Int) -> String { "quiz.chip.\(value)" }
    /// Fill the gaps: a chip by its numeral, a chord's place, and *Check*.
    static func quizFillChip(_ numeral: String) -> String { "quiz.fill.\(numeral)" }
    static func quizSlot(_ place: Int) -> String { "quiz.slot.\(place)" }
    static let quizCheck = "quiz.check"
    /// Find the note's every place and Finish the scale: the count found, and *Show the rest* (ADR 0379 D4).
    static let quizFound = "quiz.found"
    static let quizShowTheRest = "quiz.showTheRest"
    /// Which chord?'s chips, by the kind's raw value, Which scale?'s, by the scale's, and Numbers in a key's, by the
    /// numeral.
    static func quizKindChip(_ kind: String) -> String { "quiz.kind.\(kind)" }
    static func quizScaleChip(_ scale: String) -> String { "quiz.scale.\(scale)" }
    static func quizNumberChip(_ numeral: String) -> String { "quiz.number.\(numeral)" }
    /// Numbers in a key: the number or chord the question shows.
    static let quizNumbersShown = "quiz.numbersShown"
    /// The options sheet of Name the note and Find the note (ADR 0379 D1).
    static func quizOptionsPage(_ page: String) -> String { "quizzes.optionsPage.\(page)" }
    static func quizPreset(_ index: Int) -> String { "quizzes.preset.\(index)" }
    static let quizSlowToggle = "quizzes.slowToggle"
    static let quizPlacesCaption = "quizzes.placesCaption"
    static let quizSlowComeBack = "quiz.slowComeBack"
    /// The answer's card: its headline, *Hear it*, *Hear yours* and *Next*.
    static let quizHeadline = "quiz.headline"
    static let quizHearIt = "quiz.hearIt"
    static let quizHearYours = "quiz.hearYours"
    static let quizNext = "quiz.next"
    /// `-quizTapPause`: lets go of taps as a round's screen changes under `-uiTesting`, as it does everywhere else.
    static let quizTapPauseArgument = "-quizTapPause"
    /// The end: the count, a missed question's row, *Another round* and *Done*.
    static let quizScore = "quiz.score"
    static let quizMissedRow = "quiz.missedRow"
    static let quizAnotherRound = "quiz.anotherRound"
    static let quizDone = "quiz.done"
    /// *Save as exercise* (ADR 0380 D2): the list's toolbar button and the end's. New puzzles' name field is
    /// `exerciseNameField`, as the drill form's is; then a puzzle's row by `Quiz.rawValue`, *Change puzzles* and
    /// *Create*. Its length is the system's segmented control, found by its numbers.
    static let quizSaveAsExercise = "quizzes.saveAsExercise"
    static let quizEndSave = "quiz.saveAsExercise"
    static func newPuzzlesRow(_ rawValue: String) -> String { "newPuzzles.row.\(rawValue)" }
    static let newPuzzlesChange = "newPuzzles.change"
    static let newPuzzlesCreate = "newPuzzles.create"
    /// The list's rows where a saved round's puzzles are chosen, named apart from the list's, which a sheet
    /// keeps in the tree beneath it.
    static func puzzleChoiceRow(_ rawValue: String) -> String { "puzzleChoices.row.\(rawValue)" }
    static func puzzleChoiceOptions(_ rawValue: String) -> String { "puzzleChoices.options.\(rawValue)" }
    /// A saved Puzzles exercise's screen (ADR 0380 D5): its round's caption, a puzzle's row by `Quiz.rawValue`,
    /// and Start.
    static let savedPuzzlesRound = "savedPuzzles.round"
    static func savedPuzzlesRow(_ rawValue: String) -> String { "savedPuzzles.row.\(rawValue)" }
    static let savedPuzzlesStart = "savedPuzzles.start"
    /// Its *Edit puzzles* (ADR 0380 D3), and the sheet's Done and the line saying what it will work on.
    static let editPuzzles = "savedPuzzles.edit"
    static let editPuzzlesDone = "editPuzzles.done"
    static let editPuzzlesWorksOn = "editPuzzles.worksOn"
    static func editPuzzlesLength(_ count: Int) -> String { "editPuzzles.length.\(count)" }
    /// A goal skill's fix button, by the skill's id: two skills can show the same words.
    static func goalSkillFix(_ skillID: String) -> String { "goalSkill.fix.\(skillID)" }

    /// Settings ▸ Appearance's Theme row (ADR 0311 D7). Its value is the theme's name, which changes.
    static let themeRow = "settings.appearance.theme"
    /// A card on the Theme screen, by `MoonTheme.rawValue` (`blood`, `harvest`, …).
    static func themeCard(_ rawValue: String) -> String { "settings.theme.\(rawValue)" }
    /// Settings ▸ Appearance's App Icon row (ADR 0314). Its value is the icon's name, which changes.
    static let appIconRow = "settings.appearance.appIcon"
    /// A choice on the App Icon screen, by `AppIconChoice.rawValue` (`matchesTheme`, `blood`, …).
    static func appIconOption(_ rawValue: String) -> String { "settings.appIcon.\(rawValue)" }

    /// Marks Home as **finished seeding**, not merely rendered.
    ///
    /// First-launch seeding is a `.task` that paints Home before it completes, so "Home is on
    /// screen" and "the seeded content exists" are different moments — up to seconds apart on a
    /// cold simulator. Every wait that guessed at that gap with a hardcoded duration is what
    /// flaked. Tests wait on this instead, once, and then assert against a settled app.
    static let homeSeedingComplete = "home.seedingComplete"

    /// The URL field on the reference-link editor (ADR 0167) — the gate that says *this sheet is
    /// open*.
    ///
    /// It exists because the two obvious gates both failed. `navigationBars["Add a link"]` is not
    /// dependable for a sheet (`capture()` learned the same and resolves the title inside the bar's
    /// subtree), and it is a phrase the presenting screen's own button already carries, so it is one
    /// mistake away from being satisfiable before the sheet opens at all. `buttons["Paste"]` was the
    /// second attempt: `PasteButton` is a system control whose exposed label is Apple's to change
    /// and to localise, so gating on it is a guess about somebody else's accessibility text.
    /// An identifier we set ourselves is neither.
    static let referenceLinkField = "reference.linkField"

    /// The routine's **Description** field (ADR 0177) — the gate that says *edit mode is on and the
    /// prose section is drawn*.
    ///
    /// An identifier rather than the placeholder text, for two reasons the harness has paid for
    /// before. A `TextField(axis: .vertical)` is not exposed as a `textField` at all — XCUITest sees
    /// a **text view** — so a query written against the wrong element type finds nothing and reports
    /// it as "the field is missing" rather than "you asked for the wrong kind of thing". And the
    /// placeholder is user-facing copy: rewording it would silently break a test that has nothing to
    /// do with wording.
    static let routineDescriptionField = "routine.descriptionField"

    /// The New exercise form's **Name** field. Its placeholder shows the suggested name when the options
    /// suggest one (ADR 0334), so it changes as the options do and can't be what a test finds it by.
    static let exerciseNameField = "exercise.nameField"

    /// The control that opens a take's own screen (ADR 0174) — the title half of a take row, which
    /// is a separate button from the play glyph beside it.
    ///
    /// An identifier rather than a label prefix, for the reason the harness keeps relearning: the
    /// button's label is its whole line concatenated — name, duration, note marker, time — and the
    /// only stable part of it is the word *Take*, which is also the prefix of the Journal's **Takes**
    /// filter sitting a few points above it. A prefix match found the filter first, tapped it, and
    /// reported that the take had been opened. The row is the thing being aimed at, so the row says
    /// so itself.
    static let takeRowOpen = "take.rowOpen"

    /// The way from a take to an older one of the same thing (ADR 0397).
    static let thenAndNowRow = "take.thenAndNow"
    /// `-seedThreeTakes`: a drill, *Three takes*, with a take from forty days ago, one from ten and one from now, each
    /// with sound in it. Every other `-uiTesting` launch takes them back out. Read app-side through `ThreeTakesSeed`.
    static let threeTakesArgument = "-seedThreeTakes"

    /// The **Add note here** control in the take screen's Moments section (ADR 0175).
    ///
    /// An identifier for the same reason `takeRowOpen` is one, one step worse: the take's actions
    /// menu carries an item with the *same words*, so a label match has two hits on one screen and
    /// picks whichever the query orders first. The section's button is the one the shoot aims at.
    static let takeAddMoment = "take.addMoment"

    /// Home's **This week** strip, which became the way into the Practice log (ADR 0208).
    ///
    /// An identifier rather than a label, and this one buys something the other two do not. The
    /// strip's job is to *say the three numbers*; if the harness needed a stable label to aim at,
    /// the button would have to be called something fixed like "Practice log" — and VoiceOver would
    /// then announce a bare destination name in place of the minutes, days and notes that are the
    /// entire reason the strip exists. An identifier lets the label stay the numbers.
    ///
    /// The screen it opens is still gated on `navigationBars["Practice log"]`, never on a static
    /// text: `HomeSection` uppercases its title, so **Home and the Practice log both render
    /// `THIS WEEK`** — the string the shoot used to gate on, which after this move would have been
    /// true of the screen it was leaving.
    static let practiceLogDoor = "home.practiceLogDoor"

    /// A practised day's bar in the Practice log's week chart, and a kind's row in *What you played*
    /// (ADR 0241) — what the shoot taps to photograph the list narrowed to a day with one kind open.
    ///
    /// Identifiers for the same reason as the door: both labels are the **numbers** ("Tuesday 29
    /// September, 23 minutes", "Loops, 40 minutes"), which change with the seed's dates, and a fixed
    /// label would cost VoiceOver the very minutes the controls exist to read out.
    static let practiceLogDay = "practiceLog.day"
    static let practiceLogKind = "practiceLog.kind"
    /// The *By kind* / *By song* switch over *What you played* (ADR 0295).
    static let practiceLogGrouping = "practiceLog.grouping"
    /// The *When you play* row under the month, and the switch on the screen it opens (ADR 0351 D5).
    /// An identifier because the row's label is its answer (*Evenings, mostly · 24 min a sitting*),
    /// which changes with the seed's dates and the hour the test runs.
    static let practiceLogWhenYouPlay = "practiceLog.whenYouPlay"
    static let whenYouPlayAnswer = "whenYouPlay.answer"
    /// The *Goals* row beside it, and each goal's row on the screen it opens (ADR 0351 D6). The same
    /// reason: both labels carry the month's minutes.
    static let practiceLogGoals = "practiceLog.goals"
    static let practiceGoalsRow = "practiceGoals.row"
    /// ‹Month›, in full (ADR 0351 D1): the card that leads the log in a month's first week, the row
    /// under *More about* a finished month, and on the recap screen its picture switch and share.
    static let practiceLogRecapCard = "practiceLog.recapCard"
    static let practiceLogRecap = "practiceLog.recap"
    static let monthRecapPicture = "monthRecap.picture"
    static let monthRecapShare = "monthRecap.share"
    /// The Practice log's ⋯ menu (ADR 0351 D8), which holds *Export spreadsheet…*.
    static let practiceLogActions = "practiceLog.actions"
    /// The log as a column beside the Journal's timeline, on an iPad (ADR 0382 D4).
    static let practiceLogColumn = "practiceLog.column"
}
