import SwiftData
import SwiftUI

/// The click a widget or a Control Center button asked for (ADR 0396 D4), and the setting it asks by. Or a preset
/// somebody sent, to be played (ADR 0415 D5).
extension MetronomeView {
    /// The button outside is this Metronome's while it's open (ADR 0405). A click that was already going counts as
    /// practice from when it started, not from when its screen came up.
    func takeTheClick() {
        LoneClick.shared.opened(engine)
        guard engine.transport != .stopped, let from = engine.startedAt else { return }
        runLog.transportChanged(from: .stopped, to: engine.transport, at: from)
    }

    func startOnArrival() {
        guard let request = root?.takeClickRequest() else { return }
        if case let .preset(sent) = request { return playOrAsk(sent) }
        // One that's already going, or paused, is at its own tempo. Loading would undo what's been changed since.
        if engine.transport == .stopped, request == .asLastPlayed, let last = LastPlayedClick.kept() {
            engine.load(last)
        }
        if engine.transport != .playing { primaryTapped() }
    }

    /// Loading it asks first when it would replace chords kept nowhere else, as loading one of the player's own does (ADR
    /// 0364 D5).
    private func playOrAsk(_ sent: MetronomePresetSetting) {
        let presets = (try? modelContext.fetch(FetchDescriptor<MetronomePreset>())) ?? []
        let kept = presets.compactMap { $0.setting.band?.chords.loop }
        let bars = screenSetting.band?.chords.loop
        if bars?.wouldBeLost(loading: sent.band?.chords.loop, keptIn: kept) == true {
            sentWaiting = sent
        } else {
            play(sent)
        }
    }

    /// It isn't one of the player's, so no name goes under the meter, and one that was there comes off.
    func play(_ sent: MetronomePresetSetting) {
        loadedPreset = nil
        engine.load(sent)
        sentPlays.asked += 1
    }

    /// Start a preset somebody sent once its band is ready, which takes a moment: started sooner, its first bar could be short
    /// of a part.
    ///
    /// Asked for as the screen opens, it's run twice: SwiftUI starts it with the screen, sees the count it goes by has moved, and
    /// cancels that one for another. So it has only begun once it has started, and a cancelled wait leaves it to the next.
    func startOnceReady() async {
        guard sentPlays.asked > sentPlays.begun else { return }
        await engine.waitForTheBand()
        guard !Task.isCancelled else { return }
        sentPlays.begun = sentPlays.asked
        // Never through the arm: *Play it* starts no take, as a button outside Red Moon starts none (`LoneClick`).
        if engine.transport != .playing { engine.toggle() }
    }

    /// Remember what was playing, as it stops or the app is left. Pausing counts: the app can be left there, and often is.
    func keepAsLastPlayed() {
        LastPlayedClick(screenSetting).keep()
        LoneClick.shared.tellWidgets()      // the tempo may have moved since it started
    }
}

extension View {
    /// **Replace your chords?** (ADR 0364 D5), while `incoming` holds what would go over bars that no preset has.
    func replaceChordsAlert<Incoming>(for incoming: Binding<Incoming?>,
                                      then load: @escaping (Incoming) -> Void) -> some View {
        alert("Replace your chords?",
              isPresented: Binding(get: { incoming.wrappedValue != nil },
                                   set: { if !$0 { incoming.wrappedValue = nil } }),
              presenting: incoming.wrappedValue) { waiting in
            Button("Replace", role: .destructive) { load(waiting) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("The bars on the metronome aren't in a preset.")
        }
    }
}
