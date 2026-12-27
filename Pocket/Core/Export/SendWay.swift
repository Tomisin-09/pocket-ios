import Foundation

/// How a piece of practice is sent (ADR 0392): packed inside a link, or as a `.redmoonpractice` file.
enum SendWay: Hashable, CaseIterable, Sendable {
    case link, file

    var title: String { self == .link ? "Link" : "File" }
    var symbol: String { self == .link ? "link" : "doc" }

    /// What is being sent, for the line under the choice.
    enum What: Sendable { case routine, song, chord, progression, tab, preset }

    /// How it will go: as chosen, or as a file when it's too long for a link.
    static func used(chosen: SendWay, fitsInALink: Bool) -> SendWay { fitsInALink ? chosen : .file }

    /// The line under **Link | File**.
    static func note(_ what: What, chosen: SendWay, fitsInALink: Bool, fitsWithoutSongs: Bool = false) -> String {
        guard fitsInALink else {
            return tooBig(what) + (fitsWithoutSongs ? " Without its songs it would fit." : "")
        }
        return chosen == .link ? asALink(what) : asAFile(what)
    }

    private static func asALink(_ what: What) -> String {
        switch what {
        case .routine:
            "The routine is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        case .song:
            "The loops and markers are packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        case .chord:
            "The chord is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        case .progression:
            "The progression is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        case .tab:
            "The tab is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        case .preset:
            "The preset is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy."
        }
    }

    private static func asAFile(_ what: What) -> String {
        switch what {
        case .routine:
            "A Red Moon file, for AirDrop, Mail and Files. Use it for a routine too big for a link."
        case .song:
            "A Red Moon file, for AirDrop, Mail and Files. Use it for a song too big for a link."
        case .tab:
            "A Red Moon file, for AirDrop, Mail and Files. Use it for a tab too big for a link."
        case .preset:
            "A Red Moon file, for AirDrop, Mail and Files. Use it for a preset too big for a link."
        case .chord, .progression:
            "A Red Moon file, for AirDrop, Mail and Files."
        }
    }

    private static func tooBig(_ what: What) -> String {
        switch what {
        case .routine: "This routine is too big for a link, so it goes as a file."
        case .song: "This song’s loops are too big for a link, so they go as a file."
        case .chord: "This chord is too big for a link, so it goes as a file."
        case .progression: "This progression is too big for a link, so it goes as a file."
        case .tab: "This tab is too big for a link, so it goes as a file."
        case .preset: "This preset is too big for a link, so it goes as a file."
        }
    }
}
