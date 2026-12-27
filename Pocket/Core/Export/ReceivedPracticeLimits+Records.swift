import Foundation

/// The limits applied to each record a shared file carries (ADR 0356). Each function returns its
/// record with every field the receive door reads held to its range; a field the door never reads (the
/// sender's mastery, their references, a loop's piece) is left alone, since nothing past here looks
/// at it.
extension ReceivedPracticeLimits {

    /// The whole payload, held. Everything a receive shows or builds reads what this returns.
    static func applied(to payload: SharedPractice) -> SharedPractice {
        var held = payload
        held.appVersion = appVersion(payload.appVersion)
        held.senderName = senderName(payload.senderName)
        held.routine = payload.routine.map(routine)
        held.exercises = payload.exercises.prefix(mostExercises).map(exercise)
        held.placeholders = payload.placeholders.prefix(mostBlocks).map { placeholder in
            SharedBlockPlaceholder(itemUID: placeholder.itemUID, label: line(placeholder.label))
        }
        held.songs = payload.songs.map { songs in songs.prefix(mostSongs).map(song) }
        held.minutes = payload.minutes.map { Self.held($0, 1...1_440) }
        held.savedChords = payload.savedChords?.prefix(1).map(chord)
        held.savedProgressions = payload.savedProgressions?.prefix(1).map(progression)
        held.writtenTabs = payload.writtenTabs?.prefix(1).map(tab)
        held.metronomePresets = payload.metronomePresets?.prefix(1).map(preset)
        return held
    }

    // MARK: - A song

    /// A loop is never narrower than this fraction of its song. Only a loop that ends where it starts
    /// is widened to it; one any editor made is left as it is.
    static let narrowestLoop = 0.001

    static func song(_ record: SongRecord) -> SongRecord {
        var song = record
        song.sourceID = line(record.sourceID)
        song.title = line(record.title)
        song.artist = line(record.artist)
        song.album = line(record.album)
        song.genre = line(record.genre)
        song.key = line(record.key, longest: longestTag)
        song.comment = text(record.comment)
        song.duration = held(record.duration, 0...longestSong, otherwise: 0)
        // A length of 0 is the file not saying; its times are then held to the longest a song can be.
        let inSong = 0...(song.duration > 0 ? song.duration : longestSong)
        song.bpm = record.bpm.map { held($0, tempo) }
        song.preciseBPM = held(record.preciseBPM, Double(tempo.lowerBound)...Double(tempo.upperBound))
        song.downbeatSeconds = held(record.downbeatSeconds, inSong)
        song.extraDownbeatSeconds = record.extraDownbeatSeconds.prefix(mostMarkers).compactMap { held($0, inSong) }
        song.beatTimes = beatTimes(record.beatTimes, within: inSong)
        song.beatsPerBar = held(record.beatsPerBar, beatsPerBar)
        song.noteValue = noteValues.contains(record.noteValue) ? record.noteValue : 4
        song.pitchShift = record.pitchShift.map { held($0, pitchShift) }
        song.markers = record.markers.prefix(mostMarkers).map { marker($0, within: inSong) }
        song.loops = record.loops.prefix(mostLoops).map(loop)
        return song
    }

    /// A beat map whole, in order, or none: one with a beat outside the song, or more beats than the
    /// grid can draw, is dropped rather than cut (`mostBeats`).
    static func beatTimes(_ times: [TimeInterval]?, within song: ClosedRange<Double>) -> [TimeInterval]? {
        guard let times else { return nil }
        guard times.count <= mostBeats, times.allSatisfy({ $0.isFinite && song.contains($0) }) else { return nil }
        return times.sorted()
    }

    static func marker(_ record: MarkerRecord, within song: ClosedRange<Double>) -> MarkerRecord {
        var marker = record
        marker.seconds = held(record.seconds, song, otherwise: 0)
        marker.label = line(record.label)
        return marker
    }

    static func loop(_ record: LoopRecord) -> LoopRecord {
        var loop = record
        loop.name = line(record.name)
        let ends = [held(record.start, songFraction, otherwise: 0), held(record.end, songFraction, otherwise: 1)]
            .sorted()
        loop.start = ends[0]
        loop.end = ends[1] > ends[0] ? ends[1] : min(1, ends[0] + narrowestLoop)
        if loop.end <= loop.start { loop.start = max(0, loop.end - narrowestLoop) }
        loop.speed = held(record.speed, speed, otherwise: 1)
        loop.repeats = held(record.repeats, loopRepeats)
        loop.loopTypeRaw = line(record.loopTypeRaw, longest: longestTag)
        loop.tags = tags(record.tags)
        loop.targetSpeedOverride = held(record.targetSpeedOverride, speed)
        loop.backoffSpeedOverride = held(record.backoffSpeedOverride, speed)
        loop.automatorTargetSpeed = held(record.automatorTargetSpeed, speed, otherwise: loop.speed)
        loop.automatorStepCount = held(record.automatorStepCount, automatorSteps)
        loop.automatorLoopsPerStep = held(record.automatorLoopsPerStep, automatorLoopsPerStep)
        loop.rampWarmupSteps = held(record.rampWarmupSteps, rampSteps)
        loop.rampReachSteps = held(record.rampReachSteps, rampSteps)
        loop.rampBackoffSteps = held(record.rampBackoffSteps, rampSteps)
        loop.rampRepsPerStep = held(record.rampRepsPerStep, loopHold)
        loop.rampDwellIntervals = held(record.rampDwellIntervals, loopHold)
        loop.rampWarmupHold = record.rampWarmupHold.map { held($0, loopHold) }
        loop.rampReachHold = record.rampReachHold.map { held($0, loopHold) }
        loop.rampBackoffHold = record.rampBackoffHold.map { held($0, loopHold) }
        loop.customColorHex = record.customColorHex.flatMap { $0.count <= 9 ? $0 : nil }
        loop.repeatsTo = record.repeatsTo.map { line($0) }
        return loop
    }

    // MARK: - A drill

    static func exercise(_ record: ExerciseRecord) -> ExerciseRecord {
        var drill = record
        drill.name = line(record.name)
        drill.notes = text(record.notes)
        drill.tags = tags(record.tags)
        drill.skillIDs = record.skillIDs.map { ids in ids.prefix(mostSkills).map { line($0, longest: longestTag) } }
        drill.currentTempo = held(record.currentTempo, tempo)
        drill.targetTempo = held(record.targetTempo, tempo)
        drill.targetTempoOverride = record.targetTempoOverride.map { held($0, tempo) }
        drill.backoffTempoOverride = record.backoffTempoOverride.map { held($0, tempo) }
        drill.clickBPM = held(record.clickBPM, tempo)
        drill.beatsPerBar = held(record.beatsPerBar, beatsPerBar)
        drill.noteValue = noteValues.contains(record.noteValue) ? record.noteValue : 4
        drill.accentBeats = Array(Set(record.accentBeats.filter { (0..<drill.beatsPerBar).contains($0) })).sorted()
        drill.notesPerBeat = record.notesPerBeat.map { held($0, notesPerBeat) }
        drill.rampStepBPM = held(record.rampStepBPM, rampStepBPM)
        drill.rampIntervalCount = held(record.rampIntervalCount, rampIntervalBars)
        drill.dwellIntervals = held(record.dwellIntervals, drillHold)
        drill.rampWarmupSteps = record.rampWarmupSteps.map { held($0, rampSteps) }
        drill.rampReachSteps = held(record.rampReachSteps, rampSteps)
        drill.rampBackoffSteps = held(record.rampBackoffSteps, rampSteps)
        drill.rampWarmupHold = record.rampWarmupHold.map { held($0, drillHold) }
        drill.rampReachHold = record.rampReachHold.map { held($0, drillHold) }
        drill.rampBackoffHold = record.rampBackoffHold.map { held($0, drillHold) }
        // Stored raw, so a later build's value survives (ADR 0188); a real one is a word, not a page.
        drill.templateRaw = line(record.templateRaw, longest: longestTag)
        drill.instrumentRaw = line(record.instrumentRaw, longest: longestTag)
        drill.subdivisionRaw = line(record.subdivisionRaw, longest: longestTag)
        drill.rampIntervalUnitRaw = line(record.rampIntervalUnitRaw, longest: longestTag)
        drill.template = content(record.template)
        drill.metronomeSetup = content(record.metronomeSetup)
        return drill
    }

    // MARK: - A routine

    static func routine(_ record: RoutineRecord) -> RoutineRecord {
        var routine = record
        routine.name = line(record.name)
        routine.notes = text(record.notes)
        routine.items = record.items.prefix(mostBlocks).map(block)
        return routine
    }

    static func block(_ record: RoutineItemRecord) -> RoutineItemRecord {
        var block = record
        block.kindRaw = line(record.kindRaw, longest: longestTag)
        block.loopRunModeRaw = line(record.loopRunModeRaw, longest: longestTag)
        block.reps = held(record.reps, blockReps)
        block.plannedMinutes = record.plannedMinutes.map { held($0, blockMinutes) }
        block.songSourceID = record.songSourceID.map { line($0) }
        block.orphanLabel = record.orphanLabel.map { line($0) }
        return block
    }

    // MARK: - A chord, a progression, a tab

    /// Only the names are held here (ADR 0394 D3). What each one is made of is held where it's decoded.
    static func chord(_ record: SavedChordRecord) -> SavedChordRecord {
        var chord = record
        chord.name = name(record.name)
        return chord
    }

    static func progression(_ record: SavedProgressionRecord) -> SavedProgressionRecord {
        var progression = record
        progression.name = name(record.name)
        return progression
    }

    static func tab(_ record: WrittenTabRecord) -> WrittenTabRecord {
        var tab = record
        tab.title = name(record.title)
        return tab
    }

    /// A metronome preset's tempo and bar, as a drill's are held, and its name to the length one is given here. Its band is
    /// read, or refused, by `ReceivedToolkitBuilder.preset`, and so is its note value: made a 4, one this build hasn't got
    /// would open as a meter nobody sent.
    static func preset(_ record: MetronomePresetRecord) -> MetronomePresetRecord {
        var preset = record
        preset.name = MetronomePreset.committedName(line(record.name))
        preset.bpm = held(record.bpm, tempo)
        preset.beatsPerBar = held(record.beatsPerBar, beatsPerBar)
        preset.accentBeats = Array(Set(record.accentBeats.filter { (0..<preset.beatsPerBar).contains($0) })).sorted()
        return preset
    }

    /// A tab's own words: what its sections are called, and the end of a chord's name.
    static func words(in tab: WrittenTabPayload) -> WrittenTabPayload {
        var tab = tab
        tab.sections = tab.sections?.map { section in
            var section = section
            section.name = name(section.name)
            return section
        }
        tab.labels = tab.labels.map { label in
            guard case let .chord(root, suffix) = label else { return label }
            return .chord(root: root, suffix: line(suffix, longest: longestTag))
        }
        return tab
    }

    /// One line, with nothing blank at either end.
    static func name(_ text: String) -> String { line(text).trimmingCharacters(in: .whitespacesAndNewlines) }
}
