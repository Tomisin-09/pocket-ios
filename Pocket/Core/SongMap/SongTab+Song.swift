import Foundation

extension Song {
    /// How this song's notes are spelled: as the key you hear them in spells them, or your own preference
    /// when the song has no key (ADR 0123, 0305 D5).
    var heardSpelling: NoteSpelling {
        NoteSpelling.forMusicalKey(heardKey) ?? AppSettings.accidentalPreference
    }
}

extension SongTab {
    /// A song's tab, drawn from its loops as the map draws it (ADR 0232 D10), for the panel beside an iPad's
    /// song player (ADR 0386). `hiding` holds the loops and markers whose delete is waiting out its Undo (ADR
    /// 0125): they're gone from the rest of that screen, so they're gone from here.
    static func drawn(from song: Song, hiding: Set<UUID> = []) -> SongTab {
        var input = SongMapInput(song: song)
        input.loops.removeAll { hiding.contains($0.uid) }
        input.markers.removeAll { hiding.contains($0.uid) }
        return SongTabLayout.build(SongMapLayout.build(input), spelling: song.heardSpelling)
    }

    /// How many loops have something drawn on the tab.
    var loopCount: Int { Set(sections.flatMap(\.rows).flatMap(\.pieces)).count }
}
