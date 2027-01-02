import SwiftUI

/// **The beat row** (ADR 0326): a dot per beat of the bar, its shape saying what the beat sounds as,
/// and on the metronome the editor too. A standalone view (split from `MetronomeView`) so the engine's
/// per-tick updates re-render only the dots, not the whole screen.
///
/// - **Shape carries the state, never colour alone:** an accent is a 22 pt dot, a beat 16 pt, a ghost
///   9 pt, and an off beat a 16 pt dashed ring. Each beat is a 44 pt target.
/// - **Editable** (the metronome): a tap cycles Accent → Beat → Ghost → Off; VoiceOver reads "Beat 2 of
///   4" with its state as the value, and swipes up or down to change it.
/// - **Display only** (a run's count-in): the same dots, smaller cells, hidden from VoiceOver as before.
///
/// Between the beats, a small dot per subdivision tick. They follow the subdivision, not the row: an
/// off beat silences only itself (ADR 0326 D4). Groups are set 8 pt apart. A row wider than the screen
/// (12/8, or 6/8 with a subdivision) scrolls, and follows the beat sounding while it plays.
///
/// **On the playing metronome it is larger** (ADR 0363 D3, D4): 64 pt cells under the chord card, 80 with
/// none. A meter too wide for them draws the next size down, then the editor's, before it scrolls.
struct BeatIndicator: View {
    let engine: StandaloneMetronomeEngine
    /// The dot colour — the metronome's, overridden to `PocketColor.practice` on the Practice run
    /// screens so the count-in dots read in that space's colour.
    var tint: Color = PocketColor.metronome
    /// Whether a tap changes a beat: the metronome's row. A run's count-in only shows.
    var editable = false
    /// How large the row is drawn.
    var size: Size = .standard

    /// How large the row is drawn.
    enum Size: Equatable {
        /// The stopped metronome's editor (44 pt cells), or a run's count-in (32 pt): by `editable`.
        case standard
        /// The playing metronome's, under the chord card.
        case stage
        /// The playing metronome's with no card above it.
        case stageLarge
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var primary: BeatMetrics {
        switch size {
        case .standard: editable ? .editor : .countIn
        case .stage: .stage
        case .stageLarge: .stageLarge
        }
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(primary)
            if size == .stageLarge { row(.stage) }
            if size != .standard { row(.editor) }
            scrolling(size == .standard ? primary : .editor)
        }
    }

    private func scrolling(_ metrics: BeatMetrics) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                row(metrics).padding(.horizontal, 12)
            }
            // Faded at both ends, so a dot half past the margin reads as more of the lane rather
            // than one cut in two.
            .mask {
                LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.08),
                                       .init(color: .black, location: 0.92), .init(color: .clear, location: 1)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .onChange(of: engine.beatInBar) { _, beat in
                guard engine.isPlaying, beat >= 0 else { return }
                // Its own id type: the subdivision dots' `ForEach` gives Ints 1–3 an identity too,
                // and `scrollTo(1)` would find one of those.
                let anchor = BeatAnchor(beat: beat)
                if reduceMotion {
                    proxy.scrollTo(anchor, anchor: .center)
                } else {
                    withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(anchor, anchor: .center) }
                }
            }
        }
        .frame(height: metrics.cell)
    }

    private func row(_ metrics: BeatMetrics) -> some View {
        // The dots **read the level the click was voiced at** (ADR 0132 §7) rather than separately
        // deciding when to light, so the visual and the audible cannot diverge: a beat that's off, or
        // withdrawn, never lights, because nothing sounded. If the dots kept flashing through a silent
        // beat the feature would be a no-op for anyone looking at the screen; a visual metronome is a
        // metronome.
        //
        // They stay *visible* when they don't light. Chrome that disappears reads as a failure, and this
        // project has had real audio-session deaths where the click genuinely stopped.
        let withdrawal = engine.heardWithdrawalLevel
        let states = engine.beatStates
        let starts = Set(BeatGrouping.starts(of: engine.grouping))
        let subTicks = max(0, engine.subdivision.ticksPerBeat - 1)
        return HStack(spacing: 0) {
            ForEach(0..<states.count, id: \.self) { index in
                beatCell(index: index, state: states[index], count: states.count, metrics: metrics,
                         lit: isLit(beat: index, tick: 0, state: states[index], under: withdrawal))
                    .padding(.leading, index > 0 && starts.contains(index) ? 8 : 0)
                    .padding(.trailing, subTicks == 0 && index < states.count - 1 ? metrics.gap : 0)
                    .id(BeatAnchor(beat: index))
                if subTicks > 0 {
                    subdivisionDots(beat: index, count: subTicks, metrics: metrics, under: withdrawal)
                }
            }
        }
        .fixedSize()
        .frame(height: metrics.cell)
    }

    // MARK: - Beats

    @ViewBuilder
    private func beatCell(index: Int, state: BeatState, count: Int, metrics: BeatMetrics, lit: Bool) -> some View {
        let dot = BeatDot(state: state, tint: tint, metrics: metrics, lit: lit, dimmed: engine.isPlaying && !lit,
                          scales: !reduceMotion)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.07), value: lit)
            .frame(width: metrics.cell, height: metrics.cell)
        if editable {
            Button {
                engine.cycleBeat(at: index)
                haptic(.light)
            } label: {
                dot.contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .accessibilityLabel("Beat \(index + 1) of \(count)")
            .accessibilityValue(state.label)
            .accessibilityHint("Changes how this beat sounds")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: engine.setBeat(state.next, at: index)
                case .decrement: engine.setBeat(state.previous, at: index)
                @unknown default: break
                }
            }
        } else {
            dot.accessibilityHidden(true)
        }
    }

    /// Whether beat `beat`'s tick `tick` is the one sounding now. Only a tick that sounded lights.
    private func isLit(beat: Int, tick: Int, state: BeatState, under level: ClickWithdrawal.Level) -> Bool {
        guard engine.isPlaying, engine.beatInBar == beat, engine.tickInBeat == tick else { return false }
        if tick > 0 { return level == .full }
        guard state != .off else { return false }
        switch level {
        case .full: return true
        case .downbeatOnly: return beat == 0
        case .silent: return false
        }
    }

    // MARK: - Subdivision ticks

    private func subdivisionDots(beat: Int, count: Int, metrics: BeatMetrics,
                                 under level: ClickWithdrawal.Level) -> some View {
        HStack(spacing: 4) {
            ForEach(1...count, id: \.self) { tick in
                let lit = isLit(beat: beat, tick: tick, state: .beat, under: level)
                Circle()
                    .fill(lit ? tint : PocketColor.textSecondary)
                    .frame(width: 6, height: 6)
            }
        }
        .padding(.horizontal, 9)
        .frame(height: metrics.cell)
        .accessibilityHidden(true)
    }
}

/// A beat's scroll target, typed so it can't collide with another `ForEach`'s Int ids.
private struct BeatAnchor: Hashable {
    let beat: Int
}

/// How large the row is drawn: its cells, its dots and the room between them.
private struct BeatMetrics {
    /// Each beat's square tap target, wide enough for the lit accent's halo not to touch its neighbour.
    let cell: CGFloat
    let accent: CGFloat
    let beat: CGFloat
    let ghost: CGFloat
    /// The lit dot's halo, beyond the dot.
    let halo: CGFloat
    let haloOpacity: Double
    /// Playing, the beats not sounding sit back to this.
    let dimmed: Double
    /// Between beats, where no subdivision dots sit.
    let gap: CGFloat
    /// An off beat's dashed ring.
    let ring: CGFloat

    static let countIn = BeatMetrics(cell: 32, accent: 22, beat: 16, ghost: 9, halo: 5, haloOpacity: 0.3,
                                     dimmed: 0.45, gap: 0, ring: 2)
    static let editor = BeatMetrics(cell: 44, accent: 22, beat: 16, ghost: 9, halo: 5, haloOpacity: 0.3,
                                    dimmed: 0.45, gap: 0, ring: 2)
    static let stage = BeatMetrics(cell: 64, accent: 34, beat: 24, ghost: 14, halo: 8, haloOpacity: 0.18,
                                   dimmed: 0.3, gap: 18, ring: 2.5)
    static let stageLarge = BeatMetrics(cell: 80, accent: 46, beat: 32, ghost: 18, halo: 10, haloOpacity: 0.18,
                                        dimmed: 0.3, gap: 10, ring: 3)
}

/// One beat's dot: its size and outline carry the state.
private struct BeatDot: View {
    let state: BeatState
    let tint: Color
    let metrics: BeatMetrics
    /// The beat sounding now: full strength, with a halo.
    let lit: Bool
    /// Playing, and not this beat: the rest of the row sits back.
    let dimmed: Bool
    /// Whether the lit dot grows; not under Reduce Motion.
    let scales: Bool

    private var diameter: CGFloat {
        switch state {
        case .accent: return metrics.accent
        case .beat, .off: return metrics.beat
        case .ghost: return metrics.ghost
        }
    }

    var body: some View {
        Group {
            if state == .off {
                Circle()
                    .strokeBorder(PocketColor.textSecondary,
                                  style: StrokeStyle(lineWidth: metrics.ring,
                                                     dash: [metrics.ring * 1.5, metrics.ring * 1.25]))
            } else {
                Circle().fill(tint)
            }
        }
        .frame(width: diameter, height: diameter)
        .background {
            if lit { Circle().fill(tint.opacity(metrics.haloOpacity)).padding(-metrics.halo) }
        }
        .scaleEffect(lit && scales ? 1.15 : 1)
        .opacity(dimmed ? metrics.dimmed : 1)
    }
}
