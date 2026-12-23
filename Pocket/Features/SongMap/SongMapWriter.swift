import Foundation
import SwiftData

/// Everything the song map writes (ADR 0232): a piece made in a gap (D9), copies of a piece (D16), how far
/// a loop repeats (D14, D15), what *Put it together* needs (D11), and taking back what it just made (D17).
///
/// **The map removes only loops it made**: what it has just made, by Undo (D17), and a copy still just as it
/// made it (ADR 0310 D5). A loop made on the waveform, or a copy the player has changed, is never deleted
/// from here: deleting stays on the waveform, where the loop is drawn and its delete has an Undo of its own.
///
/// Everything here is saved as it's written, and a save that fails is only logged (ADR 0318 D9).
@MainActor
enum SongMapWriter {

    /// *Make a piece here* (D9): a loop that fills the gap exactly, named after its section and lane and
    /// typed *Chords* on the chords lane, so it lands where it was asked for.
    static func make(_ gap: SongMap.Gap, in song: Song, context: ModelContext) -> Loop? {
        guard song.duration > 0 else { return nil }
        let loop = Loop(name: SongMapLayout.unusedName(gap.name, among: song.loops.map(\.name)),
                        start: gap.start / song.duration, end: gap.end / song.duration, speed: 1, repeats: 4)
        if gap.layer == .chords { loop.loopType = .chords }
        insert(loop, into: song, context: context)
        context.saveOrLog()
        return loop
    }

    /// *Copy to…* (D16): a loop over each target with `source`'s piece written across it, typed as the
    /// source is. A target no tap lands in makes nothing.
    static func copy(_ source: Loop, into targets: [SongMapCopy.Target], grid: SongMapInput.Grid?,
                     in song: Song, context: ModelContext) -> [Loop] {
        guard song.duration > 0, let piece = source.transcription else { return [] }
        let from = SongMapCopy.Source(piece: piece, start: source.start * song.duration,
                                      end: source.end * song.duration)
        let copies = SongMapCopy.copies(of: from, into: targets, grid: grid,
                                        existingNames: song.loops.map(\.name), now: .now)
        let made = copies.map { copy in
            let loop = Loop(name: copy.name, start: copy.start / song.duration, end: copy.end / song.duration,
                            speed: 1, repeats: 4)
            loop.loopType = source.loopType
            loop.transcription = copy.piece
            insert(loop, into: song, context: context)
            return loop
        }
        context.saveOrLog()
        return made
    }

    /// How far a loop repeats (D14, D15), from a piece's hold menu: `nil` when it doesn't.
    static func setRepeats(_ uid: UUID, _ reach: SongMap.RepeatsTo?, in song: Song, context: ModelContext) {
        guard let loop = song.loops.first(where: { $0.uid == uid }) else { return }
        loop.repeatsToSectionEnd = reach != nil
        loop.repeatsTo = reach?.stored
        context.saveOrLog()
    }

    /// Undo (D17): the loops the map just made, and nothing else. They're new, so nothing hangs off them
    /// yet: the Undo ends as soon as one is opened.
    static func takeBack(_ uids: Set<UUID>, from song: Song, context: ModelContext) {
        let made = song.loops.filter { uids.contains($0.uid) }
        // Off the song first, so the map's next drawing, which reads every loop's fields, can't reach one
        // that's already deleted.
        song.loops.removeAll { uids.contains($0.uid) }
        for loop in made { context.delete(loop) }
        context.saveOrLog()
    }

    // MARK: - A copy the map made (ADR 0310 D4, D5)

    /// Where a copy stands (0310 D5), read off the loop: its piece's stamp and dates, its kept versions, and
    /// whether anything hangs off it. Read from the loop's own relationships, so it's cheap enough for every
    /// piece the map draws; `removeCopy` fetches before it removes.
    static func standing(of loop: Loop) -> SongMapCopy.Standing {
        let piece = loop.transcription
        let history = !loop.journal.isEmpty || !loop.recordings.isEmpty || !loop.routineItems.isEmpty
            || !loop.references.isEmpty || !loop.spanChanges.isEmpty
            || loop.lastPracticedSpeed != nil || loop.mastery != nil
        return SongMapCopy.Standing(copiedAt: piece?.copiedAt, changedAt: piece?.changedAt,
                                    keepsVersions: loop.keptTranscriptionsData != nil, hasHistory: history)
    }

    /// Shift a copy the map made a beat earlier or later (D4), restamped so it's still the map's. The piece
    /// it had, for Undo, or `nil` when nothing moved: it isn't the map's, or no tap would stay in the loop.
    static func shift(_ uid: UUID, by beats: Int, grid: SongMapInput.Grid, in song: Song,
                      context: ModelContext) -> PieceTranscription? {
        guard let loop = song.loops.first(where: { $0.uid == uid }), let before = loop.transcription,
              SongMapCopy.isTheMaps(standing(of: loop)) else { return nil }
        var moved = SongMapCopy.shifted(before, by: beats, within: (loop.startSeconds, loop.endSeconds), grid: grid)
        guard !moved.taps.isEmpty, moved.taps != before.taps else { return nil }
        let now = Date.now
        moved.changedAt = now
        moved.copiedAt = now
        loop.transcription = moved
        context.saveOrLog()
        return before
    }

    /// Undo for a shift: the piece as it was, stamp and all.
    static func restore(_ piece: PieceTranscription, to uid: UUID, in song: Song, context: ModelContext) {
        song.loops.first { $0.uid == uid }?.transcription = piece
        context.saveOrLog()
    }

    /// Remove a copy the map made (D5), while it's still the map's and isn't the loop the waveform is
    /// playing. A routine saved in the review's own context, and a practice run, can be missing from the
    /// loop's relationships, so both are fetched first, and a fetch that fails keeps the copy: it can't show
    /// that nothing points at the loop. Whether it was removed.
    static func removeCopy(_ uid: UUID, held: UUID?, from song: Song, context: ModelContext) -> Bool {
        guard uid != held, let loop = song.loops.first(where: { $0.uid == uid }),
              SongMapCopy.isTheMaps(standing(of: loop)), !routineUses([uid], context: context) else { return false }
        // Every run, filtered here: an optional compared in a `#Predicate` can freeze the main thread.
        guard let runs = try? context.fetch(FetchDescriptor<PracticeRun>()),
              !runs.contains(where: { $0.unitUID == uid }) else { return false }
        takeBack([uid], from: song, context: context)
        return true
    }

    // MARK: - Put it together (D11)

    /// What Put it together writes before the routine opens: the command tempos the player gave, the
    /// backing switch for a line over its chords, and a loop for each joined stretch, in the order of
    /// `plan.joins`. Saved at once, since the review builds the routine in a context of its own and reads
    /// the store.
    static func prepare(_ plan: SongMapTogether.Plan, commands: [UUID: Double], in song: Song,
                        context: ModelContext) -> [Loop] {
        for (uid, command) in commands {
            song.loops.first { $0.uid == uid }?.promoteCommand(to: command)
        }
        if let backing = plan.backing { song.loops.first { $0.uid == backing }?.isBackingTrack = true }
        let joined = plan.joins.compactMap { join($0, in: song, context: context) }
        context.saveOrLog()
        return joined
    }

    /// A joined stretch: from its first part's start to its last part's end, at the slowest of their
    /// speeds and command tempos, typed to stay on their layer. It holds no piece: its parts hold the notes.
    private static func join(_ join: SongMapTogether.Join, in song: Song, context: ModelContext) -> Loop? {
        let parts = join.parts.compactMap { uid in song.loops.first { $0.uid == uid } }
        guard let first = parts.first, let last = parts.last, last.end > first.start else { return nil }
        let loop = Loop(name: join.name, start: first.start, end: last.end,
                        speed: parts.map(\.speed).min() ?? 1, repeats: 4)
        loop.commandTempo = parts.compactMap(\.commandTempo).min()
        let types = Set(parts.map(\.loopType))
        if join.layer == .chords {
            loop.loopType = .chords
        } else if types.count == 1, let type = types.first, type != .chords {
            loop.loopType = type
        }
        insert(loop, into: song, context: context)
        return loop
    }

    /// The routine, built in the review's own context (ADR 0111's flow), so nothing lands in Routines until
    /// Save. Each block runs at its loop's own length, as a block added by hand does. A loop that can't be
    /// found there is left out, as a planned block whose unit has gone is.
    static func routine(named name: String, runs: [SongMapTogether.Run], in context: ModelContext) -> Routine {
        let loops = (try? context.fetch(FetchDescriptor<Loop>())) ?? []
        let byUID = Dictionary(loops.map { ($0.uid, $0) }, uniquingKeysWith: { first, _ in first })
        let routine = Routine(name: name)
        context.insert(routine)
        var order = 0
        for run in runs {
            guard let loop = byUID[run.uid] else { continue }
            let item = run.mode == .improvise ? RoutineItem.improviseLoopItem(loop, order: order)
                : RoutineItem.item(loop, kind: .focused, order: order)
            item.routine = routine
            context.insert(item)
            order += 1
        }
        return routine
    }

    /// Whether a saved routine has a block on any of these loops: once one does, they're its blocks, and
    /// Undo no longer takes them back. Fetched, not read off the loops, whose relationships don't hear of a
    /// save made in another context. A fetch that fails answers yes, since both callers then take nothing
    /// back: Remove copy keeps the copy, and Undo isn't offered.
    static func routineUses(_ uids: Set<UUID>, context: ModelContext) -> Bool {
        guard let items = try? context.fetch(FetchDescriptor<RoutineItem>()) else { return true }
        return items.contains { item in item.loop.map { uids.contains($0.uid) } ?? false }
    }

    private static func insert(_ loop: Loop, into song: Song, context: ModelContext) {
        context.insert(loop)
        loop.song = song
    }
}
