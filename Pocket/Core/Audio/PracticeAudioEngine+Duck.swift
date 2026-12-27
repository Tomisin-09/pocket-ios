import AVFoundation

extension PracticeAudioEngine {
    /// Turn the song down by `gain` (`BandDuck`) while a take records through a speaker, or back up with 1
    /// (ADR 0414 D1). The in-song click keeps its level: it is what the playing is heard against. Stopped or
    /// paused, it's there at once, so a take begins with the song already down. Playing, it moves there over
    /// `BandDuck.seconds`, unless a newer level or a stop overtakes it.
    func setSongDuck(_ gain: Float) {
        guard gain != songDuck else { return }
        let from = songLevel.outputVolume
        songDuck = gain
        guard isPlaying else {
            songLevel.outputVolume = gain
            return
        }
        Task { [weak self] in
            for step in 1...BandDuck.steps {
                try? await Task.sleep(for: .seconds(BandDuck.seconds / Double(BandDuck.steps)))
                guard let self, self.songDuck == gain else { return }
                guard self.isPlaying else {
                    self.songLevel.outputVolume = gain
                    return
                }
                self.songLevel.outputVolume = from + (gain - from) * Float(step) / Float(BandDuck.steps)
            }
        }
    }
}
