import SwiftUI

/// The stopped-state **template previews** on the exercise run screen (ADR 0065): a titled card that
/// shows what the exercise plays before you press Start — the strum lane (static, so you read the
/// down/up directions), the fretboard drill (self-driving animation, so the shape walks the neck), the
/// chord sequence, or (Strum & Chords) both the lane and the sequence together. Plus the **running**
/// counterpart, `ExerciseTemplateSurface`, below. Split out of `ExerciseRunView` to keep that file lean.

/// A static strum-pattern card.
struct StrumPatternPreview: View {
    let pattern: StrumPattern
    /// Optional "Edit shape" action, tucked into the card header (ADR 0077). Passed only from the
    /// library run screen; `nil` in a routine preview, where an exercise is read-only.
    var editShape: (() -> Void)?
    @Environment(\.runShapeSize) private var size

    var body: some View {
        TemplatePreviewCard(title: "Strum pattern", editShape: editShape) {
            StrumLane(pattern: pattern, tint: PocketColor.practice, scale: size.laneScale(withChords: false))
        }
    }
}

/// An animated fretboard-drill card, captioned per the global note-label preference so it matches the
/// creation preview and the live board.
struct FretboardExercisePreview: View {
    let drill: FretboardDrill
    var editShape: (() -> Void)?
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }

    var body: some View {
        TemplatePreviewCard(title: "Fretboard", editShape: editShape) {
            FretboardDrillPreview(drill: drill, tint: PocketColor.practice, labelMode: labelMode)
        }
    }
}

/// A static chord-progression card: the sequence of chord diagrams the drill changes through, so you
/// read the whole progression before you press Start. The first chord shows active; the rest preview.
struct ChordProgressionPreview: View {
    let progression: ChordProgression
    var editShape: (() -> Void)?

    var body: some View {
        TemplatePreviewCard(title: "Chord progression", editShape: editShape) {
            ChordRowPreview(progression: progression)
        }
    }
}

/// A progression's chords in a row, in order, the first shown active: the set-up half of both chord cards. On a
/// phone it scrolls; across an iPad's card the chords take the width between them, as tall as they play
/// (`RunShapeSize.chordWidth`, ADR 0382 D4).
private struct ChordRowPreview: View {
    let progression: ChordProgression
    /// Whether the strumming lane shares the card, and its height.
    var withLane = false
    @Environment(\.runShapeSize) private var size

    var body: some View {
        let height = size.isInPanes ? size.chordsHeight(withLane: withLane) : nil
        let width = size.chordWidth(count: progression.changes.count, rowHeight: height ?? RunShapeSize.leastChords)
        // Across the card's own padding, so a dot on the first chord's outside string is drawn whole.
        let margin = size.isInPanes ? RunPanes.cardPadding : 0
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: RunShapeSize.chordSpacing) {
                ForEach(Array(progression.changes.enumerated()), id: \.offset) { index, change in
                    ChordDiagramView(voicing: change.voicing, isActive: index == 0, tint: PocketColor.practice)
                        .frame(width: width)
                }
            }
            .padding(.vertical, 2)
            .frame(minWidth: size.width, minHeight: height)
        }
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -margin)
        .frame(height: height ?? RunShapeSize.leastChords)
    }
}

/// A static strum-groove-over-chords card: the strum lane above the chord sequence it plays over, so
/// you read both before you press Start. The first chord shows active; the rest preview.
struct StrumChordsPreview: View {
    let sheet: StrumChordSheet
    var editShape: (() -> Void)?
    @Environment(\.runShapeSize) private var size

    var body: some View {
        TemplatePreviewCard(title: "Strum & chords", editShape: editShape) {
            VStack(alignment: .leading, spacing: size.isInPanes ? RunShapeSize.laneSpacing : 10) {
                StrumLane(pattern: sheet.strumPattern, tint: PocketColor.practice,
                          scale: size.laneScale(withChords: true))
                ChordRowPreview(progression: sheet.chordProgression, withLane: true)
            }
        }
    }
}

/// The **running-state** template surface (ADR 0065 T5): picks the renderer by `exercise.kind`; a
/// missing/undecodable payload or unrecognised kind falls back to the metronome beat dots — the
/// universal underlay (T1).
///
/// **Every surface is shown *throughout* the count-in** — it sits static (fully plotted, nothing lit)
/// until the first post-count-in downbeat, then engages. Each surface anchors its own walk/change to
/// the count-in *clearing* rather than to when it appears (`FretboardView`, `StrummingLaneView`,
/// `ChordChangeView`, `StrumChordsView` all do this), so there is no swap mid-count: the surface never
/// disappears during the count and pops back when the music starts. Because nothing swaps, the branch
/// is a plain conditional — no `ZStack`/`.transition` cross-dissolve needed (the previous strum/chord
/// treatment, now retired since they're present from the start like the board).
struct ExerciseTemplateSurface: View {
    let engine: StandaloneMetronomeEngine
    let exercise: Exercise
    var labelMode: FretLabelMode = .none
    @Environment(\.runShapeSize) private var size

    var body: some View {
        // The tempo-change warning edge lands here, on the one view every run configuration passes
        // through, so all five branches below are covered by a single modifier and none of the drill
        // views has to know the feature exists (ADR 0131 §3a). In a card the edge is the card's.
        surface.overlay { if !size.isInPanes || exercise.shapeTitle == nil { TempoWarningEdge(engine: engine) } }
            // One element to find the board by, its parts still read one by one: the tempo sits under it
            // while a run plays (ADR 0371 D5).
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("Run drill surface")
    }

    @ViewBuilder
    private var surface: some View {
        if exercise.kind == .fretboard, let drill = exercise.fretboardDrill {
            FretboardView(engine: engine, drill: drill, tint: PocketColor.practice,
                         labelMode: labelMode)
        } else if exercise.kind == .strumming, let pattern = exercise.strumPattern {
            StrummingLaneView(engine: engine, pattern: pattern, tint: PocketColor.practice)
        } else if exercise.kind == .chords, let progression = exercise.chordProgression {
            ChordChangeView(engine: engine, progression: progression, tint: PocketColor.practice)
        } else if exercise.kind == .strumChords, let sheet = exercise.strumChordSheet {
            StrumChordsView(engine: engine, sheet: sheet, tint: PocketColor.practice)
        } else {
            BeatIndicator(engine: engine, tint: PocketColor.practice, size: size.isInPanes ? .stage : .standard)
        }
    }
}
