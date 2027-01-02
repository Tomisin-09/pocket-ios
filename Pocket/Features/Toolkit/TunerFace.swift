import SwiftUI

/// **The tuner's page** (ADR 0115), drawn from what it's told: the note in its disc, the needle under it, and the strings
/// to tap, or *Hear*. `TunerView` does the listening. It reports pitch; it never grades playing (ADR 0070).
///
/// It fits the screen it's on. An iPhone SE is shorter than the page at full size, and shorter still with *Start practising*
/// under it (ADR 0195 D4), so the disc and the needle shrink together. With text too large for that, the page scrolls.
struct TunerFace: View {
    let reading: TunerReading?
    /// The note has held in tune long enough to say so.
    let isConfirmed: Bool
    let mode: TunerMode
    /// The strings Guided tunes.
    let tuning: Tuning
    let referenceA: Int
    /// The disc, the string row and *Hear* name one note one way (`TunerMode.spelling`).
    let spelling: NoteSpelling
    let isSounding: Bool
    /// The string whose reference tone is sounding, which lights its circle. *Hear* has none.
    let soundingString: Int?
    let hear: (_ midi: Int, _ string: Int?) -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            page
            ScrollView { page }
                .scrollsPastItsButtons()
        }
    }

    private var page: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 8).layoutPriority(-1)
            status
            TunerDial(reading: reading, isConfirmed: isConfirmed, spelling: spelling)
            ends
            if mode == .guided {
                strings
                Text("Tap a string to hear it")
                    .font(.futura(.caption, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            } else {
                hearButton
            }
            Spacer(minLength: 8).layoutPriority(-1)
            Text("A\(referenceA) · \(mode == .guided ? tuning.name : "Chromatic")")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
                .textCase(.uppercase)
                .kerning(1.2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 12)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .readableWidth()
    }

    /// As tall as the longest thing it can say. With large text that takes two lines, and the note would move as you tuned.
    private var status: some View {
        let now = TunerStatus(reading: reading, isConfirmed: isConfirmed)
        return ZStack(alignment: .bottom) {
            ForEach(TunerStatus.allCases, id: \.self) { Text($0.words(in: mode)).hidden() }
            Text(now.words(in: mode))
                .foregroundStyle(reading.map { $0.isInTune ? PocketColor.activeText : PocketColor.markerText }
                                 ?? PocketColor.textSecondary)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.2), value: now)
        }
        .font(.futura(.title3, weight: .bold))
        .fixedSize(horizontal: false, vertical: true)
        .dynamicTypeSize(...DynamicTypeSize.accessibility4)     // the largest that keeps *Listening…* on one line
    }

    /// The two ends of the gauge, a line each. The largest text is a word too wide for a phone.
    private var ends: some View {
        HStack(spacing: 0) {
            Text("♭ Flat")
            Spacer(minLength: 32)           // or they read as one line
            Text("Sharp ♯")
        }
        .font(.futura(.caption, weight: .semibold))
        .foregroundStyle(PocketColor.textSecondary)
        .textCase(.uppercase)
        .kerning(0.8)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .dynamicTypeSize(...DynamicTypeSize.accessibility4)
        .padding(.horizontal, 8)
    }

    // MARK: - What to hear

    /// The string Guided is tuning: the one nearest the note.
    private var target: Int? { reading.map { tuning.nearestStringIndex(toMidi: $0.midiNote) } }

    /// The open strings, each its own reference note: tap one to sound it (the mic freezes while it plays, so it isn't heard
    /// back). The one nearest the note is the target, and stays lit.
    private var strings: some View {
        HStack(spacing: 12) {
            ForEach(Array(tuning.stringLabels.enumerated()), id: \.offset) { index, name in
                stringButton(index: index, name: name)
            }
        }
        .animation(.easeOut(duration: 0.15), value: target)
        .animation(.easeOut(duration: 0.15), value: soundingString)
    }

    private func stringButton(index: Int, name: String) -> some View {
        let isTarget = index == target
        let isSounding = soundingString == index
        // The target is green when it's in tune, else the Toolkit's colour. A sounding string always takes the Toolkit's.
        let accent = reading?.isInTune == true ? PocketColor.activeText : PocketColor.toolkit
        return Button {
            hear(tuning.midiNotes[index], index)
        } label: {
            // The circle doesn't grow with the text, and *D♯* has to fit in it.
            Text(name)
                .font(.futura(.subheadline, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(isSounding ? PocketColor.background : (isTarget ? accent : PocketColor.textSecondary))
                .frame(width: 38, height: 38)
                .background(Circle().fill(isSounding ? PocketColor.toolkit
                                          : (isTarget ? PocketColor.surfaceStandard : .clear)))
                .overlay(Circle().stroke(isSounding ? PocketColor.toolkit
                                         : (isTarget ? accent : PocketColor.surfaceBorder),
                                         lineWidth: 1.5))
                .scaleEffect(isSounding ? 1.08 : 1)
                .roomToTouch()
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Hear the \(name) string")
    }

    /// Chromatic has no strings to tap, so it has one **Hear**, which sounds the note it heard, in tune.
    private var hearButton: some View {
        let note = reading.map { "\(spelling.name(pitchClass: $0.midiNote))\($0.octave)" } ?? ""
        return Button {
            if let reading { hear(reading.midiNote, nil) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isSounding ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                ZStack {
                    Text("Hear").hidden()           // or it's shorter as its words shrink, and what's under it moves
                    Text(isSounding ? "Playing \(note)…" : "Hear \(note)")
                }
            }
            .font(.futura(.subheadline, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)     // the largest *Playing G♭4…* has room for
            .foregroundStyle(PocketColor.toolkit)
            .padding(.horizontal, 20)
            .padding(.vertical, 11)
            .background(Capsule().fill(PocketColor.toolkitCardWash))
        }
        .buttonStyle(.plainInSheet)
        .disabled(reading == nil)
        .opacity(reading == nil ? 0.5 : 1)
        .accessibilityLabel(isSounding ? "Stop reference tone" : "Hear reference tone")
    }
}

/// The note in its disc over the needle, as one picture: on a short screen both are smaller, and nothing between them moves.
private struct TunerDial: View {
    let reading: TunerReading?
    let isConfirmed: Bool
    let spelling: NoteSpelling

    private static let halo: CGFloat = 244, disc: CGFloat = 200, gap: CGFloat = 16, gauge: CGFloat = 150
    private static let height = halo + gap + gauge

    var body: some View {
        GeometryReader { geometry in
            let scale = geometry.size.height / Self.height
            VStack(spacing: Self.gap * scale) {
                noteDisc(scale)
                // Locked on, the needle glides to dead centre, rather than hovering a few cents off.
                TunerGaugeView(cents: isConfirmed ? 0 : (reading?.cents ?? 0),
                               isInTune: isConfirmed || (reading?.isInTune ?? false),
                               isActive: reading != nil)
                    .frame(height: Self.gauge * scale)
                    .padding(.horizontal, 8)
            }
            .frame(width: geometry.size.width)
        }
        // Its ideal height is its least, so a page that has to scroll leaves the words the room.
        .frame(minHeight: Self.height * 0.6, idealHeight: Self.height * 0.6, maxHeight: Self.height)
    }

    /// Green in tune, amber off, faint grey while it listens, with a soft halo and a little pop as the note locks in. Its
    /// letter is as large as the disc allows at every text size.
    private func noteDisc(_ scale: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(PocketColor.active.opacity(0.16))
                .opacity(reading?.isInTune == true ? 1 : 0)
            Circle()
                .fill(reading.map { ($0.isInTune ? PocketColor.active : PocketColor.marker).staysBright }
                      ?? PocketColor.surfaceStandard)
                .frame(width: Self.disc * scale, height: Self.disc * scale)
            HStack(alignment: .top, spacing: 2) {
                // Named here, not as it was heard: the last note stays up while a reference tone plays.
                Text(reading.map { spelling.name(pitchClass: $0.midiNote) } ?? "—")
                    .font(.futura(size: 88 * scale, weight: .bold))
                    .foregroundStyle(ink)
                if let reading {
                    Text("\(reading.octave)")
                        .font(.futura(size: 26 * scale, weight: .medium))
                        .foregroundStyle(ink.drawn(at: 0.65, increased: 1))
                        .padding(.top, 12 * scale)
                }
            }
            .dynamicTypeSize(.large)
        }
        .frame(width: Self.halo * scale, height: Self.halo * scale)
        .animation(.easeOut(duration: 0.2), value: reading?.isInTune)
        .animation(.easeOut(duration: 0.15), value: reading?.midiNote)
        .scaleEffect(isConfirmed ? 1.04 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isConfirmed)
    }

    /// Near-black on the bright green and amber in both looks, where a themed colour would flip and lose its contrast.
    private var ink: Color { reading == nil ? PocketColor.textSecondary : .black }
}

/// What stands in the tuner's place while the microphone is off.
struct TunerMicOff: View {
    var body: some View {
        ViewThatFits(in: .vertical) {
            page
            ScrollView { page }
                .scrollsPastItsButtons()
        }
    }

    private var page: some View {
        VStack(spacing: 16) {
            Image(systemName: "mic.slash")
                .font(.system(size: 44))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityHidden(true)
            Text("Microphone access is off")
                .font(.futura(.headline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text("The tuner listens through the mic. Turn it on in Settings to tune.")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .buttonStyle(.borderlessInSheet)
            .font(.futura(.subheadline, weight: .semibold))
            .foregroundStyle(PocketColor.toolkit)
            .padding(.top, 4)
        }
        .multilineTextAlignment(.center)
        .padding(32)
        .readableWidth()
    }
}
