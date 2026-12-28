import SwiftUI

// **Into it** (ADR 0227 D5, amended by ADR 0230): how the note being named was reached. From the tap
// before, when the two were heard as two notes; or from a start inside this note, a **lead-in**, when they
// were heard as one: a grace note hammered, pulled or slid from another fret, or a slide in from nowhere,
// for one note or a shape moving as one (a double-stop slid into place). In a chord a hammer-on or
// pull-off moves one note and the rest are held (ADR 0252 D1); *Another string too?* gives one more its own start
// (ADR 0420 D1), and *The whole chord moved?* moves them all.
// All four ways in are always shown, so a pull-off is there to be seen before a note goes down to one; after
// a bent note a fifth, Release, lets the bend down on this tap (ADR 0296). Split out for file length.
extension NeckNoteEditor {

    /// *Into it* and its ⓘ on a line of their own, the four ways in under them at full width: with the ⓘ
    /// beside them they no longer fit one row on the smallest phone.
    var intoControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 2) {
                rowTitle("Into it")
                InfoPopoverButton(subject: "Into it", info: voice.intoInfo)
                    .padding(.vertical, -8)
            }
            // Draw your own has no release join to offer, so it doesn't show one (ADR 0336 D6).
            let options = IntoChoice.offered(into: marked, of: labels)
                .filter { $0 != .release || parts.releaseJoins }
                .map(intoOption)
            // Five don't fit one row on the smallest phone or at the larger text sizes: Release goes under
            // the four, which stay one row as they always were.
            ViewThatFits(in: .horizontal) {
                MarkSegments(options: options)
                VStack(alignment: .leading, spacing: 6) {
                    MarkSegments(options: Array(options.prefix(4)))
                    if options.count > 4 { MarkSegments(options: Array(options.dropFirst(4))) }
                }
            }
            intoLine
        }
    }

    private func intoOption(_ choice: IntoChoice) -> MarkSegments.Option {
        let route = NeckJoin.route(choice, into: marked, of: labels)
        return MarkSegments.Option(title: choice.title, isOn: isLit(choice), isEnabled: offers(route)) {
            apply(NeckEditing.choose(choice, labels: labels, cursor: cursor))
        }
    }

    /// Whether a way in can be taken here: not where it can't be played, and in Draw your own, never a start
    /// inside the note or a release join, which a drill note has no room for (ADR 0336 D1, D5, D6).
    private func offers(_ route: NeckJoin.Route) -> Bool {
        switch route {
        case .unavailable: return false
        case .inside: return parts.leadIns
        case .release: return parts.releaseJoins
        case .clear, .fromBefore: return true
        }
    }

    /// The choice the note holds, or while the neck waits for a start, the one being started.
    private func isLit(_ choice: IntoChoice) -> Bool {
        if let awaitingStart { return choice == awaitingStart.choice }
        return NeckJoin.holds(choice, into: marked, of: labels)
    }

    // MARK: - The line under it

    @ViewBuilder private var intoLine: some View {
        if let request = awaitingStart, let notes = labels[marked]?.frettedNotes, !notes.isEmpty {
            hint(leadInWords.prompt(request, notes))
            HStack(spacing: 18) {
                if request.join == .slide {
                    link("From below") { apply(NeckEditing.slideIn(from: .below, labels: labels, cursor: cursor)) }
                    link("From above") { apply(NeckEditing.slideIn(from: .above, labels: labels, cursor: cursor)) }
                }
                link("Cancel") { awaitingStart = nil }
            }
        } else {
            if let line = intoText { hint(line) }
            let offers = intoOffers
            if !offers.isEmpty {
                // Side by side where they fit, a third under the first two; one under the other at the larger
                // text sizes.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 18) { offerLinks(offers) }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 18) { offerLinks(Array(offers.prefix(2))) }
                        offerLinks(Array(offers.dropFirst(2)))
                    }
                    VStack(alignment: .leading, spacing: 4) { offerLinks(offers) }
                }
            }
        }
    }

    private func offerLinks(_ offers: [Offer]) -> some View {
        ForEach(offers.indices, id: \.self) { index in
            link(offers[index].title, action: offers[index].action)
        }
    }

    /// What the note holds, or why it can't be joined to the tap before, naming that tap. `nil` when a
    /// join could go here and none has.
    private var intoText: String? {
        if labels[marked]?.isMuted == true { return "A muted note has no way in." }
        guard let notes = labels[marked]?.frettedNotes, !notes.isEmpty else {
            // Release places the note itself (ADR 0296 D3), so it's the other way to start one here.
            return parts.releaseJoins && NeckJoin.canRelease(into: marked, of: labels)
                ? "Place the note first, or choose Release if note \(marked)’s bend comes down here."
                : "Place the note first."
        }
        if let line = leadInWords.line(notes) { return line }
        // The tap before, as its chip numbers it, and the notes it had on these strings: a chord can ring on while
        // one of them is hammered (ADR 0420 D2).
        let before = "Note \(marked)"
        let notesBefore = marked > 0 ? labels[marked - 1]?.frettedNotes ?? [] : []
        let placedBefore = fretText(notesBefore.filter { source in notes.contains { $0.string == source.string } })
        if case .fretted(_, _, .release?) = labels[marked], NeckJoin.releases(into: marked, of: labels) {
            return "Let down from \(before.lowercased()) (\(placedBefore)), \(voice.asTwoNotes)."
        }
        if NeckJoin.symbol(into: marked, of: labels) != nil {
            return "From \(before.lowercased()) (\(placedBefore)), \(voice.asTwoNotes)."
        }
        guard let blocker = NeckJoin.blocker(into: marked, of: labels) else { return nil }
        let reason: String
        switch blocker {
        case .notPlaced: return "Place the note first."
        case .muted: return "A muted note has no way in."
        case .first: reason = "The first note has nothing before it."
        case .previousUnnamed: reason = "\(before) \(voice.emptyBefore)."
        case .previousMuted: reason = "\(before) is muted, so there’s no fret to come from."
        case .previousByEar: reason = "\(before) was named by ear, so it isn’t on the neck."
        case .previousSlidOff: reason = "\(before) slides off, so there’s no fret to come from."
        case .otherStrings:
            reason = notes.count > 1 ? "\(before) isn’t on the same strings."
                : "\(before) (\(fretText(notesBefore))) is on another string."
        case .someStill:
            // *Take G9 out* is the link under it.
            return "\(fretText(stillRinging)) \(stillRinging.count == 1 ? "hasn’t" : "haven’t") moved from "
                + "\(before.lowercased()). Still ringing?"
        case .sameFret:
            // Bent, it may be this note's bend coming down (ADR 0296 D2), where a release join can be written.
            if parts.releaseJoins, NeckJoin.canRelease(into: marked, of: labels) {
                return "\(before) (\(placedBefore)) is on the same fret. If its bend comes down here, choose Release."
            }
            reason = "\(before) (\(placedBefore)) is on the same fret."
        case .mixedDirections: reason = "The notes don’t all move the same way from \(before.lowercased())."
        }
        // On the first note of a pair, the join belongs to the second; say so rather than offer a start here.
        if marked + 1 < labels.count, NeckJoin.direction(into: marked + 1, of: labels) != nil {
            return reason + " A hammer-on or slide into note \(marked + 2) goes on that note."
        }
        return reason + (notes.count == 1 ? voice.startedElsewhere : voice.shapeStartedElsewhere)
    }

    typealias Offer = (title: String, action: () -> Void)

    /// Where to tap and where it started, in the strings' own names (`LeadInWords`).
    private var leadInWords: LeadInWords { LeadInWords(openMidi: tuning.openMidi, asOneNote: voice.asOneNote) }

    /// The notes of a chord that are where the tap before had them, while the rest moved.
    private var stillRinging: [FrettedNote] { NeckEditing.stillRinging(labels: labels, cursor: cursor) }

    /// What to do from here: move a lead-in's start, and in a chord hammered or pulled, give one more string
    /// its own (0420 D1), or say the whole chord moved (0252 D2); take out what was only ringing on (0420 D2); or
    /// say a join from the tap before was really heard as one note.
    private var intoOffers: [Offer] {
        guard parts.leadIns, case .fretted(let notes, _, let into) = labels[marked], !notes.isEmpty else { return [] }
        if let change = LeadInRequest.change(notes) {
            var offers: [Offer] = [("Change where it started", { awaitingStart = change })]
            if let another = LeadInRequest.anotherString(of: notes) {
                offers.append(("Another string too?", { awaitingStart = another }))
            }
            if NeckJoin.movedAsOne(notes) != nil {
                offers.append(("The whole chord moved?", {
                    apply(NeckEditing.moveTogether(labels: labels, cursor: cursor))
                }))
            }
            return offers
        }
        if !stillRinging.isEmpty {
            return [(stillRinging.count == 1 ? "Take \(fretText(stillRinging)) out" : "Take them out", {
                apply(NeckEditing.takeOutStillRinging(labels: labels, cursor: cursor))
            })]
        }
        // A release heard as one note is the bend's own Release and one tap fewer: taking a note out (ADR
        // 0231), not a way into this one (ADR 0296 D1).
        guard let into, into != .release, NeckJoin.symbol(into: marked, of: labels) != nil else { return [] }
        let request = LeadInRequest.inside(into, NeckJoin.direction(into: marked, of: labels))
        // Slid, a shape moves as one; hammered or pulled, its strings are told one at a time (ADR 0420 D1).
        let title = notes.count == 1 ? voice.oneNoteOffer
            : into == .slide ? "Moved into place as one?" : voice.shapeOffer
        return [(title, { awaitingStart = request })]
    }
}
