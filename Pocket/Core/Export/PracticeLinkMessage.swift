import Foundation

/// What a link goes with (ADR 0392): the words Red Moon writes above it, and the title the share sheet and a mail's
/// subject line use.
///
/// The address is last and on its own line. Apple's link finder drops a long address's own end when a full stop or
/// a closing quote touches it, and Messages draws the card for a link that ends the message.
struct PracticeLinkMessage: Equatable, Sendable {
    let title: String
    let words: String
    let url: URL

    /// Everything as one piece of text, for an app that takes only that.
    var text: String { "\(words)\n\(url.absoluteString)" }

    /// The longest name the words carry: with the longest address, the whole message stays under 2,000 characters.
    static let longestName = 60

    /// `practice` as a link with its words, or `nil` when it's too long for one and goes as a file.
    init?(_ practice: SharedPractice) {
        guard let kind = practice.kind,
              let contents = try? ArchiveCoding.encode(practice.readyForLink(), readable: false),
              let url = PracticeLink.address(for: contents, path: kind.linkPath) else { return nil }
        let name = Self.name(of: practice, kind)
        let what = Self.what(practice, kind)
        self.url = url
        title = name.isEmpty ? Self.unnamed(kind) : name
        words = name.isEmpty ? what.prefix(1).uppercased() + what.dropFirst() : "\(name): \(what)"
    }

    private static func name(of practice: SharedPractice, _ kind: SharedPracticeKind) -> String {
        let name: String?
        switch kind {
        case .routine: name = practice.routine?.name
        case .exercise: name = practice.exercises.first?.name
        case .song: name = practice.songs?.first?.title
        case .chord: name = practice.savedChords?.first?.name
        case .progression: name = practice.savedProgressions?.first?.name
        case .tab: name = practice.writtenTabs?.first?.title
        case .preset: name = practice.metronomePresets?.first?.name
        }
        let kept = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return kept.count <= longestName ? kept : kept.prefix(longestName - 1) + "…"
    }

    private static func unnamed(_ kind: SharedPracticeKind) -> String {
        switch kind {
        case .routine: return "Practice routine"
        case .exercise: return "Practice exercise"
        case .song: return "Untitled song"
        case .chord: return "Untitled chord"
        case .progression: return "Untitled progression"
        case .tab: return "Untitled tab"
        case .preset: return "Untitled preset"
        }
    }

    private static func what(_ practice: SharedPractice, _ kind: SharedPracticeKind) -> String {
        switch kind {
        case .routine:
            let blocks = counted(practice.routine?.items.count, "block")
            let minutes = counted(practice.minutes, "minute").map { "about \($0)" }
            return sentences("a practice routine for Red Moon", [blocks, minutes])
        case .exercise:
            return "an exercise for Red Moon."
        case .song:
            let song = practice.songs?.first
            let parts = [counted(song?.loops.count, "loop"), counted(song?.markers.count, "marker")]
            guard parts.contains(where: { $0 != nil }) else {
                return "a song for Red Moon. You add your own recording."
            }
            return sentences("loops and markers for Red Moon", parts + ["and you add your own recording"])
        case .chord:
            return "a chord for Red Moon."
        case .progression:
            return "a chord progression for Red Moon."
        case .tab:
            return "a tab for Red Moon."
        case .preset:
            return "a metronome preset for Red Moon."
        }
    }

    /// *5 blocks*, *1 block*, or nothing for none.
    private static func counted(_ number: Int?, _ word: String) -> String? {
        guard let number, number > 0 else { return nil }
        return number == 1 ? "1 \(word)" : "\(number) \(word)s"
    }

    private static func sentences(_ first: String, _ facts: [String?]) -> String {
        let said = facts.compactMap { $0 }
        return said.isEmpty ? "\(first)." : "\(first). \(said.joined(separator: ", "))."
    }
}
