import SwiftData
import SwiftUI

/// A quiz round as it's played (ADR 0378 D3–D5, D10): the questions and how each was answered, what the
/// player has picked on the one showing, and the guitar that plays them. The rules are the engine's
/// (`QuizRoundProgress`, `MissedQuestions`); this holds them for the screen and plays what the mockup
/// played: a question that is a sound as it's asked, and the right answer as it shows.
@MainActor
@Observable
final class QuizRoundModel {
    /// What the round was made from, for its end screen and for another round.
    let quizzes: [Quiz]
    let settings: QuizSettings
    let spelling: NoteSpelling
    /// The player's neck (D12). Neck questions carry their own; Hear the gap's answer shape reads this.
    let instrument: Instrument
    /// The saved Puzzles exercise this round is a run of, and the routine it's in (ADR 0380 D5). `nil` on the
    /// Puzzles list, where a round is nobody's unit.
    let run: QuizExerciseRun?
    let guitar = QuizGuitar()

    private(set) var progress: QuizRoundProgress

    // MARK: The question showing, as answered so far

    /// The answer tapped: a note's pitch class, an interval, or a progression's place among the four.
    private(set) var pick: Int?
    private(set) var pickedInversion: TriadQuestion.Inversion?
    private(set) var pickedTone: ChordTone?
    private(set) var pickedKind: ChordGrip.Quality?
    private(set) var pickedNumeral: Numeral?
    private(set) var pickedScale: GuitarScale?
    /// The fret tapped as the answer: Two notes, Find the note on one string, Make the mode. The taps on the neck are
    /// `QuizRoundModel+Neck`'s, and only it writes these three.
    var tapped: NeckSpot?
    /// Find the note's every place, Finish the scale and Make the mode from major: what's found, a place for each, and the
    /// frets tapped that aren't one (ADR 0379 D4).
    var found: [NeckSpot] = []
    var strays: [NeckSpot] = []
    /// Fill the gaps: the chips put in the gaps, by place, and the gap a chip goes in next.
    private(set) var fills: [Int: Numeral] = [:]
    private(set) var activeGap: Int?
    /// The chord of a progression sounding now, lit as it's heard.
    private(set) var lit: Int?

    /// Whether the end has been logged and the missed questions kept, so it happens once.
    private(set) var isKept = false
    /// Whether this is *Try these 4*: the questions the round before it missed (ADR 0417 D5).
    private(set) var isRetry = false

    @ObservationIgnored private var tapPause: QuizTapPause
    /// Whether *Next* has come up clear of the finger: a chip or a fret stays where it was, and *Check* and *Show the
    /// rest* were where *Next* is now.
    @ObservationIgnored private var nextIsClear = false
    @ObservationIgnored private var lighting: (play: Int, count: Int)?
    @ObservationIgnored private var lightTask: Task<Void, Never>?

    init(items: [QuizRound.Item], quizzes: [Quiz], settings: QuizSettings, spelling: NoteSpelling,
         instrument: Instrument, run: QuizExerciseRun? = nil, startedAt: Date = .now,
         tapPause: QuizTapPause = .inTheApp) {
        self.quizzes = quizzes
        self.settings = settings
        self.spelling = spelling
        self.instrument = instrument
        self.run = run
        self.tapPause = tapPause
        progress = QuizRoundProgress(items: items, startedAt: startedAt)
        resetQuestion()
    }

    /// The puzzles that came up. With more ticked than a round has questions, some don't.
    var askedQuizzes: [Quiz] { quizzes.filter { quiz in progress.items.contains { $0.question.quiz == quiz } } }

    var item: QuizRound.Item? { progress.current }
    var question: QuizQuestion? { progress.current?.question }
    var isAnswered: Bool { progress.currentAnswer != nil }
    var wasRight: Bool { progress.currentAnswer?.isRight == true }
    /// Right, but slow, so it comes back (ADR 0379 D3).
    var wasSlow: Bool { progress.currentAnswer == .slow }

    /// Whether a tap counts: for a moment after something new shows, it was meant for what was there before.
    var takesTaps: Bool { tapPause.isOver }
    private var takesAnswers: Bool { !isAnswered && takesTaps }

    /// What a tap brought is on its way to the screen. The pause counts from here: however long the phone took to get to it,
    /// the second tap of the double tap that brought it is still to come.
    func hasShown() { tapPause.begin() }

    /// The round is turning on its side, or back.
    func turns() {
        tapPause.begin(turning: true)
        nextIsClear = false
    }

    // MARK: - Asking

    /// The first question's clock, and its sound where it's the question. Called once the guitar is open.
    func begin(at date: Date = .now, plays: Bool = true) {
        progress.begin(at: date)
        guard plays, !isAnswered, let question, question.quiz.playsWhenAsked else { return }
        play(question.sound, chords: chordCount(question))
    }

    /// *Hear it*, and the play button above a question: the question's sound, which is the answer's. Find the
    /// note on one string plays the place found, where it was found.
    func hearIt() {
        guard takesTaps, let question else { return }
        if case .findTheNote(let asked) = question, !asked.isEveryPlace, let spot = findAnswer(asked) {
            play(.note(asked.neck.played(spot)))
        } else {
            play(question.sound, chords: chordCount(question))
        }
    }

    /// *Hear yours*: what the player picked, played as the answer is.
    func hearYours() {
        guard takesTaps, let question, let phrase = yours(question) else { return }
        play(phrase, chords: chordCount(question))
    }

    /// A tile under an answer (Triads and the chord-tone quizzes): the chord, then that tile's note.
    func hearTile(_ index: Int) {
        guard takesTaps, isAnswered, let phrase = question?.tileSound(index) else { return }
        play(phrase)
    }

    private func yours(_ question: QuizQuestion) -> GuitarPhrase? {
        switch question {
        case .twoNotes(let asked):
            if let tapped { return asked.sound(ofTap: tapped) }
            return pick.flatMap(asked.sound(ofPick:))
        case .hearTheGap(let asked): return pick.map(asked.sound(ofPick:))
        case .fillTheGaps(let asked): return asked.sound(of: fills)
        case .whichProgression(let asked): return pick.flatMap(asked.sound(ofPick:))
        case .findTheNote(let asked): return tapped.map { .note(asked.neck.played($0)) }
        case .whichChord(let asked): return pickedKind.map(asked.sound(of:))
        case .whichScale(let asked): return pickedScale.map(asked.sound(of:))
        case .numbersInAKey(let asked): return pickedNumeral.map(asked.sound(of:))
        case .nameTheNote, .triads, .chordTones, .chordTonesByEar, .makeTheMode, .finishTheScale: return nil
        }
    }

    /// Whether *Hear yours* shows: a wrong answer that's a sound of its own.
    var hasYours: Bool {
        guard isAnswered, !wasRight, let question else { return false }
        return yours(question) != nil
    }

    // MARK: - Answering

    /// Name the note, *Which interval?*, Hear the gap and Which progression?: the answer tapped. Name the
    /// note's right answer is slow at `date` where the player asked for slow answers to come back (ADR 0379
    /// D3). Hear the gap answered, the interval tapped plays as the one asked did (ADR 0417 D4).
    func choose(_ value: Int, at date: Date = .now) {
        guard takesTaps, let question else { return }
        if isAnswered, case .hearTheGap(let asked) = question { play(asked.sound(ofPick: value)) }
        guard !isAnswered else { return }
        let right: Bool
        switch question {
        case .nameTheNote(let asked): right = asked.isRight(value)
        case .twoNotes(let asked): right = asked.isRight(value)
        case .hearTheGap(let asked): right = asked.isRight(value)
        case .whichProgression(let asked): right = asked.isRight(value)
        default: return
        }
        pick = value
        settle(right, at: date, slowComesBack: question.quiz == .nameTheNote && settings.nameTheNote.slowComesBack)
    }

    /// Which chord?: the kind tapped, and once it's answered, that kind to hear on the same root.
    func choose(_ kind: ChordGrip.Quality) {
        guard takesTaps, case .whichChord(let asked) = question else { return }
        guard !isAnswered else { return play(asked.sound(of: kind)) }
        pickedKind = kind
        settle(asked.isRight(kind))
    }

    /// Numbers in a key: the number tapped, or its chord, and once it's answered, that chord to hear in the key.
    func choose(_ numeral: Numeral) {
        guard takesTaps, case .numbersInAKey(let asked) = question else { return }
        guard !isAnswered else { return play(asked.sound(of: numeral)) }
        pickedNumeral = numeral
        settle(asked.isRight(numeral))
    }

    /// Which scale?: the scale tapped, and once it's answered, that scale to hear on the same root.
    func choose(_ scale: GuitarScale) {
        guard takesTaps, case .whichScale(let asked) = question else { return }
        guard !isAnswered else { return play(asked.sound(of: scale)) }
        pickedScale = scale
        settle(asked.isRight(scale))
    }

    func choose(_ inversion: TriadQuestion.Inversion) {
        guard takesAnswers, case .triads(let asked) = question else { return }
        pickedInversion = inversion
        settle(asked.isRight(inversion))
    }

    func choose(_ tone: ChordTone) {
        guard takesAnswers, let question else { return }
        switch question {
        case .chordTones(let asked), .chordTonesByEar(let asked):
            pickedTone = tone
            settle(asked.isRight(tone))
        default:
            return
        }
    }

    /// The answer shows: right, slow or missed kept for the end, and the answer plays.
    func settle(_ right: Bool, at date: Date = .now, slowComesBack: Bool = false, plays: Bool = true,
                nextIsClear: Bool = true) {
        progress.answer(right: right, at: date, slowComesBack: slowComesBack)
        tapPause.begin()
        self.nextIsClear = nextIsClear
        guard plays, let question else { return }
        play(question.sound, chords: chordCount(question))
    }

    // MARK: - Fill the gaps

    /// A gap tapped: the next chip goes there.
    func select(gap place: Int) {
        guard takesAnswers, case .fillTheGaps(let asked) = question, asked.hidden.contains(place) else { return }
        activeGap = place
    }

    /// A chip tapped: it fills the gap that's waiting, plays there, and the next empty gap waits.
    func fill(with chip: Numeral) {
        guard takesAnswers, case .fillTheGaps(let asked) = question, let first = asked.hidden.first else { return }
        let place = activeGap.flatMap { asked.hidden.contains($0) ? $0 : nil } ?? first
        fills[place] = chip
        play(QuizSound.progression([chip.step], in: asked.key))
        let hidden = asked.hidden
        let start = hidden.firstIndex(of: place) ?? 0
        activeGap = (1...hidden.count).map { hidden[(start + $0) % hidden.count] }
            .first { fills[$0] == nil } ?? place
    }

    /// Whether every gap holds a chip, so *Check* can answer.
    var canCheck: Bool {
        guard !isAnswered, case .fillTheGaps(let asked) = question else { return false }
        return !asked.hidden.isEmpty && asked.hidden.allSatisfy { fills[$0] != nil }
    }

    func check() {
        guard canCheck, takesTaps, case .fillTheGaps(let asked) = question else { return }
        settle(asked.isRight(fills), nextIsClear: false)
    }

    /// A progression's chord tapped, played on its own.
    func strum(place: Int) {
        guard takesTaps, let question else { return }
        switch question {
        case .fillTheGaps(let asked) where asked.steps.indices.contains(place):
            play(QuizSound.progression([asked.steps[place]], in: asked.key))
        case .whichProgression(let asked) where asked.steps.indices.contains(place):
            play(QuizSound.progression([asked.steps[place]], in: asked.key))
        default:
            break
        }
    }

    // MARK: - Moving on

    /// On to the next question, or to the end. Fill the gaps with nothing hidden is heard, not answered,
    /// so *Next* is its answer. At the end, the time is logged and the missed questions kept (D5, D10).
    ///
    /// `pageMoved` where the answer laid the page out again, as on a phone on its side, so *Next* may be under the
    /// finger. Anywhere else a player who goes straight on is never held up.
    func next(in context: ModelContext, at date: Date = .now, pageMoved: Bool = true) {
        guard takesTaps || (isAnswered && nextIsClear && !pageMoved) else { return }
        if !isAnswered, case .fillTheGaps(let asked) = question, asked.isListening {
            progress.answer(.heard)
        }
        guard isAnswered else { return }
        guitar.stop()
        progress.next(at: date)
        resetQuestion()
        if progress.isOver {
            keep(in: context)
        } else if let question, question.quiz.playsWhenAsked {
            play(question.sound, chords: chordCount(question))
        }
    }

    /// *Try these 4* (ADR 0417 D5): a round of only the questions this one missed.
    func tryMissed(at date: Date = .now) {
        guard progress.isOver, !progress.missed.isEmpty else { return }
        var generator = SystemRandomNumberGenerator()
        restart(with: QuizRound.again(progress.missed, using: &generator), isRetry: true, at: date)
    }

    /// Another round, from the same list, kept from here.
    func restart(with items: [QuizRound.Item], isRetry: Bool = false, at date: Date = .now) {
        guitar.stop()
        progress = QuizRoundProgress(items: items, startedAt: date)
        self.isRetry = isRetry
        isKept = false
        resetQuestion()
        begin(at: date)
    }

    /// The end, once: its time to the log, capped a minute a question, and the missed questions kept.
    /// Nothing of the count is kept anywhere. A saved exercise's round logs as a run of that exercise, in its
    /// routine, and marks it practised; it keeps the missed questions as any round does (ADR 0380 D5).
    private func keep(in context: ModelContext) {
        guard progress.isOver, !isKept else { return }
        isKept = true
        let ended = progress.endedAt ?? .now
        if let seconds = progress.loggedSeconds {
            PracticeLogWriter.log(kind: run == nil ? .quiz : .exercise, startedAt: progress.startedAt,
                                  endedAt: progress.startedAt.addingTimeInterval(seconds),
                                  unitUID: run?.exercise.uid, routineUID: run?.routineUID,
                                  unitLabel: run?.exercise.name, into: context)
        }
        // At the end, not at Start as a drill's is: a round left early logs nothing (ADR 0378 D10), so it
        // hasn't been practised either. The keeper's save below carries it.
        run?.exercise.markPracticed(ended)
        // Got right straight after seeing the answer, a question still comes back, as the end before this one said.
        let kept = isRetry ? progress.outcomes.filter(\.comesBack) : progress.outcomes
        MissedQuizKeeper.keep(kept, at: ended, in: context)
    }

    /// Nothing picked yet on what shows now: a question, or the end.
    private func resetQuestion() {
        tapPause.begin()
        pick = nil
        pickedInversion = nil
        pickedTone = nil
        pickedKind = nil
        pickedNumeral = nil
        pickedScale = nil
        tapped = nil
        found = []
        strays = []
        fills = [:]
        if case .fillTheGaps(let asked) = question { activeGap = asked.hidden.first } else { activeGap = nil }
        stopLighting()
    }

}

// MARK: - Sound, and the chords lit as they're heard

extension QuizRoundModel {
    /// Play a phrase. A progression's chords light one by one as they're heard.
    func play(_ phrase: GuitarPhrase, chords: Int? = nil) {
        stopLighting()
        let number = guitar.play(phrase)
        if let chords { lighting = (number, chords) }
    }

    /// The guitar says when a phrase starts to be heard: light its chords from then, one every
    /// `GuitarPhrase.chordSeconds`, and none once it's through.
    func light(from heard: QuizGuitar.Heard?) {
        guard let heard, let lighting, lighting.play == heard.play else { return }
        self.lighting = nil
        lightTask?.cancel()
        lightTask = Task { [weak self] in
            for chord in 0...lighting.count {
                let due = heard.startsAt + .seconds(Double(chord) * GuitarPhrase.chordSeconds)
                try? await Task.sleep(until: due, clock: .continuous)
                guard !Task.isCancelled else { return }
                self?.lit = chord < lighting.count ? chord : nil
            }
        }
    }

    /// Quiet, with no chord lit: a guide is opening over the answer (ADR 0418 D2), and plays through this guitar.
    func hush() {
        stopLighting()
        guitar.stop()
    }

    private func stopLighting() {
        lighting = nil
        lightTask?.cancel()
        lightTask = nil
        lit = nil
    }

    private func chordCount(_ question: QuizQuestion) -> Int? {
        switch question {
        case .fillTheGaps(let asked): asked.steps.count
        case .whichProgression(let asked): asked.steps.count
        default: nil
        }
    }
}

extension QuizTapPause {
    /// The app's own, and none for a UI test, which taps as soon as something shows, unless it asks for it.
    static var inTheApp: Self { UITestRuntime.quizTapsPause ? Self() : .none }
}
