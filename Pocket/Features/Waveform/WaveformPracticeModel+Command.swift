import Foundation

// MARK: - Set as command (ADR 0359 D3, D4)

extension WaveformPracticeModel {

    /// The speed bar's command line: there while a loop is armed, a backing track too. *Edit loop* sets a
    /// command on one and its row shows it, so the player does as well (ADR 0359 D14). `SongSpeed` still
    /// leaves it out: a bed slowed down to solo over isn't the song's slowest part.
    var commandLine: LoopCommandLine? {
        guard let loop = activeLoop else { return nil }
        return LoopCommandLine(commandTempo: loop.commandTempo, playingSpeed: speed)
    }

    /// *Set N% as command* on the speed bar: the armed loop's command becomes the speed it is playing
    /// at, in the whole percent the line shows.
    func setCommandToPlayingSpeed() {
        guard let loop = activeLoop, let line = commandLine else { return }
        setCommand(of: loop, toPercent: line.playingPercent)
    }

    /// Write `percent` as `loop`'s command and offer Undo (ADR 0359 D4). The speed bar's line and the
    /// automator's last screen (D6) both land here, so they can't differ in what they write or say.
    ///
    /// Saved at once and logged if that fails, as a small edit on a screen is (ADR 0318 D3): the change
    /// stays on screen with its Undo, and the next save that works keeps it.
    func setCommand(of loop: Loop, toPercent percent: Int) {
        let line = LoopCommandLine(commandTempo: loop.commandTempo, playingSpeed: Double(percent) / 100)
        guard let before = loop.setCommand(percent: percent) else { return }
        context.saveOrLog()
        haptic(.medium)
        presentUndo(line.setMessage, detail: line.setDetail(loopName: loop.name),
                    hint: "Puts the command back as it was") { [weak self] in
            before.restore(to: loop)
            self?.context.saveOrLog()
        }
    }
}
