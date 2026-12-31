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
            question.isIn(settings.triadKinds, asks: settings.triadsAsk, strings: settings.triadStrings) ? self : nil
        case .stayInPosition(let question):
            question.isIn(settings.stayChords, keys: settings.stayKeys, strings: settings.stayStrings,
                          from: settings.stayFrom) ? self : nil
        case .hearTheGap(let question):
            question.within(settings.gapIntervals, plays: settings.gapPlays).map(QuizQuestion.hearTheGap)
        case .chordTones(let question):
            settings.chordToneKinds.contains(question.quality) ? self : nil
        case .chordTonesByEar(let question):
            settings.chordTonesByEarKinds.contains(question.quality) ? self : nil
        case .whichChord(let question):
            question.within(settings.whichChordKinds, plays: settings.whichChordPlays).map(QuizQuestion.whichChord)
        case .whichScale(let question):
            question.within(settings.whichScales).map(QuizQuestion.whichScale)
        case .makeTheMode(let question):
            question.isIn(settings.modesToMake, from: settings.modeStart, settings.modeShapes) ? self : nil
        case .finishTheScale(let question):
            question.isIn(settings.scalesToFinish, settings.finishShapes) ? self : nil
        case .chordsInTheScale(let question):
            question.within(settings.scaleChordNumbers, asks: settings.scaleChordsAsk, settings.scaleChordShapes)
                .map(QuizQuestion.chordsInTheScale)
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
    func isTheSame(as other: QuizQuestion) -> Bool { // swiftlint:disable:this cyclomatic_complexity
        switch (self, other) {
        case (.nameTheNote(let mine), .nameTheNote(let theirs)):
            (mine.spot, mine.instrument) == (theirs.spot, theirs.instrument)
        case (.findTheNote(let mine), .findTheNote(let theirs)): mine.asksTheSame(as: theirs)
        case (.twoNotes(let mine), .twoNotes(let theirs)): mine.asksTheSame(as: theirs)
        case (.hearTheGap(let mine), .hearTheGap(let theirs)):
            (mine.interval, mine.direction, mine.first) == (theirs.interval, theirs.direction, theirs.first)
        case (.whichChord(let mine), .whichChord(let theirs)):
            (mine.root, mine.quality) == (theirs.root, theirs.quality)
        case (.whichScale(let mine), .whichScale(let theirs)):
            (mine.root, mine.scale) == (theirs.root, theirs.scale)
        case (.chordsInTheScale(let mine), .chordsInTheScale(let theirs)):
            (mine.place, mine.asksFor, mine.instrument) == (theirs.place, theirs.asksFor, theirs.instrument)
        case (.fillTheGaps(let mine), .fillTheGaps(let theirs)): mine.asksTheSame(as: theirs)
        case (.whichProgression(let mine), .whichProgression(let theirs)):
            (mine.steps, mine.key) == (theirs.steps, theirs.key)
        case (.numbersInAKey(let mine), .numbersInAKey(let theirs)):
            mine.asksFor == theirs.asksFor && isAboutTheSameNumber(as: other)
        default: self == other
        }
    }

    /// The two that ask about a number in a key: the same number in the same one.
    private func isAboutTheSameNumber(as other: QuizQuestion) -> Bool {
        switch (self, other) {
        case (.chordsInTheScale(let mine), .chordsInTheScale(let theirs)):
            (mine.key, mine.numeral) == (theirs.key, theirs.numeral)
        case (.numbersInAKey(let mine), .numbersInAKey(let theirs)):
            (mine.key, mine.numeral) == (theirs.key, theirs.numeral)
        default: false
        }
    }

    /// How like `last` it is to come straight after it, which a round keeps as low as it can: 2 for the very same
    /// question, which for a scale to finish is its shape whatever's missing, and 1 for one about the same thing.
    ///
    /// What a puzzle's about is what it says: the note to find, the chord, the mode to make, the scale to finish, the
    /// progression to fill, the number in its key. In Hear the gap, Which chord?, Which scale? and Which progression?
    /// that's the answer, so keeping it from coming twice running would give the next one away. There it's where it
    /// starts (`startsWhere`).
    func likeness(to last: QuizQuestion) -> Int {
        if isTheSame(as: last) { return 2 }
        switch (self, last) {
        case (.findTheNote(let mine), .findTheNote(let theirs)):
            return mine.pitchClass == theirs.pitchClass ? 1 : 0
        case (.triads(let mine), .triads(let theirs)):
            return mine.isTheSameTriad(as: theirs) ? 1 : 0
        case (.stayInPosition(let mine), .stayInPosition(let theirs)):
            return mine.steps == theirs.steps ? 1 : 0
        case (.chordTones(let mine), .chordTones(let theirs)),
             (.chordTonesByEar(let mine), .chordTonesByEar(let theirs)):
            return (mine.root, mine.quality) == (theirs.root, theirs.quality) ? 1 : 0
        case (.makeTheMode(let mine), .makeTheMode(let theirs)):
            return mine.mode == theirs.mode ? 1 : 0
        case (.finishTheScale(let mine), .finishTheScale(let theirs)):
            return mine.shape == theirs.shape ? 2 : (mine.scale == theirs.scale ? 1 : 0)
        case (.chordsInTheScale, .chordsInTheScale), (.numbersInAKey, .numbersInAKey):
            return isAboutTheSameNumber(as: last) ? 1 : 0
        case (.fillTheGaps(let mine), .fillTheGaps(let theirs)):
            return mine.steps == theirs.steps ? 1 : 0
        default:
            return startsWhere(last) ? 1 : 0
        }
    }

    /// Whether what's heard starts on the note, or in the key, that `last` did. The very same question is kept from
    /// coming twice running, so the same start again would say the answer has changed.
    private func startsWhere(_ last: QuizQuestion) -> Bool {
        switch (self, last) {
        case (.hearTheGap(let mine), .hearTheGap(let theirs)): mine.first == theirs.first
        case (.whichChord(let mine), .whichChord(let theirs)): mine.root == theirs.root
        case (.whichScale(let mine), .whichScale(let theirs)): mine.root == theirs.root
        case (.whichProgression(let mine), .whichProgression(let theirs)): mine.tonic == theirs.tonic
        default: false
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
    /// One string's comes back where the options ask the note on that string, which may be an octave along it. It's asked
    /// by the name it was missed by while the options mix the two, and the player's own way once they don't.
    func within(_ options: NoteOptions) -> FindTheNoteQuestion? {
        guard options.asksFor != (isEveryPlace ? .oneString : .everyPlace) else { return nil }
        let asked = options.askedPlaces(on: neck).filter { neck.midi($0).map { $0 % 12 } == pitchClass }
        let spelling = options.asksByBothNames ? spelling : nil
        guard let spot else {
            return asked.isEmpty ? nil
                : FindTheNoteQuestion(pitchClass: pitchClass, spot: nil, options: options, instrument: instrument,
                                      spelling: spelling)
        }
        let onTheString = asked.filter { $0.string == spot.string }
        guard let place = onTheString.contains(spot) ? spot : onTheString.first else { return nil }
        return FindTheNoteQuestion(pitchClass: pitchClass, spot: place, options: options, instrument: instrument,
                                   spelling: spelling)
    }

    /// The same note on the same string. Asked by both of its names it's two questions (ADR 0433 D4), since finding C♯
    /// doesn't say you know D♭; asked the player's own way, it's the same as either.
    func asksTheSame(as other: FindTheNoteQuestion) -> Bool {
        (pitchClass, spot?.string, instrument) == (other.pitchClass, other.spot?.string, other.instrument)
            && (spelling == nil || other.spelling == nil || spelling == other.spelling)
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

extension TriadQuestion {
    /// Whether these settings would ask it.
    func isIn(_ kinds: TriadKinds, asks: TriadsAsk, strings picked: TriadStringSets) -> Bool {
        (kinds == .majorAndMinor || !isMinor) && asks.ways.contains(asksFor) && picked.on(neck).contains(strings)
    }
}

extension GapQuestion {
    func within(_ intervals: IntervalSet, plays: GapPlays) -> GapQuestion? {
        guard intervals.semitones.contains(interval), plays.directions.contains(direction) else { return nil }
        return GapQuestion(interval: interval, direction: direction, first: first,
                           choices: Self.choices(from: intervals))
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
    func isIn(_ modes: ScaleSet, from start: ModeStart = .nearest, _ shapes: ScaleShapes) -> Bool {
        modes.contains(mode) && Self.questions(mode, from: start, shapes, on: instrument).contains(self)
    }
}

extension FinishTheScaleQuestion {
    func isIn(_ scales: ScaleSet, _ shapes: ScaleShapes) -> Bool {
        scales.contains(scale) && ScaleShape.drawable(scale, shapes, on: neck).contains(shape)
            && missing.allSatisfy(notes.contains)
    }
}

extension ChordInScaleQuestion {
    /// Asked for a number, it's offered among the numbers picked now.
    func within(_ numbers: NumberSet, asks: ScaleChordAsks, _ shapes: ScaleShapes) -> ChordInScaleQuestion? {
        guard numbers.numerals.contains(numeral), asks.contains(asksFor),
              Self.places(shapes, on: instrument).contains(place) else { return nil }
        return ChordInScaleQuestion(place, asksFor: asksFor, numbers: numbers, instrument: instrument)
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
