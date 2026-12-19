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
    let guitar = QuizGuitar()

    private(set) var progress: QuizRoundProgress

    // MARK: The question showing, as answered so far

    /// The answer tapped: a note's pitch class, an interval, or a progression's place among the four.
    private(set) var pick: Int?
    private(set) var pickedInversion: TriadQuestion.Inversion?
    private(set) var pickedTone: ChordTone?
    /// Two notes: the fret tapped as the answer.
    private(set) var tapped: NeckSpot?
    /// Fill the gaps: the chips put in the gaps, by place, and the gap a chip goes in next.
    private(set) var fills: [Int: Numeral] = [:]
    private(set) var activeGap: Int?
    /// The chord of a progression sounding now, lit as it's heard.
    private(set) var lit: Int?

    /// Whether the end has been logged and the missed questions kept, so it happens once.
    private(set) var isKept = false

    @ObservationIgnored private var lighting: (play: Int, count: Int)?
    @ObservationIgnored private var lightTask: Task<Void, Never>?

    init(items: [QuizRound.Item], quizzes: [Quiz], settings: QuizSettings, spelling: NoteSpelling,
         instrument: Instrument, startedAt: Date = .now) {
        self.quizzes = quizzes
        self.settings = settings
        self.spelling = spelling
        self.instrument = instrument
        progress = QuizRoundProgress(items: items, startedAt: startedAt)
        resetQuestion()
    }

    var item: QuizRound.Item? { progress.current }
    var question: QuizQuestion? { progress.current?.question }
    var isAnswered: Bool { progress.currentAnswer != nil }
    var wasRight: Bool { progress.currentAnswer == .right }

    // MARK: - Asking

    /// The first question's sound, where it's the question. Called once the guitar is open.
    func begin() {
        guard !isAnswered, let question, question.quiz.playsWhenAsked else { return }
        play(question.sound, chords: chordCount(question))
    }

    /// *Hear it*, and the play button above a question: the question's sound, which is the answer's.
    func hearIt() {
        guard let question else { return }
        play(question.sound, chords: chordCount(question))
    }

    /// *Hear yours*: what the player picked, played as the answer is.
    func hearYours() {
        guard let question, let phrase = yours(question) else { return }
        play(phrase, chords: chordCount(question))
    }

    /// A tile under an answer (Triads and the chord-tone quizzes): the chord, then that tile's note.
    func hearTile(_ index: Int) {
        guard isAnswered, let phrase = question?.tileSound(index) else { return }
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
        case .nameTheNote, .triads, .chordTones, .chordTonesByEar: return nil
        }
    }

    /// Whether *Hear yours* shows: a wrong answer that's a sound of its own.
    var hasYours: Bool {
        guard isAnswered, !wasRight, let question else { return false }
        return yours(question) != nil
    }

    // MARK: - Answering

    /// Name the note, *Which interval?*, Hear the gap and Which progression?: the answer tapped.
    func choose(_ value: Int) {
        guard !isAnswered, let question else { return }
        let right: Bool
        switch question {
        case .nameTheNote(let asked): right = asked.isRight(value)
        case .twoNotes(let asked): right = asked.isRight(value)
        case .hearTheGap(let asked): right = asked.isRight(value)
        case .whichProgression(let asked): right = asked.isRight(value)
        case .triads, .chordTones, .chordTonesByEar, .fillTheGaps: return
        }
        pick = value
        settle(right)
    }

    func choose(_ inversion: TriadQuestion.Inversion) {
        guard !isAnswered, case .triads(let asked) = question else { return }
        pickedInversion = inversion
        settle(asked.isRight(inversion))
    }

    func choose(_ tone: ChordTone) {
        guard !isAnswered, let question else { return }
        switch question {
        case .chordTones(let asked), .chordTonesByEar(let asked):
            pickedTone = tone
            settle(asked.isRight(tone))
        default:
            return
        }
    }

    /// A fret tapped on the neck. In Two notes, a tap on the answer string answers *Put* or *Move*; any
    /// other tap, there or on a chord's shape, plays its note.
    func tap(_ spot: NeckSpot) {
        guard let question else { return }
        switch question {
        case .twoNotes(let asked) where !isAnswered && asked.answers(spot):
            tapped = spot
            settle(asked.isRight(tapped: spot))
        case .twoNotes(let asked): play(.note(asked.neck.played(spot)))
        case .triads(let asked): play(.note(asked.neck.played(spot)))
        case .chordTones, .chordTonesByEar: play(.note(spot))
        default: break
        }
    }

    /// The answer shows: right or missed kept for the end, and the answer plays.
    private func settle(_ right: Bool) {
        progress.answer(right ? .right : .missed)
        guard let question else { return }
        play(question.sound, chords: chordCount(question))
    }

    // MARK: - Fill the gaps

    /// A gap tapped: the next chip goes there.
    func select(gap place: Int) {
        guard !isAnswered, case .fillTheGaps(let asked) = question, asked.hidden.contains(place) else { return }
        activeGap = place
    }

    /// A chip tapped: it fills the gap that's waiting, plays there, and the next empty gap waits.
    func fill(with chip: Numeral) {
        guard !isAnswered, case .fillTheGaps(let asked) = question, let first = asked.hidden.first else { return }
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
        guard canCheck, case .fillTheGaps(let asked) = question else { return }
        settle(asked.isRight(fills))
    }

    /// A progression's chord tapped, played on its own.
    func strum(place: Int) {
        guard let question else { return }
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
    func next(in context: ModelContext, at date: Date = .now) {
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

    /// Another round, from the same list, kept from here.
    func restart(with items: [QuizRound.Item], at date: Date = .now) {
        guitar.stop()
        progress = QuizRoundProgress(items: items, startedAt: date)
        isKept = false
        resetQuestion()
        begin()
    }

    /// The end, once: its time to the log, capped a minute a question, and the missed questions kept.
    /// Nothing of the count is kept anywhere.
    private func keep(in context: ModelContext) {
        guard progress.isOver, !isKept else { return }
        isKept = true
        if let seconds = progress.loggedSeconds {
            PracticeLogWriter.log(kind: .quiz, startedAt: progress.startedAt,
                                  endedAt: progress.startedAt.addingTimeInterval(seconds), unitUID: nil,
                                  into: context)
        }
        MissedQuizKeeper.keep(progress.outcomes, at: progress.endedAt ?? .now, in: context)
    }

    private func resetQuestion() {
        pick = nil
        pickedInversion = nil
        pickedTone = nil
        tapped = nil
        fills = [:]
        if case .fillTheGaps(let asked) = question { activeGap = asked.hidden.first } else { activeGap = nil }
        stopLighting()
    }

    // MARK: - Sound, and the chords lit as they're heard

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
