import Foundation

/// What a practice file from someone else is allowed to bring in (ADR 0356).
///
/// A `.redmoonpractice` is JSON anyone can write in a text editor, and once routines are passed around
/// in public, some will have been. ADR 0188 D1 already trusts nothing a received file says about
/// **identity**: every uid is minted fresh and the sender's history is dropped. This holds its
/// **values** to the same rule, at the same door: every number is held to the range Red Moon's own
/// editor for it allows, every list and every piece of text to a length no real file reaches.
///
/// **Held, not refused.** A file that is not JSON, is too large, or is from a later build is refused
/// whole, as before. A value outside its range is pulled back inside it: a tempo of 400 lands as 300,
/// a loop that ends before it starts lands the right way round. So a file a later build wrote with a
/// wider range, or one somebody edited by hand, still opens, and what lands is always something the
/// app could have made itself.
///
/// **Once, here, rather than on every screen.** Some screens already guard what they read (`max(1,
/// bpm)` in the metronome's timeline); others multiply a hold by a bar count with no ceiling at all.
/// A guard on each screen is a guard every future screen has to remember. Past this door, nothing
/// does.
///
/// Called by `ReceivedPracticeBuilder.evaluate(_:)`, the one place both inbound doors meet, after the
/// version gate and before anything is shown or built. Pure and Foundation-only, so every range is
/// unit-tested (`ReceivedPracticeLimitsTests`).
enum ReceivedPracticeLimits {

    // MARK: - The file

    /// The largest practice file Red Moon reads, and the largest `practice.json` a pack may hold. A
    /// routine with every song it plays is kilobytes; a file far past this is not one, and reading it
    /// whole would be the one allocation that gets the app killed.
    static let largestFile = 16 * 1024 * 1024

    /// A file's bytes, or `.tooLarge` without reading past the limit. Reads at most one byte more than
    /// `largestFile`, so a file's size is learned from the file rather than from metadata that may be
    /// missing.
    static func contents(of url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: largestFile + 1) ?? Data()
        guard data.count <= largestFile else { throw ReceiveFailure.tooLarge }
        return data
    }

    // MARK: - How many

    static let mostSongs = 100
    static let mostExercises = 200
    static let mostBlocks = 200
    static let mostLoops = 500
    static let mostMarkers = 500
    static let mostTags = 50
    static let mostSkills = 20
    /// A tab's notes, and so the most bar lines, sections and lengths too. Five minutes of sixteenths at 160 is 3,200.
    static let mostTabNotes = 5_000
    /// A progression's chords. The builder has no ceiling; a real one is a few dozen.
    static let mostProgressionChords = 500
    /// A beat map longer than the grid can draw (`BeatGrid.maxBeats`) is dropped, not cut: half a beat
    /// map would put the bar lines wrong from where it stopped, and with none the song falls back to
    /// its tempo, as a song with no detected beats does.
    static let mostBeats = BeatGrid.maxBeats

    // MARK: - How long

    static let longestName = 200
    static let longestNotes = 10_000
    static let longestTag = 60
    static let longestSenderName = 60
    /// A song's length, in seconds. Loops are fractions of it and the audio is scheduled in frames of
    /// it, so a length of 10³⁰⁰ seconds overflows the first integer it reaches.
    static let longestSong: TimeInterval = 24 * 60 * 60

    // MARK: - Ranges: each its own editor's

    /// The tempo stepper's (`ExerciseTempoSection`).
    static let tempo = StandaloneMetronomeEngine.bpmRange
    /// The speed stepper's: 25% to 150%.
    static let speed = TempoMath.minSpeed...TempoMath.maxSpeed
    /// A loop's start and end, as fractions of its song.
    static let songFraction = 0.0...1.0
    /// The meters the app offers top out at 12/8; 16 leaves room for a later one.
    static let beatsPerBar = 1...16
    static let noteValues: Set<Int> = [1, 2, 4, 8, 16, 32]
    /// The subdivisions are one to four notes a beat; eight leaves room.
    static let notesPerBeat = 1...8
    /// Rungs between two tempos. More than `CommandRamp.maxRungs` already plays as that many.
    static let rampSteps = 0...(CommandRamp.maxRungs - 1)
    /// A drill's holds, in bars (ADR 0221 D3).
    static let drillHold = RunShape.minimumHold...RunShape.exerciseHoldCeiling
    /// A loop's holds, in passes (ADR 0226 D3).
    static let loopHold = RunShape.minimumHold...RunShape.loopHoldCeiling
    /// The bars in one ramp interval: one since ADR 0344, four before it.
    static let rampIntervalBars = 1...16
    /// The metronome automator's step.
    static let rampStepBPM = 1...50
    /// The loop automator sheet's.
    static let automatorSteps = 1...20
    static let automatorLoopsPerStep = 1...16
    /// A block's reps, from the routine's stepper.
    static let blockReps = 1...9
    static let blockMinutes = 1...240
    static let loopRepeats = 0...99
    static let pitchShift = -KeyShift.reach...KeyShift.reach

    // MARK: - Holding a number

    static func held(_ value: Int, _ range: ClosedRange<Int>) -> Int {
        value.clamped(to: range)
    }

    /// A number held to `range`, or `otherwise` if it isn't one: `clamped` passes NaN straight
    /// through, since every comparison with it is false.
    static func held(_ value: Double, _ range: ClosedRange<Double>, otherwise: Double) -> Double {
        value.isFinite ? value.clamped(to: range) : otherwise
    }

    /// An optional number held to `range`, and dropped if it isn't one.
    static func held(_ value: Double?, _ range: ClosedRange<Double>) -> Double? {
        guard let value, value.isFinite else { return nil }
        return value.clamped(to: range)
    }

    // MARK: - Holding text

    /// Characters that reorder the text around them. One in a routine's name can make it read as
    /// something other than what it holds; ordinary right-to-left text has no need of them.
    private static let reordering = CharacterSet(charactersIn: "\u{202A}"..."\u{202E}")
        .union(CharacterSet(charactersIn: "\u{2066}"..."\u{2069}"))

    /// One line of text: a name, a title, a label. Control characters go, a line break becomes a space,
    /// and it is cut at `longest` characters.
    static func line(_ text: String, longest: Int = longestName) -> String {
        let scalars = text.unicodeScalars.compactMap { scalar -> Unicode.Scalar? in
            if CharacterSet.newlines.contains(scalar) || scalar == "\t" { return " " }
            return keeps(scalar) ? scalar : nil
        }
        return String(String(String.UnicodeScalarView(scalars)).prefix(longest))
    }

    /// Text that may run to paragraphs: notes. Line breaks and tabs stay.
    static func text(_ text: String) -> String {
        let scalars = text.unicodeScalars.filter { scalar in
            CharacterSet.newlines.contains(scalar) || scalar == "\t" || keeps(scalar)
        }
        return String(String(String.UnicodeScalarView(scalars)).prefix(longestNotes))
    }

    /// Control characters (general category Cc) and the reordering ones go. The rest of the format
    /// characters stay: the joiner that holds an emoji sequence together is one of them.
    private static func keeps(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.generalCategory != .control && !reordering.contains(scalar)
    }

    static func tags(_ tags: [String]) -> [String] {
        tags.prefix(mostTags).map { line($0, longest: longestTag) }
    }

    // MARK: - Who sent it

    /// The sender's name as the file gives it, or `nil`. Nothing proves who wrote a file, so a name
    /// that claims to be Red Moon itself is dropped rather than shown: the one sender a stranger's
    /// file must never get to be.
    static func senderName(_ name: String?) -> String? {
        guard let name else { return nil }
        let kept = line(name, longest: longestSenderName).trimmingCharacters(in: .whitespaces)
        guard !kept.isEmpty, !claimsToBeRedMoon(kept) else { return nil }
        return kept
    }

    /// Whether a name reads as Red Moon's, whatever its case, accents, spacing or punctuation.
    static func claimsToBeRedMoon(_ name: String) -> Bool {
        let folded = name.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                                  locale: nil)
        let letters = folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        return String(String.UnicodeScalarView(letters)).contains("redmoon")
    }

    /// The build that wrote the file, as `SupportDiagnostics.currentAppVersion` writes it — *1.6.1
    /// (15)* — or empty. The preview prints it after *Red Moon*, so anything that isn't a version
    /// would be a stranger's words in the app's voice.
    static func appVersion(_ version: String) -> String {
        version.wholeMatch(of: #/[0-9]{1,4}(\.[0-9]{1,4}){0,3}( \([0-9]{1,8}\))?/#) == nil ? "" : version
    }

    // MARK: - A drill's own content

    static let deepestContent = 32
    static let mostContentItems = 2_000

    /// A drill's template or beat row, kept whole or not at all. Its shape is each template's own, so
    /// nothing here can cut it and leave it meaning what it did; one nested deeper, longer or wordier
    /// than any template writes is dropped, and the drill falls back to the plain metronome, as a
    /// drill with no content does.
    static func content(_ value: JSONValue?) -> JSONValue? {
        guard let value, fits(value, depth: 0) else { return nil }
        return value
    }

    private static func fits(_ value: JSONValue, depth: Int) -> Bool {
        guard depth <= deepestContent else { return false }
        switch value {
        case let .string(text):
            return text.utf8.count <= longestNotes
        case let .number(number):
            return number.isFinite
        case let .array(items):
            return items.count <= mostContentItems && items.allSatisfy { fits($0, depth: depth + 1) }
        case let .object(fields):
            return fields.count <= mostContentItems && fields.values.allSatisfy { fits($0, depth: depth + 1) }
        case .null, .bool, .integer:
            return true
        }
    }
}

/// Where a received file says it came from, as a preview says it (ADR 0236 D7, ADR 0356 D4).
///
/// The build and the date first, then the name, **as the file gives it**: nothing proves who wrote a
/// file, so the name is said as the sender's own word rather than as a fact. *Sent by Tomisin* would
/// be the app vouching for a name it can't check.
enum ReceivedProvenance {

    /// *Sent from Red Moon 1.6.1 (15) on 10 Dec 2026 at 14:00. The sender gave their name as Tomisin.*
    static func line(senderName: String?, appVersion: String, exportedAt: Date) -> String {
        let build = appVersion.isEmpty ? "Red Moon" : "Red Moon \(appVersion)"
        let sent = "Sent from \(build) on \(exportedAt.formatted(date: .abbreviated, time: .shortened))."
        guard let senderName else { return sent }
        return sent + " The sender gave their name as \(senderName)."
    }

    /// Under a routine's preview, which lists what's inside (ADR 0393 D2): the name alone where there is one, and with no
    /// name the build and the date, which are then all there is to go on.
    static func shortLine(senderName: String?, appVersion: String, exportedAt: Date) -> String {
        guard let senderName else { return line(senderName: nil, appVersion: appVersion, exportedAt: exportedAt) }
        return "The sender gave their name as \(senderName)."
    }
}
