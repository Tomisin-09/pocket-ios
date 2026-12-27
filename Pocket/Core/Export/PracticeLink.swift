import Foundation

/// The address a piece of practice travels in (ADR 0392): the practice itself, packed after the `#`.
///
///     https://www.redmoonpracticestudio.co.uk/r#1<letters, a full stop every 100>.<checksum>
///
/// Bytes in, address out, and back. What the bytes are is `SharedPractice`'s business.
enum PracticeLink {
    /// The address links are written with. They open at `open.redmoonpracticestudio.co.uk` too, which only the page's own
    /// button uses (ADR 0411), so nothing here reads the host.
    static let site = "https://www.redmoonpracticestudio.co.uk"
    static let format = "1"
    /// The longest address Red Moon writes.
    static let longest = 1_800
    /// The longest it reads, and the most it unpacks: room for a later version to write longer ones.
    static let longestRead = 65_536
    static let largestContents = 262_144
    /// Apple's link finder gives up on a run of more than 300 letters and digits, and stops the link at the `#`.
    static let unbroken = 100

    /// `contents` as an address, or `nil` when it's too long to send as one. With no dictionary there is no link at
    /// all: one packed without it opens nowhere else.
    static func address(for contents: Data, path: String, dictionary: Data = dictionary) -> URL? {
        guard !dictionary.isEmpty, contents.count <= largestContents,
              let packed = try? PracticeLinkPacking.packed(contents, dictionary: dictionary) else { return nil }
        var pieces: [Substring] = []
        let letters = PracticeLinkPacking.letters(packed)
        var rest = letters[...]
        while !rest.isEmpty {
            pieces.append(rest.prefix(unbroken))
            rest = rest.dropFirst(unbroken)
        }
        let address = "\(site)/\(path)#\(format)\(pieces.joined(separator: ".")).\(checksum(contents))"
        return address.count <= longest ? URL(string: address) : nil
    }

    /// What an address holds. Anything a chat app or a hand left after it is ignored; anything missing from it,
    /// or changed in it, is refused.
    static func contents(of url: URL, dictionary: Data = dictionary) -> Result<Data, ReceiveFailure> {
        guard let fragment = url.fragment(percentEncoded: true), !fragment.isEmpty else { return .failure(.corrupt) }
        guard fragment.utf8.count <= longestRead else { return .failure(.tooLarge) }
        guard fragment.hasPrefix(format) else {
            return .failure(fragment.first?.isNumber == true
                            ? .futureVersion(message: SchemaVersionGate.refusalMessage) : .corrupt)
        }
        let ours = fragment.dropFirst(format.count).prefix { character in
            character.isASCII && (character.isLetter || character.isNumber || "-_.".contains(character))
        }
        var pieces = ours.split(separator: ".")
        guard let sum = pieces.popLast(), let packed = PracticeLinkPacking.data(pieces.joined()) else {
            return .failure(.corrupt)
        }
        do {
            let contents = try PracticeLinkPacking.unpacked(packed, dictionary: dictionary, atMost: largestContents)
            return checksum(contents) == sum ? .success(contents) : .failure(.corrupt)
        } catch {
            return .failure(error as? PracticeLinkPacking.Failure == .tooLarge ? .tooLarge : .corrupt)
        }
    }

    /// CRC-32 of what was packed, as eight letters and digits. DEFLATE has no check of its own, and most damaged
    /// links still unpack to something. It also ends the address in a letter or a digit.
    private static func checksum(_ contents: Data) -> String {
        String(format: "%08x", ZipArchiveReader.crc32(contents))
    }

    /// What the packing knows before it starts: one of everything a practice is made of. **Frozen with format 1**:
    /// change a byte and every link ever sent stops opening.
    static let dictionary: Data = Bundle.main.url(forResource: "practice-link-1", withExtension: "txt")
        .flatMap { try? Data(contentsOf: $0) } ?? Data()
}

extension SharedPracticeKind {
    /// The page a link of this kind has on the site, so the card a chat app draws can say what it is. What a link
    /// holds is said inside it, by `SharedPractice.kind`, and the app goes by that.
    var linkPath: String {
        switch self {
        case .routine: return "r"
        case .exercise: return "e"
        case .song: return "s"
        case .chord: return "c"
        case .progression: return "p"
        case .tab: return "t"
        case .preset: return "m"
        }
    }
}

extension ReceiveFailure {
    /// What the player is told when what they tapped was a link (ADR 0392). `message` says *file* throughout.
    var linkMessage: String {
        switch self {
        case .corrupt:
            return "Part of this link is missing. Ask them to send it again."
        case .futureVersion:
            return "This link was made by a newer version of Red Moon. Update the app and try again."
        case .unsupportedKind:
            return "This link holds something this version of Red Moon can’t open yet."
        case let .incomplete(kind):
            switch kind {
            case .routine: return "This link says it holds a routine, but the routine is missing."
            case .exercise: return "This link says it holds an exercise, but the exercise is missing."
            case .song: return "This link says it holds a song, but the song is missing."
            case .chord: return "This link says it holds a chord, but the chord is missing."
            case .progression: return "This link says it holds a progression, but the progression is missing."
            case .tab: return "This link says it holds a tab, but the tab is missing."
            case .preset: return "This link says it holds a metronome preset, but the preset is missing."
            }
        case .tooLarge:
            return "This link is too long to be one from Red Moon."
        }
    }
}
