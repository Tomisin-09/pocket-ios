import SwiftUI

/// The **live strum-and-chords surface** (ADR 0065): the chord-changing view stacked over the
/// strumming lane, both driven off **one shared beat origin** — pinned the instant `automatorCountdown`
/// clears, i.e. the first musical downbeat (the exact anchor `ChordChangeView` captures, reused here
/// so a chord's hold and the strum pattern's wrap both measure from the same zero rather than the
/// engine's absolute `currentBeat`, which counts through the count-in). The surface is shown
/// *throughout* the count-in, sitting static until that origin is anchored, so it doesn't disappear
/// during the count and pop back in when the music starts.
///
/// The two surfaces stay **independent** past that shared anchor: the chord progression advances on
/// its own `lengthInBeats`, the strum pattern wraps on its own — there is no reset that restarts the
/// groove on a chord change. That would need impure, stateful bookkeeping neither pure timing model
/// carries today; instead a sheet whose groove length divides evenly into its per-chord hold (like
/// the shipped `.popGroove`) simply *reads* as locked, by construction, without the surfaces knowing
/// about each other.
///
/// Only the strum lane is gated by the `exerciseAnimates` preference (and Reduce Motion) — mirroring
/// `StrummingLaneView`. The chord surface is never gated, mirroring `ChordChangeView`: a per-bar
/// change is content, not flashing decoration.
struct StrumChordsView: View {
    let engine: StandaloneMetronomeEngine
    let sheet: StrumChordSheet
    var tint: Color = PocketColor.practice

    /// The engine beat at which this surface began (the first post-count-in downbeat), captured once
    /// — shared by both the chord and strum timing below.
    @State private var originBeat: Int?
    /// Wall-clock moment `engine.currentBeat` last advanced — the anchor the strum lane's sub-beat
    /// fraction is measured from (the chord surface only needs whole-beat granularity).
    @State private var beatOnset = Date.now
    /// The beat index that onset belongs to, so a re-render mid-beat keeps the same anchor.
    @State private var anchoredBeat = -1
    @AppStorage(AppSettings.Key.exerciseAnimates) private var animates = AppSettings.exerciseAnimatesDefault
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.runShapeSize) private var size

    /// The active chord index, measured from the anchored origin, or `nil` before it's anchored.
    private var activeChordIndex: Int? {
        guard let origin = originBeat else { return nil }
        return sheet.chordProgression.activeIndex(atBeat: Double(engine.currentBeat - origin))
    }

    var body: some View {
        VStack(spacing: RunShapeSize.laneSpacing) {
            ChordNowAndNext(progression: sheet.chordProgression, activeIndex: activeChordIndex, withLane: true,
                            tint: tint)
            strumSurface
        }
        .onChange(of: engine.currentBeat) { _, newValue in
            anchoredBeat = newValue
            beatOnset = .now
        }
        .onChange(of: engine.automatorCountdown) { _, countdown in
            // The count-in just cleared → this beat is the first musical downbeat; anchor both surfaces.
            if countdown == nil { anchorToDownbeat() }
        }
        .onAppear {
            // No count-in (or already cleared before this appeared) → anchor now; else wait, above.
            if engine.automatorCountdown == nil { anchorToDownbeat() }
        }
        .accessibilityElement(children: .contain)
    }

    /// Pin the shared origin to the beat the count-in clears (or on appear when there is none), so the
    /// chord hold and strum wrap both measure from the first musical downbeat. Idempotent.
    private func anchorToDownbeat() {
        guard originBeat == nil else { return }
        let beat = max(0, engine.currentBeat)
        originBeat = beat
        anchoredBeat = beat
        beatOnset = .now
    }

    // MARK: - Strum surface (borrows `StrummingLaneView`'s sub-beat interpolation, same origin)

    @ViewBuilder
    private var strumSurface: some View {
        let scale = size.laneScale(withChords: true)
        if animates && !reduceMotion {
            TimelineView(.animation) { context in
                StrumLane(pattern: sheet.strumPattern, activeIndex: activeSlot(at: context.date), tint: tint,
                          scale: scale)
            }
        } else {
            StrumLane(pattern: sheet.strumPattern, activeIndex: nil, tint: tint, scale: scale)
        }
    }

    /// The continuous beat position at `now` relative to the shared origin, then the strum pattern's
    /// active slot for it. `nil` before the origin is anchored — `activeSlotIndex` handles the rest.
    private func activeSlot(at now: Date) -> Int? {
        guard let origin = originBeat else { return nil }
        let secondsPerBeat = 60.0 / Double(max(1, engine.bpm))
        let fraction = engine.isPlaying
            ? min(1, max(0, now.timeIntervalSince(beatOnset) / secondsPerBeat))
            : 0
        let beatPosition = Double(anchoredBeat - origin) + fraction
        return sheet.strumPattern.activeSlotIndex(atBeat: beatPosition)
    }
}

#Preview("Strum & chords") {
    StrumChordsView(engine: StandaloneMetronomeEngine(), sheet: .popGroove)
        .padding()
        .background(PocketColor.background)
        .preferredColorScheme(.dark)
}
