import Foundation
import SwiftData

// The library half of a restore: songs and everything they cascade to, drills, saved chords, and the
// reference links all three own. See `ArchiveRestoreWriter` for the rules these follow.

@MainActor
extension ArchiveRestoreWriter {

    /// The song's grid as the record stored it: the corrections (ADR 0154), the beat map (ADR 0281,
    /// optional in the record because the format predates it), the meter and the gridlines switch.
    private static func restoreGrid(_ record: SongRecord, to song: Song) {
        song.extraDownbeatSeconds = record.extraDownbeatSeconds
        song.beatTimes = record.beatTimes ?? []
        song.beatsPerBar = record.beatsPerBar
        song.noteValue = record.noteValue
        song.showsGridlines = record.showsGridlines
    }

    /// Songs, with their loops, markers and links.
    ///
    /// **The audio does not come back, and cannot.** `SongRecord.audioFileName` names a file the
    /// archive deliberately does not carry — the player's own imported media, which they still have,
    /// and which would multiply the size of a file whose point is the writing. So the name is
    /// restored and the song arrives needing a relink (ADR 0152), with its loops, markers, tempo grid
    /// and every word written about it intact. `RestorePlan.songsNeedingRelink` is what says so before
    /// the restore rather than after.
    ///
    /// `bookmark` is not restored either, and there is nothing to restore: it is installation-scoped
    /// and was never exported, which is the reason ADR 0148 keeps owned copies in the first place.
    static func addSongs(_ records: [SongRecord],
                         existing: RestoreExistingKeys,
                         into landing: inout RestoredLibrary,
                         resolver: inout RestoreResolver) {
        for record in records where !existing.songSourceIDs.contains(record.sourceID) {
            guard resolver.songs[record.sourceID] == nil else { continue }
            let song = Song(title: record.title,
                            artist: record.artist,
                            album: record.album,
                            genre: record.genre,
                            year: record.year,
                            key: record.key,
                            bpm: record.bpm,
                            preciseBPM: record.preciseBPM,
                            downbeatSeconds: record.downbeatSeconds,
                            collections: record.collections,
                            comment: record.comment,
                            duration: record.duration,
                            dateAdded: record.dateAdded,
                            lastPracticed: record.lastPracticed,
                            ref: SongRef(id: record.sourceID, source: .localFile, bookmark: nil),
                            audioFileName: record.audioFileName)
            // Raw, not through `SongRef`. `Song.init` writes `ref.source.rawValue`, and `SongRef.Source`
            // resolves unknown values to `.localFile` — so routing an unrecognised source through the
            // typed initialiser would rewrite it as it landed. The same rule as every other enum
            // column here, and the reason the `ref:` above passes a placeholder source rather than a
            // decoded one.
            song.sourceRaw = record.sourceRaw
            restoreGrid(record, to: song)
            song.pitchShift = record.pitchShift ?? 0   // ADR 0305 D4; absent in a file from before it
            song.lastPracticedSpeed = record.lastPracticedSpeed
            song.loops = record.loops.map { saved in
                let made = loop(from: saved)
                // Through the resolver, like a drill's (ADR 0216 D7): a skill that folded onto a
                // same-named one already here is named by that row.
                made.skillIDs = resolver.skillIDs(saved.skillIDs ?? [])
                return made
            }
            song.markers = record.markers.map {
                let marker = Marker(seconds: $0.seconds, label: $0.label)
                marker.uid = $0.uid
                marker.startsSection = $0.startsSection ?? false
                marker.sameAsUID = $0.sameAsUID
                return marker
            }
            song.references = references(record.references)
            // The mark comes home with the loop id it was tagged with (ADR 0205). It resolves because
            // `loop(from:)` below preserves the loop's own `uid` — and when it does not resolve, the
            // snag is still right: it outlives its loop by design (ADR 0200).
            song.snags = record.snags.map { made in
                let snag = Snag(markedAt: made.markedAt,
                                seconds: made.seconds,
                                speed: made.speed,
                                loopUID: made.loopUID,
                                markedWhileNaming: made.markedWhileNaming)
                snag.uid = made.uid
                return snag
            }

            landing.songs.append(song)
            resolver.songs[record.sourceID] = song
            for made in song.loops { resolver.loops[made.uid] = made }
        }
    }

    /// One loop, with the `uid` the file gave it.
    ///
    /// **The uid is preserved rather than minted**, which is D1's whole asymmetry: these are the
    /// player's own rows coming home, and the journal entries and takes that point at this loop point
    /// at *this* uid. Minting a new one would restore a library in which nothing written about a loop
    /// still found it.
    private static func loop(from record: LoopRecord) -> Loop {
        let made = Loop(name: record.name, start: record.start, end: record.end,
                        speed: record.speed, repeats: record.repeats)
        made.uid = record.uid
        made.loopTypeRaw = record.loopTypeRaw
        made.tags = record.tags
        made.isFavorite = record.isFavorite
        made.isBackingTrack = record.isBackingTrack
        made.lastPracticedSpeed = record.lastPracticedSpeed
        // Mastery, focus and the measured command tempo all cross. The receive door drops exactly
        // these (D5) because they are a stranger's achievement; a restore is the same player's own,
        // and dropping them would make a backup lose the record of how far they had got.
        made.mastery = record.mastery
        made.masteryAtSpeed = record.masteryAtSpeed
        made.previousMastery = record.previousMastery
        made.focus = record.focus
        made.commandTempo = record.commandTempo
        made.targetSpeedOverride = record.targetSpeedOverride
        made.automatorEnabled = record.automatorEnabled
        made.automatorTargetSpeed = record.automatorTargetSpeed
        made.automatorStepCount = record.automatorStepCount
        made.automatorLoopsPerStep = record.automatorLoopsPerStep
        made.rampWarmupSteps = record.rampWarmupSteps
        made.rampReachSteps = record.rampReachSteps
        made.rampBackoffSteps = record.rampBackoffSteps
        made.rampRepsPerStep = record.rampRepsPerStep
        made.rampDwellIntervals = record.rampDwellIntervals
        made.includeBackoff = record.includeBackoff
        made.backoffSpeedOverride = record.backoffSpeedOverride
        // The phase shape (ADR 0221 D8). A missing key reads as the model's own default, the shape the
        // loop had before 0221; the holds stay in intervals of the `rampRepsPerStep` restored above,
        // so `runShape` folds them exactly as it would have on the phone that wrote the file.
        made.includeWarmup = record.includeWarmup ?? true
        made.includeReach = record.includeReach ?? true
        made.rampWarmupHold = record.rampWarmupHold ?? 1
        made.rampReachHold = record.rampReachHold ?? 1
        made.rampBackoffHold = record.rampBackoffHold ?? 1
        made.colorIndex = record.colorIndex
        made.customColorHex = record.customColorHex
        made.transcription = record.transcription   // the player's own piece (ADR 0225); absent reads as none
        made.keptTranscriptions = record.keptTranscriptions ?? []   // its earlier versions (ADR 0233)
        made.repeatsToSectionEnd = record.repeatsToSectionEnd ?? false
        made.repeatsTo = record.repeatsTo
        made.references = references(record.references)
        made.spanChanges = record.spanChanges.map { made in
            let change = LoopSpanChange(changedAt: made.changedAt,
                                        start: made.start, end: made.end,
                                        previousStart: made.previousStart, previousEnd: made.previousEnd,
                                        speed: made.speed,
                                        songDuration: made.songDuration)
            change.uid = made.uid
            return change
        }
        return made
    }

    /// Drills, whole — history included.
    ///
    /// The mirror image of `ReceivedRoutineBuilder.exercise(from:)`, and the difference is the point.
    /// That one drops `mastery`, `lastPracticed`, `isFavorite`, `presetSlug`, `commandTempo` and
    /// `linkedSongIDs` because a teacher's achievement must not arrive wearing the receiver's name
    /// (D5, ADR 0070). This one keeps every one of them, because they are the player's own and a
    /// backup that quietly reset a year of mastery would be worse than no backup.
    /// Mint a marker for each empty folder the archive carried (ADR 0210 D4), skipping the paths the
    /// library already has. Case-insensitive, like every other folder comparison — two markers whose
    /// paths differ only in case are one folder drawn twice.
    ///
    /// Only *empty* folders are here. Everything else is implied by its members' paths, which landed
    /// with the exercises and routines above.
    static func addFolderMarkers(_ paths: [String],
                                 existing: RestoreExistingKeys,
                                 into landing: inout RestoredLibrary) {
        var seen = existing.folderPaths
        for path in paths {
            let canonical = FolderPath.canonical(path)
            guard !canonical.isEmpty, seen.insert(canonical.lowercased()).inserted else { continue }
            landing.folders.append(PracticeFolder(path: canonical))
        }
    }

    /// References kept for later (ADR 0264 D7), landing with no owner, as they left. A uid the library
    /// already has is skipped, filed or not, which is D6's rule that nothing is overwritten: a
    /// reference filed since the export stays where the player filed it. A uid repeated inside the file
    /// lands once.
    static func addUnfiledReferences(_ records: [ReferenceLinkRecord],
                                     existing: RestoreExistingKeys,
                                     into landing: inout RestoredLibrary) {
        var seen = existing.referenceUIDs
        let fresh = records.filter { seen.insert($0.uid).inserted }
        landing.unfiledReferences.append(contentsOf: references(fresh))
    }

    static func addExercises(_ records: [ExerciseRecord],
                             existing: RestoreExistingKeys,
                             into landing: inout RestoredLibrary,
                             resolver: inout RestoreResolver) {
        for record in records where !existing.exerciseUIDs.contains(record.uid) {
            guard resolver.exercises[record.uid] == nil else { continue }
            let drill = Exercise(name: record.name,
                                 currentTempo: record.currentTempo,
                                 targetTempo: record.targetTempo,
                                 beatsPerBar: record.beatsPerBar,
                                 noteValue: record.noteValue,
                                 accentBeats: record.accentBeats,
                                 notesPerBeat: record.notesPerBeat,
                                 templatePayload: templateData(record.template),
                                 rampStepBPM: record.rampStepBPM,
                                 rampIntervalCount: record.rampIntervalCount,
                                 dwellIntervals: record.dwellIntervals,
                                 includeBackoff: record.includeBackoff,
                                 rampReachSteps: record.rampReachSteps,
                                 rampBackoffSteps: record.rampBackoffSteps,
                                 backoffTempoOverride: record.backoffTempoOverride,
                                 tags: record.tags,
                                 notes: record.notes)
            drill.uid = record.uid
            drill.applyPhaseShape(from: record)
            drill.metronomeSetupPayload = templateData(record.metronomeSetup)   // the beat row (ADR 0325)
            // `?? []` is the whole cost of the field being optional (ADR 0210 D8): an archive
            // written before folders existed says nothing about them, which is not the same as
            // saying "no folders" — but for a restore the two land identically, and the alternative
            // was every one of those archives failing to decode at all.
            drill.folders = FolderPath.normalized(record.folders ?? [])
            // `?? []` for the same reason (ADR 0216 D2), and through the resolver so a skill the
            // player made that folded onto a same-named one already here is named by *that* row.
            drill.skillIDs = resolver.skillIDs(record.skillIDs ?? [])
            drill.dateAdded = record.dateAdded
            drill.lastPracticed = record.lastPracticed
            drill.isFavorite = record.isFavorite
            drill.presetSlug = record.presetSlug
            // A backup can be edited by hand, so the name meets the rule a received file's does (ADR 0356 D4).
            drill.receivedFrom = record.receivedFrom.map { ReceivedPracticeLimits.senderName($0) ?? "" }
            drill.targetTempoOverride = record.targetTempoOverride
            drill.commandTempo = record.commandTempo
            drill.commandNotesPerBeat = record.commandNotesPerBeat
            drill.mastery = record.mastery
            drill.masteryTempo = record.masteryTempo
            drill.masteryNotesPerBeat = record.masteryNotesPerBeat
            drill.previousMastery = record.previousMastery
            drill.awayFromInstrument = record.awayFromInstrument
            drill.clickEnabled = record.clickEnabled
            drill.clickBPM = record.clickBPM
            // The four enum columns, raw — see `ArchiveRestoreWriter`'s note on why a typed setter
            // would rewrite an unrecognised value as it landed.
            drill.templateRaw = record.templateRaw
            drill.instrumentRaw = record.instrumentRaw
            drill.subdivisionRaw = record.subdivisionRaw
            drill.rampIntervalUnitRaw = record.rampIntervalUnitRaw
            drill.references = references(record.references)

            landing.exercises.append(drill)
            resolver.exercises[record.uid] = drill
        }
    }

    /// Saved chords (ADR 0095). The voicing goes back into the opaque column it came out of.
    ///
    /// A chord whose blob will not re-encode is **skipped rather than landed empty**: `voicingData` is
    /// the whole of a saved chord, and a row with a name and no voicing is a shape the rest of the app
    /// has no reading for. Every other kind here degrades to a usable row; this one has nothing to
    /// degrade to.
    static func addSavedChords(_ records: [SavedChordRecord],
                               existing: RestoreExistingKeys,
                               into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.savedChordUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted else { continue }
            guard let voicing = record.voicing, let data = try? JSONEncoder().encode(voicing) else { continue }
            landing.savedChords.append(SavedChord(uid: record.uid, name: record.name,
                                                  createdAt: record.createdAt, voicingData: data))
        }
    }

    /// Saved progressions (ADR 0218 D10), on the saved chords' rule and for their reason: the steps are
    /// the whole of the row, so one whose payload will not re-encode is skipped rather than landed empty.
    static func addSavedProgressions(_ records: [SavedProgressionRecord],
                                     existing: RestoreExistingKeys,
                                     into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.savedProgressionUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted else { continue }
            guard let payload = record.payload, let data = try? JSONEncoder().encode(payload) else { continue }
            landing.savedProgressions.append(SavedProgression(uid: record.uid, name: record.name,
                                                              createdAt: record.createdAt, stepsData: data))
        }
    }

    /// Metronome presets (ADR 0346 D6), skipped by uid as every row is (ADR 0188 D6).
    static func addMetronomePresets(_ records: [MetronomePresetRecord],
                                    existing: RestoreExistingKeys,
                                    into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.metronomePresetUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted else { continue }
            landing.metronomePresets.append(metronomePreset(from: record))
        }
    }

    /// One preset from its record, **uninserted**: read the same way from a backup and from somebody else (ADR 0415 D4).
    static func metronomePreset(from record: MetronomePresetRecord) -> MetronomePreset {
        let preset = MetronomePreset(uid: record.uid, name: record.name, createdAt: record.createdAt)
        preset.bpm = record.bpm
        preset.beatsPerBar = record.beatsPerBar
        preset.noteValue = record.noteValue
        preset.accentBeats = record.accentBeats
        preset.metronomeSetupPayload = templateData(record.metronomeSetup)
        return preset
    }

    /// Written tabs (ADR 0235 D8), on the saved progressions' rule: the notes are the whole of the row, so
    /// one whose payload won't read as a tab is skipped rather than landed empty. A note of a kind this
    /// build can't read still lands, as an unnamed note (`WrittenTabPayload`).
    static func addWrittenTabs(_ records: [WrittenTabRecord],
                               existing: RestoreExistingKeys,
                               into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.writtenTabUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted else { continue }
            guard let payload = record.payload, let data = try? JSONEncoder().encode(payload),
                  WrittenTabPayload.decoded(from: data) != nil else { continue }
            landing.writtenTabs.append(WrittenTab(uid: record.uid, title: record.title, createdAt: record.createdAt,
                                                  changedAt: record.changedAt, tabData: data))
        }
    }

    /// Reference links, with their uids and their attachment names intact.
    ///
    /// **D7's leaf-name rewrite does not apply on this door, and the reason is worth stating.** D7
    /// argues that a new uid forces `attachmentFileName` to be rewritten, because attachments are
    /// `<uid>.<ext>` in one flat directory. That is the *receive* door's problem: it mints uids (D1).
    /// A restore preserves them, so the leaf name is unchanged, and a name that collided would mean a
    /// uid that collided — which the owner's skip has already handled by not building this row at all.
    /// Two rows naming one file are not a collision: they are one file attached in two places (ADR 0264
    /// D3), written once because the names are gathered into a set (`referencedAttachmentNames`).
    ///
    /// D7's other half applies in full, and is `ArchiveRestoreFiles`': the row is written before the
    /// file, because ADR 0182's sweep defines an orphan as a file with no row and *Reclaim space* is a
    /// button the player can press at any moment.
    static func references(_ records: [ReferenceLinkRecord]) -> [ReferenceLink] {
        records.map { record in
            let link = ReferenceLink(uid: record.uid,
                                     title: record.title,
                                     note: record.note,
                                     urlString: record.urlString,
                                     attachmentFileName: record.attachmentFileName ?? "",
                                     order: record.order,
                                     dateAdded: record.dateAdded)
            link.kindRaw = record.kindRaw
            return link
        }
    }

    /// A drill's authored content, back in the opaque column. Re-encoded with a plain `JSONEncoder`
    /// because that is what wrote it — `ArchiveCoding`'s date strategy governs the archive's own
    /// timestamps, not a nested blob that has none.
    static func templateData(_ value: JSONValue?) -> Data? {
        guard let value else { return nil }
        return try? JSONEncoder().encode(value)
    }
}
