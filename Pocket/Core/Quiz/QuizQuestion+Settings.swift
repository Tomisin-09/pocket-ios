import Foundation

/// A missed question keeps to the settings (ADR 0404 D1). It comes back only when the settings as they are now
/// would ask it, with their answers and spelling; until then it waits. And it's the same question whatever each
/// was set to, so answering it right once is enough.
extension QuizQuestion {
    /// The question as `settings` would ask it: `nil` while they wouldn't.
    func within(_ settings: QuizSettings, // swiftlint:disable:this cyclomatic_complexity
                using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
        switch self {
        case .nameTheNote(let question):
            question.within(settings.nameTheNote).map(QuizQuestion.nameTheNote)
        case .findTheNote(let question):
            question.within(settings.findTheNote).map(QuizQuestion.findTheNote)
        case .twoNotes(let question):
            question.within(settings.twoNotesIntervals, sameNote: settings.twoNotesSameNote, using: &generator)
                .map(QuizQuestion.twoNotes)
        case .triads(let question):
            question.isMinor && settings.triadKinds == .majorOnly ? nil : self
        case .hearTheGap(let question):
            question.within(settings.gapIntervals, plays: settings.gapPlays, using: &generator)
                .map(QuizQuestion.hearTheGap)
        case .chordTones(let question):
            settings.chordToneKinds.contains(question.quality) ? self : nil
        case .chordTonesByEar(let question):
            settings.chordTonesByEarKinds.contains(question.quality) ? self : nil
        case .whichChord(let question):
            question.within(settings.whichChordKinds, plays: settings.whichChordPlays).map(QuizQuestion.whichChord)
        case .whichScale(let question):
            question.within(settings.whichScales).map(QuizQuestion.whichScale)
        case .makeTheMode(let question):
            question.isIn(settings.modesToMake, settings.modeShapes) ? self : nil
        case .finishTheScale(let question):
            question.isIn(settings.scalesToFinish, settings.finishShapes) ? self : nil
        case .numbersInAKey(let question):
            question.within(settings.numbers, keys: settings.numberKeys, asks: settings.numbersAsk)
                .map(QuizQuestion.numbersInAKey)
        case .fillTheGaps(let question):
            question.within(settings.fillChords, hide: settings.hide, using: &generator)
                .map(QuizQuestion.fillTheGaps)
        case .whichProgression: self
        }
    }

    /// Whether `other` asks the same thing: the place, the notes or the chord, whatever each was set to, so not
    /// the wrong answers it's offered among or how it plays.
    func isTheSame(as other: QuizQuestion) -> Bool {
        switch (self, other) {
        case (.nameTheNote(let mine), .nameTheNote(let theirs)):
            (mine.spot, mine.instrument) == (theirs.spot, theirs.instrument)
        case (.findTheNote(let mine), .findTheNote(let theirs)):
            (mine.pitchClass, mine.spot?.string, mine.instrument)
                == (theirs.pitchClass, theirs.spot?.string, theirs.instrument)
        case (.twoNotes(let mine), .twoNotes(let theirs)): mine.asksTheSame(as: theirs)
        case (.hearTheGap(let mine), .hearTheGap(let theirs)):
            (mine.interval, mine.direction, mine.first) == (theirs.interval, theirs.direction, theirs.first)
        case (.whichChord(let mine), .whichChord(let theirs)):
            (mine.root, mine.quality) == (theirs.root, theirs.quality)
        case (.whichScale(let mine), .whichScale(let theirs)):
            (mine.root, mine.scale) == (theirs.root, theirs.scale)
        case (.numbersInAKey(let mine), .numbersInAKey(let theirs)):
            (mine.key, mine.numeral, mine.asksFor) == (theirs.key, theirs.numeral, theirs.asksFor)
        case (.fillTheGaps(let mine), .fillTheGaps(let theirs)): mine.asksTheSame(as: theirs)
        case (.whichProgression(let mine), .whichProgression(let theirs)):
            (mine.steps, mine.key) == (theirs.steps, theirs.key)
        default: self == other
        }
    }

    /// Whether it asks about what `last` did: the same spot, note, interval, chord, scale or progression, however
    /// and wherever each asks it. No puzzle asks that twice running while it has anything else to ask.
    func repeats(_ last: QuizQuestion) -> Bool {
        switch (self, last) {
        case (.findTheNote(let mine), .findTheNote(let theirs)): mine.pitchClass == theirs.pitchClass
        case (.hearTheGap(let mine), .hearTheGap(let theirs)): mine.interval == theirs.interval
        case (.chordTones(let mine), .chordTones(let theirs)),
             (.chordTonesByEar(let mine), .chordTonesByEar(let theirs)):
            (mine.root, mine.quality) == (theirs.root, theirs.quality)
        case (.whichScale(let mine), .whichScale(let theirs)): mine.scale == theirs.scale
        case (.makeTheMode(let mine), .makeTheMode(let theirs)): mine.mode == theirs.mode
        case (.finishTheScale(let mine), .finishTheScale(let theirs)): mine.scale == theirs.scale
        case (.numbersInAKey(let mine), .numbersInAKey(let theirs)):
            (mine.key, mine.numeral) == (theirs.key, theirs.numeral)
        case (.fillTheGaps(let mine), .fillTheGaps(let theirs)): mine.steps == theirs.steps
        case (.whichProgression(let mine), .whichProgression(let theirs)): mine.steps == theirs.steps
        default: isTheSame(as: last)
        }
    }
}

extension NameTheNoteQuestion {
    func within(_ options: NoteOptions) -> NameTheNoteQuestion? {
        options.askedPlaces(on: neck).contains(spot)
            ? NameTheNoteQuestion(spot: spot, options: options, instrument: instrument) : nil
    }
}

extension FindTheNoteQuestion {
    /// One string's comes back where the options ask the note on that string, which may be an octave along it.
    func within(_ options: NoteOptions) -> FindTheNoteQuestion? {
        guard options.asksFor != (isEveryPlace ? .oneString : .everyPlace) else { return nil }
        let asked = options.askedPlaces(on: neck).filter { neck.midi($0).map { $0 % 12 } == pitchClass }
        guard let spot else {
            return asked.isEmpty ? nil
                : FindTheNoteQuestion(pitchClass: pitchClass, spot: nil, options: options, instrument: instrument)
        }
        let onTheString = asked.filter { $0.string == spot.string }
        guard let place = onTheString.contains(spot) ? spot : onTheString.first else { return nil }
        return FindTheNoteQuestion(pitchClass: pitchClass, spot: place, options: options, instrument: instrument)
    }
}

extension TwoNotesQuestion {
    /// *Which interval?* offers answers drawn from the intervals picked now, and waits where one of them can't be
    /// played by the 12th fret, as `make` asks only where all four can.
    func within(_ intervals: IntervalSet, sameNote: Bool,
                using generator: inout some RandomNumberGenerator) -> TwoNotesQuestion? {
        let isPicked = { intervals.semitones.contains($0) }
        guard interval == 0 ? sameNote : isPicked(interval), from.map(isPicked) ?? true else { return nil }
        guard ask == .whichInterval else { return self }
        // The draw is random only between answers equally near, so a few tries see them all.
        for _ in 0..<40 {
            let drawn = TwoNotesQuestion(ask: ask, root: root, interval: interval, from: from, target: target,
                                         choices: intervals.choices(around: interval, using: &generator),
                                         instrument: instrument)
            if drawn.choices.allSatisfy({ drawn.sound(ofPick: $0) != nil }) { return drawn }
        }
        return nil
    }
}

extension GapQuestion {
    func within(_ intervals: IntervalSet, plays: GapPlays,
                using generator: inout some RandomNumberGenerator) -> GapQuestion? {
        guard intervals.semitones.contains(interval), plays.directions.contains(direction) else { return nil }
        return GapQuestion(interval: interval, direction: direction, first: first,
                           choices: Self.choices(for: interval, from: intervals, using: &generator))
    }
}

extension WhichChordQuestion {
    func within(_ kinds: ChordKinds, plays: ChordPlays) -> WhichChordQuestion? {
        kinds.contains(quality)
            ? WhichChordQuestion(root: root, quality: quality, frets: frets, kinds: kinds, plays: plays) : nil
    }
}

extension WhichScaleQuestion {
    func within(_ scales: ScaleSet) -> WhichScaleQuestion? {
        scales.contains(scale) ? WhichScaleQuestion(root: root, scale: scale, scales: scales) : nil
    }
}

extension MakeTheModeQuestion {
    func isIn(_ modes: ScaleSet, _ shapes: ScaleShapes) -> Bool {
        modes.contains(mode) && Self.questions(mode, shapes, on: instrument).contains(self)
    }
}

extension FinishTheScaleQuestion {
    func isIn(_ scales: ScaleSet, _ shapes: ScaleShapes) -> Bool {
        scales.contains(scale) && ScaleShape.drawable(scale, shapes, on: neck).contains(shape)
            && missing.allSatisfy(notes.contains)
    }
}

extension NumbersQuestion {
    func within(_ numbers: NumberSet, keys: NumberKeys, asks: NumbersAsk) -> NumbersQuestion? {
        guard numbers.numerals.contains(numeral), keys.tonics.contains(key), asks.ways.contains(asksFor) else {
            return nil
        }
        return NumbersQuestion(key: key, numeral: numeral, asksFor: asksFor, numbers: numbers)
    }
}

extension FillQuestion {
    /// A common progression comes back while the common ones are asked, or where it's one the chips could make;
    /// one made from chips while they still could. With nothing hidden there'd be nothing to get right, so it
    /// waits.
    func within(_ chords: FillChords, hide: Hide,
                using generator: inout some RandomNumberGenerator) -> FillQuestion? {
        guard hide != .listenOnly else { return nil }
        let common = QuizProgressions.common.first { $0.steps == steps }
        guard chords == .common ? common != nil : QuizProgressions.isFour(steps, from: chords.chips) else {
            return nil
        }
        return FillQuestion(steps: steps, tonic: tonic, isMinor: isMinor, template: common?.id, chips: chords,
                            hidden: QuizProgressions.hidden(count: steps.count, hide: hide, keeping: hidden,
                                                            using: &generator))
    }

    /// The same progression in the same key, the places hidden in one all hidden in the other: filling three
    /// gaps fills the one that was missed, and filling another doesn't.
    func asksTheSame(as other: FillQuestion) -> Bool {
        let mine = Set(hidden), theirs = Set(other.hidden)
        return (steps, tonic, isMinor) == (other.steps, other.tonic, other.isMinor)
            && (mine.isSubset(of: theirs) || theirs.isSubset(of: mine))
    }
}
