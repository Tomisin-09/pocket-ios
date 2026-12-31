import SwiftUI

/// The rhythm picked, on a card over the others (ADR 0431 D5): what it plays in a line, and drawn. **Yours** is a bar of
/// eighths to tap (D3), a strum the same bar standing still, and the rest two bars of dots. Under it, **Listen**, and the
/// rhythm with a groove it suits (D6).
///
/// The card stays one height whichever rhythm is on it, so the chips under it don't move from under a finger.
struct BandRhythmCard: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords
    let previews: BandPreviewPlayer
    let bpm: Int
    @Environment(\.bandTint) private var tint
    @Environment(\.dynamicTypeSize) private var typeSize

    private var loop: ChordLoop { chords.settings.loop }
    private var beats: Int { engine.timeSignature.beats }
    /// What's heard in this meter, which is On 1 for one that has no bar here.
    private var rhythm: ChordRhythm { loop.picked.heard(beatsPerBar: beats) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(rhythm.label)
                .font(.futura(.title2, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            asTallAs(ChordRhythm.shelves(for: loop.sound).flatMap(\.rhythms)) { Text($0.line) }
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            // Nothing drawn is taller than the player's own bar or an arpeggio's four lanes.
            asTallAs([.own, .upAndDown]) { drawn($0) }
                .padding(.vertical, 4)
            actions
                .frame(minHeight: 44)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(PocketColor.surfaceRow))
    }

    /// The rhythm's own, in room for the tallest of `others`. Not at the accessibility sizes, where that would be a screen.
    private func asTallAs(_ others: [ChordRhythm],
                          @ViewBuilder _ content: @escaping (ChordRhythm) -> some View) -> some View {
        ZStack(alignment: .topLeading) {
            if !typeSize.isAccessibilitySize {
                ForEach(others) { content($0).hidden().accessibilityHidden(true) }
            }
            content(rhythm)
        }
    }

    // MARK: - Drawn

    @ViewBuilder private func drawn(_ rhythm: ChordRhythm) -> some View {
        if rhythm == .own {
            VStack(alignment: .leading, spacing: 4) {
                BandRhythmSlots(slots: loop.own.slots(beatsPerBar: beats), sound: loop.sound,
                                beatsPerBar: beats) { slot in
                    write { $0.tap(slot, beatsPerBar: beats) }
                }
                if beats == 4 { starts }
            }
        } else if let strum = rhythm.strum {
            BandRhythmSlots(slots: OwnRhythm.slots(of: strum), sound: loop.sound, beatsPerBar: beats)
        } else {
            BeatPictureView(picture: BeatPicture(rhythm, on: loop.sound, beatsPerBar: beats))
                .accessibilityHidden(true)      // The line says it.
        }
    }

    /// Bars to begin from.
    private var starts: some View {
        FlowLayout(spacing: 16) {
            ForEach(OwnRhythm.Start.allCases, id: \.self) { start in
                Button {
                    write { $0.set(start.slots, beatsPerBar: beats) }
                    haptic(.light)
                } label: {
                    Text(start.label)
                        .font(.futura(.callout))
                        .foregroundStyle(tint)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plainInSheet)
            }
        }
    }

    /// Change the player's own bar and hear it, with the drums if they're playing. One with nothing left in it is quiet.
    private func write(_ edit: (inout OwnRhythm) -> Void) {
        let withDrums = previews.subject == .rhythmWithDrums
        chords.change { edit(&$0.loop.own) }
        let isEmpty = !loop.own.slots(beatsPerBar: beats).contains { $0 != .out }
        previews.hear(isEmpty ? nil : withDrums ? together : alone, under: engine)
    }

    // MARK: - Heard

    private var alone: BandPreview? { .rhythm(of: chords.playedLoop, in: engine.feel, bpm: bpm) }
    private var together: BandPreview? {
        partner.flatMap { .rhythm(of: chords.playedLoop, with: $0, in: engine.feel) }
    }
    private var partner: DrumGroove? {
        rhythm.partner(beatsPerBar: beats, picked: engine.groove?.settings.groove ?? .rock)
    }

    @ViewBuilder private var actions: some View {
        if engine.isPlaying {
            said(chords.settings.isOn ? "Playing now" : "Turn on Play chords to hear it")
        } else if !chords.playedLoop.hasChords {
            said("Give a bar a chord to hear it")
        } else if typeSize >= .xxLarge {        // Whichever groove it names, so the card keeps its height.
            VStack(alignment: .leading, spacing: 8) { listens }
        } else {
            HStack(spacing: 8) { listens }
        }
    }

    @ViewBuilder private var listens: some View {
        let isSounding = previews.subject == .rhythm
        BandListenButton(what: rhythm.label, id: "rhythmListen", isSounding: isSounding) {
            previews.hear(isSounding ? nil : alone, under: engine)
        }
        if let partner {
            let isSounding = previews.subject == .rhythmWithDrums
            BandListenButton(what: "\(rhythm.label) with \(partner.title)", words: "With \(partner.title)",
                             isFirst: false, id: "rhythmListenWith", isSounding: isSounding) {
                previews.hear(isSounding ? nil : together, under: engine)
            }
        }
    }

    private func said(_ words: String) -> some View {
        Text(words)
            .font(.futura(.callout))
            .foregroundStyle(PocketColor.textSecondary)
            .padding(.horizontal, 4)
            .frame(minHeight: 44)
    }
}
