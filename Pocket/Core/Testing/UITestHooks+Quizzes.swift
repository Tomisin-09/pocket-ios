/// The puzzles (ADR 0378). Found by these, never by their words, which are working names.
extension UITestHooks {
    /// Home's Learn tile beside Toolkit.
    static let quizzesTile = "home.quizzesTile"
    /// A row's tick, and its arrow (or lock), by `Quiz.rawValue` (`nameTheNote`, `twoNotes`, …).
    static func quizRow(_ rawValue: String) -> String { "quizzes.row.\(rawValue)" }
    static func quizOptions(_ rawValue: String) -> String { "quizzes.options.\(rawValue)" }
    /// The bar's length pills, by the number of questions, and *Start*.
    static func quizLength(_ count: Int) -> String { "quizzes.length.\(count)" }
    static let quizStart = "quizzes.start"
    /// *Time the round*, beside the lengths, and the line over Start (ADR 0435): the quickest so far, or what a miss adds.
    static let quizTimeTheRound = "quizzes.timeTheRound"
    static let quizToBeat = "quizzes.toBeat"
    static let quizMix = "quizzes.mix"
    /// A settings sheet's *Done*, and the chips in it (ADR 0404 D4–D6): an interval's by semitones, Two notes' same
    /// note 0, and a kind's and a scale's by raw value.
    static let quizSheetDone = "quizzes.sheetDone"
    static func quizIntervalChip(_ semitones: Int) -> String { "quizzes.interval.\(semitones)" }
    static func quizKindPick(_ kind: String) -> String { "quizzes.kind.\(kind)" }
    static func quizScalePick(_ scale: String) -> String { "quizzes.scale.\(scale)" }
    /// Triads' and Stay in position's strings, by the set's raw value, and where Stay in position asks: `any` or `one`.
    static func quizStringsPick(_ set: String) -> String { "quizzes.strings.\(set)" }
    static func quizSpot(_ spot: String) -> String { "quizzes.spot.\(spot)" }
    /// A way Chords in the scale asks: `chord`, `number` or `scale`.
    static func quizAskFor(_ way: String) -> String { "quizzes.askFor.\(way)" }
    /// A tile under an answer, by its place: a chord tone, or a Triads note.
    static func quizTile(_ index: Int) -> String { "quiz.tile.\(index)" }
    /// A round: its close button, counter, *Full screen* (ADR 0404 D7), title, *From an earlier round*, big play button
    /// and hint.
    static let quizEndRound = "quiz.endRound"
    static let quizCounter = "quiz.counter"
    static let quizClock = "quiz.clock"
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
    static let quizMixNames = "quizzes.mixNames"
    static let quizPlacesCaption = "quizzes.placesCaption"
    static let quizSlowComeBack = "quiz.slowComeBack"
    /// Quick look (ADR 0439): *Show it* and *Look again*, the end's line, and a length in a sheet by its raw value, or `off`.
    static let quizLook = "quiz.look"
    static let quizLookedAgain = "quiz.lookedAgain"
    static func quizLookPick(_ look: String) -> String { "quizzes.look.\(look)" }
    /// The answer's card: its headline, *Hear it*, *Hear yours* and *Next*.
    static let quizHeadline = "quiz.headline"
    static let quizHearIt = "quiz.hearIt"
    static let quizHearYours = "quiz.hearYours"
    static let quizNext = "quiz.next"
    /// `-quizTapPause`: lets go of taps as a round's screen changes under `-uiTesting`, as it does everywhere else.
    static let quizTapPauseArgument = "-quizTapPause"
    /// The end: the count, a missed question's row, *Another round* and *Done*.
    static let quizScore = "quiz.score"
    static let quizTime = "quiz.time"
    static let quizMissedRow = "quiz.missedRow"
    static let quizAnotherRound = "quiz.anotherRound"
    static let quizTryMissed = "quiz.tryMissed"
    static let quizDone = "quiz.done"
    /// *Save as exercise* (ADR 0380 D2): the list's toolbar button and the end's. New puzzles' name field is
    /// `exerciseNameField`, as the drill form's is; then a puzzle's row by `Quiz.rawValue`, *Change puzzles* and
    /// *Create*. Its length is the system's segmented control, found by its numbers.
    static let quizSaveAsExercise = "quizzes.saveAsExercise"
    static let quizEndSave = "quiz.saveAsExercise"
    static func newPuzzlesRow(_ rawValue: String) -> String { "newPuzzles.row.\(rawValue)" }
    static let newPuzzlesChange = "newPuzzles.change"
    static let newPuzzlesCreate = "newPuzzles.create"
    static let newPuzzlesTimed = "newPuzzles.timed"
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
    static let editPuzzlesTimed = "editPuzzles.timed"
}
