import SwiftUI

/// Triads' settings and Stay in position's (ADR 0434 D1, D3). A bass has one set of three strings, so neither asks it which.
extension QuizSettingsSheet {
    private var strings: [TriadStrings] { TriadStrings.on(neck) }

    @ViewBuilder var triads: some View {
        let picked = settings.triadStrings
        heading(QuizCopy.askForHeading)
        segments(TriadsAsk.allCases, chosen: settings.triadsAsk, words: QuizCopy.segment) { $0.triadsAsk = $1 }
        heading(QuizCopy.chordsHeading)
        list(TriadKinds.allCases, chosen: settings.triadKinds, label: QuizCopy.label) { $0.triadKinds = $1 }
        if strings.count > 1 {
            heading(QuizCopy.stringsTitle)
            QuizPickChips(options: strings.map { set in
                              .init(value: set, text: set.label, spoken: QuizCopy.spoken(set, on: neck),
                                    staysOn: picked.contains(set) && picked.sets.count == 1)
                          },
                          picked: Set(picked.sets), whyItStays: "The last strings picked stay on.",
                          identifier: { UITestHooks.quizStringsPick($0.rawValue) }, flip: { set in
                              if let next = picked.flipping(set) { update { $0.triadStrings = next } }
                          })
        }
    }

    @ViewBuilder var stayInPosition: some View {
        let onStrings = StayInPositionQuestion.strings(settings.stayStrings, on: neck)
        heading(QuizCopy.chordsHeading)
        list(FillChords.allCases, chosen: settings.stayChords, label: QuizCopy.label) { $0.stayChords = $1 }
        heading(QuizCopy.keysHeading)
        segments(NumberKeys.allCases, chosen: settings.stayKeys, words: QuizCopy.segment) { $0.stayKeys = $1 }
        if strings.count > 1 {
            heading(QuizCopy.stringsTitle)
            QuizSegments(options: strings.map { set in
                             .init(value: set, text: set.label, spoken: QuizCopy.spoken(set, on: neck))
                         }, selection: onStrings, identifier: { UITestHooks.quizStringsPick($0.rawValue) },
                         choose: { set in update { $0.stayStrings = set } })
        }
        heading(QuizCopy.whereHeading)
        QuizSegments(options: [.init(value: false, text: QuizCopy.anywhere),
                               .init(value: true, text: QuizCopy.oneSpot)],
                     selection: settings.stayFrom != nil, identifier: { UITestHooks.quizSpot($0 ? "one" : "any") },
                     choose: { isOne in
                         update { $0.stayFrom = isOne ? $0.stayFrom ?? StayInPositionQuestion.firstSpot : nil }
                     })
        if let from = settings.stayFrom {
            let frets = StayInPositionQuestion.frets(from: from, on: onStrings)
            let spots = StayInPositionQuestion.spots(on: onStrings)
            QuizSheetGroup {
                QuizStepperRow(title: QuizCopy.fromFret, value: frets.lowerBound,
                               canLower: frets.lowerBound > spots.lowerBound,
                               canRaise: frets.lowerBound < spots.upperBound) { step in
                    update { $0.stayFrom = frets.lowerBound + step }
                }
            }
            .padding(.top, 2)
            note(QuizCopy.spotLine(frets))
        }
    }
}
