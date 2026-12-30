import SwiftUI

/// The groove picked, on a card over the tiles (ADR 0430 D2, D3): how it feels, its beat drawn, **Fills** where it has one,
/// **Listen**, and its tempo. The tempo is offered and never taken: *Set to 100 BPM* moves the metronome to it. An exercise
/// has a tempo of its own, so there it's only said.
///
/// The card stays one height whichever groove is on it, so the tiles under it don't move from under a finger.
struct BandGrooveCard: View {
    let engine: StandaloneMetronomeEngine
    let groove: MetronomeGroove
    let picked: DrumGroove
    let previews: BandPreviewPlayer
    @Environment(\.bandTint) private var tint
    @Environment(\.dynamicTypeSize) private var typeSize

    private var meter: TimeSignature { engine.timeSignature }
    private var fits: Bool { picked.fits(beatsPerBar: meter.beats) }
    private var hasFill: Bool { picked.fill(beatsPerBar: meter.beats) != nil }
    private var isSounding: Bool { previews.subject == .groove(picked.id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledControlRow(spacing: 8) {
                Text(picked.title)
                    .font(.futura(.title2, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            } control: {
                if hasFill { fills }
            }
            .frame(minHeight: 32)
            feel
            BeatPictureView(picture: BeatPicture(picked, beatsPerBar: meter.beats))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(picked.detail)
                .padding(.vertical, 4)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { actions }
                VStack(alignment: .leading, spacing: 8) { actions }
            }
            .frame(minHeight: 44)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(PocketColor.surfaceRow))
    }

    /// As tall as the longest any groove has. Not at the accessibility sizes, where names take a second line anyway.
    private var feel: some View {
        ZStack(alignment: .topLeading) {
            if !typeSize.isAccessibilitySize {
                ForEach(DrumGroove.all) { Text($0.feel).hidden().accessibilityHidden(true) }
            }
            Text(picked.feel)
        }
        .font(.futura(.subheadline))
        .foregroundStyle(PocketColor.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var fills: some View {
        // The ⓘ outgrows the room it brings at the accessibility sizes.
        HStack(spacing: typeSize.isAccessibilitySize ? 10 : 0) {
            Text("Fills")
                .font(.futura(.callout))
                .accessibilityHidden(true)
            InfoPopoverButton(subject: "Fills",
                              info: "Plays a fill every eighth bar. With chords on, it waits for their last bar.")
            Toggle("Fills", isOn: Binding(get: { groove.settings.fills }, set: { setFills($0) }))
                .labelsHidden()
                .tint(tint)
        }
    }

    /// Turned on, a bar of the groove and its fill are heard, or with the metronome going, the fill when it comes round.
    private func setFills(_ isOn: Bool) {
        groove.change { $0.fills = isOn }
        if isOn { previews.hear(.groove(picked.id, fill: true, in: engine.feel), under: engine) }
    }

    @ViewBuilder private var actions: some View {
        if !engine.isPlaying {
            BandListenButton(what: picked.title, isSounding: isSounding) {
                previews.hear(isSounding ? nil : .groove(picked.id, in: engine.feel), under: engine)
            }
        } else if groove.settings.isOn, fits {
            said("Playing now")                  // Beside the tempo: a second line would move the tiles.
        }
        tempo
    }

    @ViewBuilder private var tempo: some View {
        let bpm = picked.tempo(beatsPerBar: meter.beats)
        if !fits {
            said("\(bpm) BPM, in \(picked.meterName)")
        } else if engine.bandHost == .exercise {
            said("Best around \(bpm) BPM")
        } else if engine.bpm == bpm {
            said("You're at \(bpm) BPM")
        } else {
            Button {
                engine.setBPM(bpm)
                haptic(.light)
            } label: {
                Text("Set to \(bpm) BPM").bandPill(filled: false)
            }
            .buttonStyle(.plainInSheet)
            .accessibilityIdentifier("grooveSetTempo")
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
