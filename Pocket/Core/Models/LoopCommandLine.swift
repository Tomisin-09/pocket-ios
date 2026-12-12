import Foundation

/// What the song player's **command line** says while a loop is armed (ADR 0359 D3), and which way
/// *Set as command* moves the command (D4). Pure and SwiftUI-free, so the rounding and the edges (no
/// command yet, a speed that rounds onto the command) stay unit-tested per AGENTS.md.
///
/// Everything is in **whole percent**, the unit a loop's badge shows (`LoopProgressFormat.percent`).
/// The line, the badge and the value the tap writes therefore can't disagree by a rounding: a loop
/// playing at 0.917× reads *Set 92% as command* and gets 0.92.
struct LoopCommandLine: Equatable {
    /// The loop's command, or `nil` when it has none yet.
    let commandPercent: Int?
    /// The speed the loop is playing at.
    let playingPercent: Int

    init(commandTempo: Double?, playingSpeed: Double) {
        commandPercent = LoopProgressFormat.percent(commandTempo)
        playingPercent = Int((playingSpeed * 100).rounded())
    }

    /// Whether the loop is playing at its command, when the line reads *At command* and offers
    /// nothing to set.
    var isAtCommand: Bool { commandPercent == playingPercent }

    /// The command's value beside the word *Command*: `85%`, or `—` before the loop has one.
    var commandValue: String { commandPercent.map { "\($0)%" } ?? "—" }

    /// What VoiceOver reads for the left of the line, rather than *em dash* for a loop with no command.
    var commandAccessibilityLabel: String { Self.commandAccessibilityLabel(commandPercent) }

    /// What VoiceOver reads for a loop's command wherever it is shown in words, the speed bar's line
    /// and Home's loop card (ADR 0359 D9): *Command 85 percent*, or *No command yet*.
    static func commandAccessibilityLabel(_ percent: Int?) -> String {
        percent.map { "Command \($0) percent" } ?? "No command yet"
    }

    /// The capsule's words.
    var setLabel: String { "Set \(playingPercent)% as command" }

    /// Which way the tap moves the command.
    var move: Move { Self.move(from: commandPercent, to: playingPercent) }

    /// What the Undo toast says once the command is set.
    var setMessage: String { "Command set to \(playingPercent)%" }

    /// The toast's second line: the loop and what it was, *Verse riff · was 85%*, or *· first command*
    /// when it had none. A loop with no name says only what it was.
    func setDetail(loopName: String) -> String {
        let was = commandPercent.map { "was \($0)%" } ?? "first command"
        let name = loopName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? was : "\(name) · \(was)"
    }

    /// The direction of a command move, which picks the write path (ADR 0359 D4).
    enum Move: Equatable {
        /// Up, or a first command: `promoteCommandCarryingWarmup`.
        case raise
        /// Down: `settleCommand`.
        case settle
        /// Already there: nothing to write.
        case none
    }

    /// Raise above the old command and for a first one, settle below it, nothing at it.
    static func move(from command: Int?, to playing: Int) -> Move {
        guard let command else { return .raise }
        if playing > command { return .raise }
        if playing < command { return .settle }
        return .none
    }
}
