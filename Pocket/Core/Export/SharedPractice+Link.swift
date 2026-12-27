import Foundation

extension SharedPractice {
    /// The same practice, with the parts that only cost length made short: ids that only join one part of it to
    /// another are numbered from 1, every date is the day it was sent, every time is to the millisecond. Nothing a
    /// receive reads is lost. **The routine's own id and each song's stay whole**: they are what the sender's phone
    /// would know them by if they ever came back.
    func readyForLink() -> SharedPractice {
        var ids = LinkIDs()
        var link = self
        link.exportedAt = Date(timeIntervalSince1970: exportedAt.timeIntervalSince1970.rounded(.down))
        link.songs = songs?.map { ids.song($0) }
        link.exercises = exercises.map { drill in
            var drill = drill
            drill.uid = ids.short(drill.uid)
            drill.dateAdded = link.exportedAt
            return drill
        }
        link.routine = routine.map { ids.routine($0, sent: link.exportedAt) }
        link.placeholders = placeholders.map { SharedBlockPlaceholder(itemUID: ids.short($0.itemUID), label: $0.label) }
        link.savedChords = savedChords?.map { record in
            var chord = record
            (chord.uid, chord.createdAt) = (ids.short(record.uid), link.exportedAt)
            return chord
        }
        link.savedProgressions = savedProgressions?.map { record in
            var progression = record
            (progression.uid, progression.createdAt) = (ids.short(record.uid), link.exportedAt)
            return progression
        }
        link.writtenTabs = writtenTabs?.map { record in
            var tab = record
            (tab.uid, tab.createdAt, tab.changedAt) = (ids.short(record.uid), link.exportedAt, link.exportedAt)
            return tab
        }
        link.metronomePresets = metronomePresets?.map { record in
            var preset = record
            (preset.uid, preset.createdAt) = (ids.short(record.uid), link.exportedAt)
            return preset
        }
        return link
    }
}

private struct LinkIDs {
    private var given: [UUID: UUID] = [:]

    mutating func short(_ uid: UUID) -> UUID {
        if let known = given[uid] { return known }
        let number = given.count + 1
        let high = UInt8(truncatingIfNeeded: number >> 8), low = UInt8(truncatingIfNeeded: number)
        let small = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, high, low))
        given[uid] = small
        return small
    }

    mutating func song(_ record: SongRecord) -> SongRecord {
        var song = record
        song.duration = record.duration.rounded(toPlaces: 3)
        song.preciseBPM = record.preciseBPM?.rounded(toPlaces: 4)
        song.downbeatSeconds = record.downbeatSeconds?.rounded(toPlaces: 3)
        song.extraDownbeatSeconds = record.extraDownbeatSeconds.map { $0.rounded(toPlaces: 3) }
        song.beatTimes = record.beatTimes?.map { $0.rounded(toPlaces: 3) }
        song.markers = record.markers.map { mark in
            var mark = mark
            mark.uid = short(mark.uid)
            mark.seconds = mark.seconds.rounded(toPlaces: 3)
            mark.sameAsUID = mark.sameAsUID.map { short($0) }
            return mark
        }
        song.loops = record.loops.map { loop in
            var loop = loop
            loop.uid = short(loop.uid)
            loop.start = loop.start.rounded(toPlaces: 6)
            loop.end = loop.end.rounded(toPlaces: 6)
            // A section's marker, by its id, or a word (`SongMap.RepeatsTo`).
            if let stored = loop.repeatsTo, let marker = UUID(uuidString: stored) {
                loop.repeatsTo = short(marker).uuidString
            }
            return loop
        }
        return song
    }

    mutating func routine(_ record: RoutineRecord, sent: Date) -> RoutineRecord {
        var routine = record
        routine.dateAdded = sent
        routine.items = record.items.map { block in
            var block = block
            block.uid = short(block.uid)
            block.exerciseUID = block.exerciseUID.map { short($0) }
            block.loopUID = block.loopUID.map { short($0) }
            return block
        }
        return routine
    }
}

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let scale = pow(10.0, Double(places))
        return (self * scale).rounded() / scale
    }
}
