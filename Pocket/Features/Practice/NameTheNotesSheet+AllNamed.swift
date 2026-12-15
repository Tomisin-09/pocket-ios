import SwiftUI

// **All named** (ADR 0373 D5–D8): the moment the last unnamed note goes, the strip says so. The caption turns
// green with a ✓, *Done* fills in, Repeat rests, and a banner offers one thing to do next. It says what you
// did, never whether it's right (ADR 0070). The words are `AllNamed`'s. Split out for file length.
extension NameTheNotesSheet {

    var isAllNamed: Bool { AllNamed.isAllNamed(labels) }

    /// The line beside *Note 5 of 11*: *3 to name*, or ✓ *All 11 named*, green and bold, with what isn't on
    /// the neck after it on a lick (D7).
    var namedCaption: some View {
        let caption = AllNamed.caption(labels, chords: loopType == .chords)
        let text: Text
        if caption.isAllNamed {
            let named = Text("\(Image(systemName: "checkmark.circle.fill")) \(Text(caption.lead).bold())")
                .foregroundStyle(PocketColor.confirmText)
            let rest = caption.rest.map { Text(" · \($0)").foregroundStyle(PocketColor.textSecondary) } ?? Text("")
            text = Text("\(named)\(rest)")
        } else {
            text = Text(caption.lead).foregroundStyle(PocketColor.textSecondary)
        }
        return text
            .font(.futura(.caption))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(caption.text)
            .accessibilityIdentifier("naming.caption")
    }

    /// *Done*, filled in while every note is named (D5, D7), plain otherwise. Filled as the app's buttons are,
    /// here and on the banner: `practiceCTA` with `background` ink (4.60 : 1 light, 8.79 : 1 dark), where a
    /// prominent button's own white on `practice` is 2.88 : 1 in dark.
    @ViewBuilder var doneButton: some View {
        if isAllNamed {
            Button { keep() } label: {
                Text("Done").fontWeight(.semibold).foregroundStyle(PocketColor.background)
            }
            .buttonStyle(.borderedProminent)
            .tint(PocketColor.practiceCTA)
        } else {
            Button("Done") { keep() }.fontWeight(.semibold)
        }
    }

    // MARK: - The moment

    /// Every change to the answers, read as a change (`AllNamed.change`): the last name going in is the
    /// moment, once (D5), and a note unnamed again takes it back (D8).
    func namesChanged(from before: [PieceLabel?], to after: [PieceLabel?]) {
        switch AllNamed.change(from: before, to: after) {
        case .named:
            showsAllNamed = true
            repeatCue.rest()
            haptic(.success)
            AccessibilityNotification.Announcement("All \(after.count) named").post()
        case .unnamedAgain:
            showsAllNamed = false
        case .none:
            break
        }
    }

    // MARK: - The banner

    /// What the banner's button does (D6): Watch, where it can open on these names and the host has it, or
    /// the strip's ▶. In another key nothing is kept, so there is nothing to watch (ADR 0305 D5).
    var allNamedOffer: AllNamed.Offer {
        let canWatch = onWatch != nil
            && PieceNeck.canWatch(hasFrettedLabels: labels.contains { $0?.isOnTheNeck == true },
                                  audioResolves: LoopModeAccess.Facts(loop).audioResolves)
        return AllNamed.offer(canWatch: canWatch, shifted: request.shifted != nil)
    }

    /// Under the caption from the moment every note is named (D5) until one is unnamed again (D8): the ✓, *All
    /// 11 named*, a line on what the neck will show, and one button.
    @ViewBuilder var allNamedBanner: some View {
        if showsAllNamed && isAllNamed {
            let offer = allNamedOffer
            let line = AllNamed.line(labels, chords: loopType == .chords, offer: offer,
                                     notKept: request.shifted?.namesNotKept)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(PocketColor.confirmText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("All \(labels.count) named")
                            .font(.futura(.subheadline, weight: .bold))
                        if let line {
                            Text(line)
                                .font(.futura(.footnote))
                        }
                    }
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
                bannerButton(offer)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.confirmWash))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("naming.allNamed")
        }
    }

    /// *Watch it on the neck*, which keeps the names as *Done* does and then opens Watch on this piece; or
    /// *Play it through*, the loop with each chip ringed as it's heard, *Stop* while it plays.
    private func bannerButton(_ offer: AllNamed.Offer) -> some View {
        let unavailable = offer == .playThrough && player.isUnavailable
        let (title, symbol): (String, String) = switch offer {
        case .watch: ("Watch it on the neck", "eye")
        case .playThrough: player.isPlaying ? ("Stop", "stop.fill") : ("Play it through", "play.fill")
        }
        return Button {
            switch offer {
            case .watch: keep(thenWatch: true)
            case .playThrough: player.toggle()
            }
        } label: {
            Label(title, systemImage: symbol)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(unavailable ? AnyShapeStyle(.secondary) : AnyShapeStyle(PocketColor.background))
        }
        .buttonStyle(.borderedProminent)
        .tint(PocketColor.practiceCTA)
        .disabled(unavailable)
        .accessibilityIdentifier("naming.allNamed.action")
    }

    // MARK: - Keeping

    /// Keep the answers and close, as *Done*; then, for the banner, open Watch once the sheet has gone (D6).
    /// A failed save says so (ADR 0318), and its retry finishes the same way.
    func keep(thenWatch: Bool = false) {
        let result = NamingResult(taps: taps, openMidi: tuning.openMidi, tuningLabel: tuning.label)
        guard onDone(result) else {
            failed(thenWatch ? .doneThenWatch : .done)
            return
        }
        if thenWatch { onWatch?() }
        dismiss()
    }
}
