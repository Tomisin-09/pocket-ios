import Foundation

/// The words the neck editor says that depend on what it's for (ADR 0235 D3): naming a recording, where a
/// note is what you **heard**, or writing a tab, where it's what you **play**. Everything else it says is
/// the same for both. Name the notes' words are kept byte for byte (`NeckEditorVoiceTests`).
struct NeckEditorVoice: Equatable, Sendable {
    /// Which editor speaks this way, never shown: what keeps the Names switch apart per editor, if it ever is
    /// (`AppSettings.neckNamesShared`, ADR 0336 D7).
    let id: String
    /// A note that started inside itself: *Started at fret 5, heard as one note.*
    let asOneNote: String
    /// A join from the note before: *From note 3 (G5), heard as two notes.*
    let asTwoNotes: String
    /// The offer to move a join from the note before inside this note, for one note.
    let oneNoteOffer: String
    /// The same for a chord hammered on or pulled off, whose strings are told one at a time (ADR 0420 D1).
    let shapeOffer: String
    /// Said after why a note can't join the one before, for one note.
    let startedElsewhere: String
    /// The same, for a shape: one of its notes, or all of them, can start elsewhere (ADR 0252 D1).
    let shapeStartedElsewhere: String
    /// The ⓘ beside *Into it*.
    let intoInfo: String
    /// The ⓘ beside *Chords*.
    let chordsInfo: String
    /// What the tap before is when nothing's there: *Note 6 isn't named yet*, or in a drill, where an empty
    /// slot is a rest written on purpose, *Note 6 is a rest* (ADR 0336 D2).
    var emptyBefore = "isn’t named yet"

    static let naming = NeckEditorVoice(
        id: "naming",
        asOneNote: "heard as one note",
        asTwoNotes: "heard as two notes",
        oneNoteOffer: "Heard as one note?",
        shapeOffer: "Heard as one?",
        startedElsewhere: " Heard as one note that started elsewhere? Pick how.",
        shapeStartedElsewhere: " Did any of its notes start elsewhere? Pick how.",
        intoInfo: NamingInfo.into,
        chordsInfo: NamingInfo.chords)

    static let writing = NeckEditorVoice(
        id: "writing",
        asOneNote: "as one note",
        asTwoNotes: "as two notes",
        oneNoteOffer: "Write it as one note?",
        shapeOffer: "Write it as one?",
        startedElsewhere: " One note that starts elsewhere? Pick how.",
        shapeStartedElsewhere: " Do any of its notes start elsewhere? Pick how.",
        intoInfo: WritingInfo.into,
        chordsInfo: WritingInfo.chords)

    /// Draw your own (ADR 0336 D1): a join comes only from the note before, since a drill has no lead-ins,
    /// so there's no "starts elsewhere" to offer.
    static let drawing = NeckEditorVoice(
        id: "drawing",
        asOneNote: "as one note",
        asTwoNotes: "as two notes",
        oneNoteOffer: "",
        shapeOffer: "",
        startedElsewhere: "",
        shapeStartedElsewhere: "",
        intoInfo: DrawingInfo.into,
        chordsInfo: "",
        emptyBefore: "is a rest")
}

/// What each owner's neck offers under it (ADR 0336 D1). Name the notes and the tab writer offer all of it;
/// Draw your own plays one note a slot, so it leaves out *Chords*, the ✕s and lead-ins inside a note, and a
/// release join; its notes carry *Bend* and *Vibrato* (D6), and *Slide off* (ADR 0420 D4).
struct NeckEditorParts: Equatable, Sendable {
    /// *Chords*, more than one note a tap.
    var chords = true
    /// The ✕ beside each string, a muted note.
    var mutes = true
    /// A start inside a note, heard or written as one: a grace note, a slide from nowhere.
    var leadIns = true
    /// *Bend*, *Vibrato* and *Slide off*, with a bend's *Pre-bend* and *Release* (ADR 0288).
    var bends = true
    /// *Into it*'s *Release*: a bend held on the tap before, let down on this one (ADR 0296).
    var releaseJoins = true

    static let all = NeckEditorParts()
    /// Draw your own (ADR 0336 D1, D6): one note a slot, so no chords, ✕s or lead-ins, and no release join,
    /// which a stored drill note has no field for. A bend let down is the bent note's own *Release*.
    static let drawing = NeckEditorParts(chords: false, mutes: false, leadIns: false, bends: true,
                                         releaseJoins: false)
}

/// Which part of the editor one `NeckNoteEditor` draws (ADR 0337 D5). Name the notes and the writer draw it
/// whole. Draw your own draws it twice, the neck and then the marks, with its row between them, so a tap on
/// the neck shows up just under it and the marks sit under the note they change. The editor holds no state of
/// its own, so its two halves can't disagree.
enum NeckEditorPiece: Equatable, Sendable {
    /// The neck and everything under it.
    case whole
    /// The instrument row and the board, and what's said about the note in hand.
    case neck
    /// *Into it*, *Bend* and *Vibrato*, on their own.
    case marks

    var drawsNeck: Bool { self != .marks }
    var drawsMarks: Bool { self != .neck }
}

/// What the ⓘ beside *Into it* says in Draw your own (ADR 0336 D5).
enum DrawingInfo {
    static let into =
        "How you get to this note from the note before: picked, a hammer-on or pull-off (fretted from a "
        + "lower or higher fret on the same string, without picking it), or a slide. The note before has to "
        + "be on the same string at another fret.\n\nIn a Legato drill the hammer-ons and pull-offs are "
        + "worked out for you. Change one here, or choose Picked to pick that note."
}

/// What the ⓘ beside *Chords* and *Into it* say in the tab writer: Name the notes' words, less what's about
/// hearing and By ear.
enum WritingInfo {
    static let chords =
        "One tap can hold more than one note: a double-stop, a triad or a whole chord, one note per "
        + "string, as in My chords. Turn Chords on, then tap the other strings. Tap a note twice to take it "
        + "out. Bend and vibrato go on the ringed note, a slide off on the whole chord, and the neck names "
        + "what you placed.\n\nThe ✕ beside "
        + "each string is a muted note: struck, with no pitch, as tab writes x. With Chords on, ✕s go into "
        + "the chord. (In My chords, ✕ means a string isn't played; here an unplayed string just has "
        + "nothing on it.)"
    static let into =
        "How you get to this note: picked, a hammer-on or pull-off (fretted from a lower or higher fret on "
        + "the same string, without picking it), or a slide.\n\nFrom the note before? It joins from that "
        + "note. One note that starts elsewhere, like a grace note? Pick how it starts, then tap the fret it "
        + "comes from; a slide can also come in From below or From above.\n\nA bend held, then let down "
        + "as a note of its own? Choose Release on that note: it goes where the bend was. Let straight back "
        + "down, it's one note: turn on Release under Bend.\n\nIn a chord, a hammer-on or "
        + "pull-off moves the note on the string you tap, and the rest is held. If another string moves too, "
        + "say so under it, then tap where that one starts. If the whole chord moves together, say that "
        + "instead. A slide moves the whole chord.\n\nTo hammer one string out of a chord that's still "
        + "ringing, write only that string as the next note. The tab reads the same either way."
}

/// What the ⓘ beside *Chords* and *Into it* say (ADR 0227 D4, D5; 0230, 0252, 0296, 0420), kept together so the two
/// read as one voice.
enum NamingInfo {
    static let chords =
        "One tap can hold more than one note: a double-stop, a triad or a whole chord, one note per "
        + "string, as in My chords. Turn Chords on, then tap the other strings. Tap a note twice to take it "
        + "out. Bend and vibrato go on the ringed note, a slide off on the whole chord, and the neck names "
        + "what you placed. A chord you "
        + "heard but didn't play is named on By ear.\n\nThe ✕ beside each string is a muted note: struck, "
        + "with no pitch, as tab writes x. With Chords on, ✕s go into the chord, and a click you heard but "
        + "can't place is Muted on By ear. (In My chords, ✕ means a string isn't played; here an unplayed "
        + "string just has nothing on it.)"
    static let into =
        "How you got to this note: picked, a hammer-on or pull-off (fretted from a lower or higher fret on "
        + "the same string, without picking it), or a slide.\n\nTapped twice, heard as two notes? It "
        + "joins from the note before. Tapped once, heard as one? Pick how it started, then tap the fret "
        + "it came from; a slide can also come in From below or From above.\n\nA bend held, then let down? "
        + "Tapped twice, choose Release on the second: it goes where the bend was. Let straight back down, "
        + "it's one note: turn on Release under Bend.\n\nIn a chord, a hammer-on or "
        + "pull-off moves the note on the string you tap, and the rest is held. If another string moved too, "
        + "say so under it, then tap where that one started. If the whole chord moved together, say that "
        + "instead. A slide moves the whole chord.\n\nOne string hammered out of a chord that was still "
        + "ringing, heard as two? On the second tap, place only that string. The tab reads the same however "
        + "you tapped it."
}
