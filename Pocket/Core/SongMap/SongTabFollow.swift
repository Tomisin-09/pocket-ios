import Foundation

extension SongTab {
    /// Somewhere on the tab to go to. Typed, as the board's anchors are, so a row's start can't be mistaken
    /// for another view's id that happens to be the same number.
    enum Place: Hashable, Sendable {
        /// A row, by where it starts.
        case row(TimeInterval)
        /// A section's name, by where the section starts. Its rows are under it, unless it has none to show:
        /// *as Verse 1*, with nothing to write out.
        case heading(TimeInterval)
    }
}

/// Which line of a song's tab is playing, when the tab beside an iPad's song player moves to keep that line in
/// sight, and where a tap on a line sends the song (ADR 0386). Pure, so it's tested without a player.
///
/// **It moves as little as it can.** A loop whose lines fit in the panel is read where it stands, pass after
/// pass. The tab moves when the line being played, or the one coming after it, isn't all on show.
struct SongTabFollow: Equatable, Sendable {

    /// One line of the tab, and the stretch of the song it covers.
    struct Line: Equatable, Sendable {
        let place: SongTab.Place
        let start: TimeInterval
        let end: TimeInterval
        /// What's at the top when the tab moves to this line: the line, or its section's name when it's the
        /// first one under it.
        let top: SongTab.Place
    }

    /// What's being played, and what comes after it.
    struct Now: Equatable, Sendable {
        let playing: SongTab.Place
        /// The line under it that plays next. `nil` at the end of the song, and at the last line a loop plays:
        /// the one after that is above, where the loop goes round to.
        let next: SongTab.Place?
        let top: SongTab.Place
    }

    /// Where a tap on a line sends the song.
    enum Jump: Equatable, Sendable {
        /// There, playing or stopped as it was. In a loop, to the first of the line that the loop plays.
        case seek(TimeInterval)
        /// The loop being played doesn't reach that line, so it's let go first.
        case leaveLoop(TimeInterval)
    }

    /// How much of a line a loop has to play for the line to count as one of its own, or half of a line that's
    /// shorter than twice this. A loop drawn a little before the 1 would otherwise mark the line before for a
    /// moment on every pass, and move the tab to it.
    static let sliver: TimeInterval = 0.5

    /// The tab's lines, in the song's order.
    let lines: [Line]

    init(_ tab: SongTab) {
        lines = tab.sections.flatMap { section -> [Line] in
            let name = section.heading.name.map { _ in SongTab.Place.heading(section.start) }
            guard section.showsRows else {
                let place = SongTab.Place.heading(section.start)
                return [Line(place: place, start: section.start, end: section.end, top: place)]
            }
            return section.rows.enumerated().map { index, row in
                let place = SongTab.Place.row(row.start)
                return Line(place: place, start: row.start, end: row.end, top: index == 0 ? name ?? place : place)
            }
        }
    }

    // MARK: - What's playing

    /// The line being played at `time`, and the one after. With a loop going round, only its own lines count,
    /// unless the playhead has been put somewhere else. `nil` when the tab has no lines.
    func now(at time: TimeInterval, loop: Range<TimeInterval>? = nil) -> Now? {
        let tolerance = SongMapLayout.tolerance
        let inLoop = loop.map { time >= $0.lowerBound - tolerance && time <= $0.upperBound + tolerance } ?? false
        let looped = inLoop ? loop.map(lines(in:)) ?? 0..<0 : 0..<0
        let own = looped.isEmpty ? lines.indices : looped
        guard let first = own.first else { return nil }
        // A seek lands a frame short of where it was sent, so a line starts within the map's tolerance.
        let index = own.last { lines[$0].start <= time + tolerance } ?? first
        return Now(playing: lines[index].place, next: index + 1 < own.upperBound ? lines[index + 1].place : nil,
                   top: lines[index].top)
    }

    /// The lines a loop plays: those it covers by more than a `sliver`, or, for one too short for that, the
    /// line with the most of it.
    func lines(in loop: Range<TimeInterval>) -> Range<Int> {
        let played = lines.map { min($0.end, loop.upperBound) - max($0.start, loop.lowerBound) }
        let own = lines.indices.filter { played[$0] > min(Self.sliver, (lines[$0].end - lines[$0].start) / 2) }
        if let first = own.first, let last = own.last { return first..<(last + 1) }
        guard let most = played.max(), most > 0, let line = played.firstIndex(of: most) else { return 0..<0 }
        return line..<(line + 1)
    }

    /// Whether the tab moves for the line now playing, with these places all on show.
    static func moves(for now: Now, showing: Set<SongTab.Place>) -> Bool {
        guard showing.contains(now.playing) else { return true }
        return now.next.map { !showing.contains($0) } ?? false
    }

    // MARK: - A tap

    /// Where a tap on `place` sends the song, with `loop` going round. A loop being made or resized
    /// (`canLeave` false) is never let go: it isn't saved, so the tap does what one on the waveform does.
    func jump(to place: SongTab.Place, loop: Range<TimeInterval>?, canLeave: Bool) -> Jump? {
        guard let index = lines.firstIndex(where: { $0.place == place }) else { return nil }
        let start = lines[index].start
        guard let loop else { return .seek(start) }
        if lines(in: loop).contains(index) { return .seek(max(start, loop.lowerBound)) }
        return canLeave ? .leaveLoop(start) : .seek(start)
    }
}
