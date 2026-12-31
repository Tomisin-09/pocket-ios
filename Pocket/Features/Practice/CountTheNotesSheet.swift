import SwiftData
import SwiftUI

/// **Count the notes** (ADR 0225), on a sheet of its own since ADR 0374, opened from the Transcribe card's
/// *Count the notes* or *Count again*. Tap once for each note you hear while the loop plays, one row of dots
/// per pass, and **Save** the pass you trust. Naming starts from the saved piece, on the card (ADR 0234 D1),
/// never from a pass.
///
/// Its parts are the section it was: the count, the pass rows, the beats, the long-pass tip, Clear and Undo
/// clear. What the sheet adds (0374 D4): **Cancel** and **Save** in the bar, the loop's ▶ with the tempo's −
/// and + beside *Show beats*, and the pad pinned at the bottom, so a scroll never starts on it. The pad
/// reaches up to where the thumbs are when the phone is held in two hands: the bottom 36% of the sheet. ▶ is
/// the screen's own transport (`LoopTransport`, 0234 D2) and the tempo the screen's player, so they can't
/// drift apart. The key stays on the screen: a count is the same in any key.
///
/// **Cancel**, or a swipe, closes it and keeps the passes: they're the visit's scratch paper (0225 D2), owned
/// by the screen's `CountTheNotesModel`, so they're there when it opens again (0374 D5). **Save** keeps the
/// pass as the loop's piece, and an earlier piece as an earlier version (ADR 0233), then `onSaved` stops the
/// loop and closes the sheet.
///
/// **Counting a new part** (ADR 0376 D3, the model's `part`): titled *Count the new part*, it plays only what the
/// loop has grown by with a lead-in, which each row shades and a line under the rows explains. Save adds the
/// pass to the piece (D4), and with no pass to save **No new notes** says the part added nothing (D5).
///
/// It serves the planner's `ear.transcribe` (ADR 0139) the way a player actually learns a lick: count it,
/// then work out what the notes are. It stays on the ear side of ADR 0070 because the player asks and the
/// player answers. There is no detected count to check against, no suggested name, no score, and nothing
/// charted over days (ADR 0094 T2/T3, 0104 E6). **There's no waveform here, on purpose** (0104 E2): you count
/// what you hear, not the peaks you can see.
struct CountTheNotesSheet: View {
    let model: CountTheNotesModel
    let player: ContinuousLoopPlayer
    /// Starts or stops the loop the way Active listening's big button does (`LoopTransport`): an armed take
    /// starts with it and a take in progress finishes first.
    let togglePlay: () -> Void
    /// The pass is saved: the host stops the loop and closes the sheet (0374 D5).
    let onSaved: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var saveFailed = false
    /// What VoiceOver hears once the sheet has gone, set as Save or *No new notes* starts, so a retry after a
    /// failed save still says the right thing.
    @State private var announcement = ""
    /// The sheet's height, which the pad takes its share of (0374 D4).
    @State private var sheetHeight: CGFloat = 0
    @AppStorage(AppSettings.Key.countShowsBeats) private var showsBeats = AppSettings.countShowsBeatsDefault

    /// Beats show only when the switch is on **and** the song has a grid to draw.
    private var beatsOn: Bool { showsBeats && model.grid != nil }

    private var isChords: Bool { model.loop.loopType == .chords }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(subtitle)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    controls
                    readout
                    PassRowsView(model: model, player: player, showsBeats: beatsOn)
                    if let part = model.part {
                        Text(TranscribeCard.newPartLead(part.side))
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("count.newPartLead")
                    }
                    if beatsOn {
                        beatsFooter
                    }
                    if model.livePassID == nil, let pass = model.targetPass, TapTally.isLongPass(pass.count) {
                        longPassTip
                    }
                    actions
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollsPastItsButtons()
            // Pinned where the thumbs are, out of the scroll: a swipe that starts on it counts (0374 D4).
            .safeAreaInset(edge: .bottom) {
                TapPad(words: padWords, isLive: player.isPlaying, flashToken: model.flashToken,
                       nudgeToken: model.nudgeToken, height: Self.padHeight(sheet: sheetHeight)) {
                    model.tap(clock: player.loopClock())
                }
                // Capped, as Practice Settings' pinned staircase is: at the largest sizes its words grew the
                // pad to half a small phone's height, over ▶ and the tempo. They still wrap at this size.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.background)
            }
            .navigationTitle(model.part == nil ? "Count the notes" : "Count the new part")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityHint("Closes the count. Your passes stay until you leave Active listening")
                        .accessibilityIdentifier("count.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(model.targetPass == nil)
                        .accessibilityHint(model.part == nil
                                           ? "Saves this pass on the loop, keeping any piece already there as an "
                                             + "earlier version. The Journal lists it under Pieces."
                                           : "Adds this pass's notes to the piece, keeping the piece as it was as "
                                             + "an earlier version.")
                        .accessibilityIdentifier("count.save")
                }
            }
        }
        // The whole sheet, bar included: the pad's height doesn't feed back into it.
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { sheetHeight = $0 }
        .presentationDetents([.large])
        .saveFailedAlert(isPresented: $saveFailed) {
            if modelContext.saveOrLog() { saved(announcement) } else { saveFailed = true }
        }
    }

    /// The pad's height (0374 D4, from Tomisin's phone pass): its top edge 36% of the way up the sheet, where the
    /// thumbs reach holding the phone in two hands, less the 8 points under it. Never under the pad's least
    /// height, which it has before the sheet is measured; its words can still make it taller.
    static func padHeight(sheet: CGFloat) -> CGFloat {
        max(TapPad.leastHeight, sheet * 0.36 - 8)
    }

    /// *Verse riff · tap once for every note you hear*, or the second half alone for a loop with no name.
    /// Counting a new part, *…in the part you added* (ADR 0376 D3).
    private var subtitle: String {
        let ask = model.part == nil ? "tap once for every \(isChords ? "chord" : "note") you hear"
            : TranscribeCard.newPartAsk(chords: isChords)
        let name = model.loop.name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? ask.prefix(1).uppercased() + ask.dropFirst() : "\(name) · \(ask)"
    }

    /// The pad's words: a new part's say why a tap in the lead-in didn't count (ADR 0376 D3).
    private var padWords: TapPad.Words {
        guard let part = model.part else { return .count }
        return .newPart(part.side, noun: isChords ? "chord" : "note", inLead: model.nudgedInLead)
    }

    // MARK: - Play, tempo, beats

    /// ▶, the tempo's − and +, and *Show beats* on one line while they fit, as Watch's row has them, and *Show
    /// beats* under them when they don't (a small phone, large text).
    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                playButton
                tempo
                Spacer(minLength: 0)
                beatsToggle
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    playButton
                    tempo
                }
                beatsToggle
            }
        }
    }

    private var playButton: some View {
        LoopPlayButton(isOn: player.isPlaying, isLoading: player.isLoading, isDisabled: player.isUnavailable,
                       label: player.isPlaying ? "Stop the loop" : "Play the loop", diameter: 52,
                       action: togglePlay)
            .accessibilityIdentifier("count.playLoop")
    }

    private var tempo: some View {
        LoopTempoControl(player: player, buttonSize: 28, spacing: 6, valueWidth: 56)
            .fixedSize()
    }

    @ViewBuilder private var beatsToggle: some View {
        if model.grid != nil {
            Toggle("Show beats", isOn: $showsBeats)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize()
                .tint(PocketColor.practice)
        }
    }

    // MARK: - Readout

    private var readout: some View {
        HStack(alignment: .lastTextBaseline, spacing: 8) {
            Text(countText)
                .font(.futura(size: 44))
                .monospacedDigit()
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityIdentifier("count.readout")
            Text(countCaption)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var countText: String {
        if model.livePassID != nil { return "\(model.liveCount)" }
        return model.targetPass.map { "\($0.count)" } ?? "–"
    }

    private var countCaption: String {
        if model.livePassID != nil { return "this pass" }
        return model.targetPass.map { "pass \($0.id)" } ?? "no passes yet"
    }

    // MARK: - Beats

    /// The per-beat split of the pass in hand, and the honest caption: the lines are only as good as the
    /// grid, and the grid can be corrected (ADR 0154).
    private var beatsFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let pass = model.targetPass, let split = model.grid?.perBeat(pass.taps.map(\.seconds)),
               split.count > 1 {
                Text("Pass \(pass.id) by beat: " + split.map(String.init).joined(separator: " · "))
                    .font(.futura(.footnote))
                    .monospacedDigit()
                    .foregroundStyle(PocketColor.textPrimary)
            }
            Text("Beats come from the song's tempo and its 1. If the lines don't sit on the beat, the grid "
                + "needs correcting.")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - A long pass

    /// A long pass is a lot to name, and a lot to hold in the ear (0227, after the device check). Said
    /// once the loop stops, never while the player is still tapping it out.
    private var longPassTip: some View {
        let noun = isChords ? "chords" : "notes"
        return Text("Loops of around \(TapTally.comfortableNotes) \(noun) are easier to transcribe. For a pass "
                    + "this long, try a shorter loop.")
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("count.longPassTip")
    }

    // MARK: - Clear, and which pass Save keeps

    private var actions: some View {
        HStack(spacing: 10) {
            if model.cleared != nil {
                Button("Undo clear") { model.undoClear() }
                    .foregroundStyle(PocketColor.textSecondary)
            } else {
                Button("Clear") { model.clear() }
                    .foregroundStyle(PocketColor.textSecondary)
                    .disabled(model.passes.passes.isEmpty)
            }
            Spacer(minLength: 0)
            // Save is up in the bar, away from the rows, so the pass it keeps is said here (0374 D4).
            if let keeps = TranscribeCard.saveKeeps(pass: model.targetPass?.id) {
                Text(keeps)
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityIdentifier("count.saveKeeps")
            } else if model.part != nil, !player.isPlaying {
                // A longer loop may have added only a ringing tail (ADR 0376 D5).
                Button("No new notes", action: saveNothingNew)
                    .foregroundStyle(PocketColor.practice)
                    .accessibilityHint("Tells the card the part you added has nothing to count")
                    .accessibilityIdentifier("count.noNewNotes")
            }
        }
        .buttonStyle(.borderlessInSheet)
        .font(.futura(.subheadline))
    }

    // MARK: - Saving

    /// Put the pass on the loop (`CountTheNotesModel.save`), then hand over to the host. A failed save stays
    /// open with *Try again* (ADR 0318): the pass is on the loop either way, so the retry saves the context.
    private func save() {
        if let part = model.part {
            let added = model.targetPass?.taps.filter { part.counts($0.seconds) }.count ?? 0
            announcement = TranscribeCard.added(count: added, chords: isChords)
        } else {
            announcement = TranscribeCard.saved(count: model.targetPass?.count ?? 0, chords: isChords)
        }
        if model.save(context: modelContext) { saved(announcement) } else { saveFailed = true }
    }

    /// *No new notes* (ADR 0376 D5): the piece covers the part, and the sheet closes as Save closes it.
    private func saveNothingNew() {
        announcement = TranscribeCard.added(count: 0, chords: isChords)
        if model.saveNothingNew(context: modelContext) { saved(announcement) } else { saveFailed = true }
    }

    /// The mockup's toast, for VoiceOver (0374 D5): the card behind the sheet is the confirmation on screen.
    /// Said once the sheet has gone, so the move back to the screen doesn't talk over it.
    private func saved(_ words: String) {
        onSaved()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
