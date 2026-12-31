import SwiftUI

/// The metronome on an iPad (ADR 0382 D4): **one screen, stopped and playing alike**. On its side the tempo stands
/// on the left over the buttons, and the chord card, the band and the ramp beside it. Upright they stand in one
/// column, in that order.
///
/// A phone has room to set up or to play, and swaps one for the other (ADR 0363 D1). Here **Start and Pause move
/// nothing**: the chord card is up whenever Chords is on, and before it plays says the chord it starts on. The
/// ramp's settings stand open instead of in a sheet, so the band has no Ramp tile. The click has one instead, for
/// the phone's switch on the playing screen.
extension MetronomeView {

    @ViewBuilder
    func wide(_ layout: MetronomeLayout, in size: CGSize) -> some View {
        if layout == .columns {
            HStack(spacing: 0) {
                ScrollView {
                    tempoBlock
                        .padding(.horizontal, 24)
                        .frame(maxWidth: .infinity, minHeight: size.height - MetronomeLayout.transportHeight)
                }
                .modifier(WideMetronomeScroll())
                .safeAreaInset(edge: .bottom, spacing: 0) { pinnedTransport }
                ScrollView {
                    parts(layout)
                        .padding(.top, 8)
                        .padding([.trailing, .bottom], 24)
                }
                .modifier(WideMetronomeScroll())
                .frame(width: MetronomeLayout.sideWidth(of: size.width))
            }
        } else {
            ScrollView {
                VStack(spacing: 24) {
                    tempoBlock
                    parts(layout)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .readableWidth()
            }
            .modifier(WideMetronomeScroll())
            .safeAreaInset(edge: .bottom, spacing: 0) { pinnedTransport }
        }
    }

    /// The bar, the tempo and its tape, and the loaded preset under them.
    private var tempoBlock: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                VStack(spacing: 2) {
                    BeatIndicator(engine: engine, editable: true, size: .stageLarge)
                    beatHint
                }
                meterChip
            }
            VStack(spacing: 6) {
                HStack(spacing: 16) {
                    tempoStepper(symbol: "minus", label: "Decrease tempo", delta: -1, diameter: 72)
                    TypableTempo(engine: engine, readout: .wide)
                    tempoStepper(symbol: "plus", label: "Increase tempo", delta: 1, diameter: 72)
                }
                StageTempoCaption(engine: engine, fallback: "BPM · \(engine.tempoMarking.name)")
                TempoTape(engine: engine)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("\(engine.bpm) beats per minute, \(engine.tempoMarking.name)")
            loadedPresetRow
        }
        .frame(maxWidth: Self.tempoWidth)
    }

    /// The widest the tempo, its tape and the buttons under it are drawn, in the middle of the room they have.
    private static var tempoWidth: CGFloat { 520 }

    /// What goes with the tempo: the chord card while Chords is on, the band's tiles, and the ramp.
    private func parts(_ layout: MetronomeLayout) -> some View {
        VStack(spacing: 12) {
            if let chords = engine.chords, chords.settings.isOn {
                ChordCardView(engine: engine, chords: chords)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    BandHeading()
                    Spacer(minLength: 8)
                    BandMixButton { bandPage = .mix }
                }
                let columns = layout.bandColumns(largeText: typeSize.isAccessibilitySize)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
                    BandTile(name: "Click", symbol: "metronome", value: "\(Int((engine.clickLevel * 100).rounded()))%",
                             isOn: !engine.clickMuted,
                             open: { bandPage = .mix }, toggle: { engine.setClickMuted(!engine.clickMuted) })
                    bandTiles
                }
            }
            MetronomeAutomatorPanel(engine: engine) { startClick(engine.startAutomatorRun) }
        }
    }

    /// The buttons, under the tempo. What a take says stands over them, so they stay where they are.
    @ViewBuilder private var pinnedTransport: some View {
        if !keyboardUp {
            VStack(spacing: 10) {
                recordingStatus
                transportNotes
                transportButtons
            }
            .animation(.easeInOut(duration: 0.2), value: recorder.isArmed)
            .frame(maxWidth: Self.tempoWidth)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
            .background(PocketColor.background)
        }
    }
}

private struct WideMetronomeScroll: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollsPastItsButtons()
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
    }
}

// The iPad's metronome at ADR 0382's widths: on its side beside the sidebar and without it, and upright.
#Preview("Metronome — iPad, on its side", traits: .fixedLayout(width: 1194, height: 790)) {
    NavigationStack { MetronomeView(isCover: false) }
}

#Preview("Metronome — iPad, beside the sidebar", traits: .fixedLayout(width: 914, height: 790)) {
    NavigationStack { MetronomeView(isCover: false) }
}

#Preview("Metronome — iPad, upright", traits: .fixedLayout(width: 834, height: 1150)) {
    NavigationStack { MetronomeView(isCover: false) }
}
