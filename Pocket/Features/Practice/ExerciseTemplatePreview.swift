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
    /// What **Hear** plays through (ADR 0414 D3): the exercise screen's own, or `nil` where the drill is only looked at.
    var player: HearPlayer?
    /// When Hear's pass starts to be heard, which the board walks from.
    @State private var playToken: Date?
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }

    var body: some View {
        TemplatePreviewCard(title: "Fretboard", editShape: editShape, hear: hear) {
            FretboardDrillPreview(drill: drill, tint: PocketColor.practice, labelMode: labelMode,
                                  playOnceToken: playToken)
        }
        .hearsAlong(player, drill: drill, playToken: $playToken)
    }

    /// None on the bass neck, which has no recordings (ADR 0381 D1).
    private var hear: ShapeCardHear? {
        guard let player, FretboardHearButton.offers(drill) else { return nil }
        return ShapeCardHear(player: player, what: "the run", hint: "Plays the notes on a guitar, with the board",
                             isEnabled: drill.notes.contains { $0 != nil }) { player.toggle(drill) }
    }
}

/// A chord-progression card: the sequence of chord diagrams the drill changes through, so you read the whole
/// progression before you press Start. The first chord shows active; the rest preview. **Hear** strums each in turn,
/// and the one sounding shows active (ADR 0414 D3).
struct ChordProgressionPreview: View {
    let progression: ChordProgression
    var editShape: (() -> Void)?
    /// What **Hear** plays through, or `nil` where the chords are only looked at.
    var player: HearPlayer?
    /// The chord sounding, while Hear plays them.
    @State private var sounding: Int?

    var body: some View {
        TemplatePreviewCard(title: "Chord progression", editShape: editShape, hear: hear) {
            ChordRowPreview(progression: progression, sounding: sounding)
        }
        .task(id: player?.startedAt) { await light(from: player?.startedAt) }
        .onChange(of: progression) { player?.stop() }
        .closesWhenUnseen(player)
    }

    /// None for bass chords, which have no recordings (ADR 0381 D3).
    private var hear: ShapeCardHear? {
        guard let player, !progression.changes.isEmpty,
              !progression.changes.contains(where: \.voicing.isBass) else { return nil }
        return ShapeCardHear(player: player, what: "the chords", hint: "Strums each chord on a guitar") {
            player.toggle(progression)
        }
    }

    /// Light each chord as its strum is heard, the last until it has rung out, and none once Hear stops.
    private func light(from start: Date?) async {
        guard let start else {
            sounding = nil
            return
        }
        for index in progression.changes.indices {
            let wait = start.timeIntervalSinceNow + Double(index) * GuitarPhrase.chordSeconds
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled else { return }
            sounding = index
        }
    }
}

/// A progression's chords in a row, in order, the first shown active until Hear plays another: the set-up half of both
/// chord cards. On a phone it scrolls, and follows Hear along; across an iPad's card the chords take the width between
/// them, as tall as they play (`RunShapeSize.chordWidth`, ADR 0382 D4).
private struct ChordRowPreview: View {
    let progression: ChordProgression
    /// Whether the strumming lane shares the card, and its height.
    var withLane = false
    /// The chord Hear is playing.
    var sounding: Int?
    @Environment(\.runShapeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let height = size.isInPanes ? size.chordsHeight(withLane: withLane) : nil
        let width = size.chordWidth(count: progression.changes.count, rowHeight: height ?? RunShapeSize.leastChords)
        // Across the card's own padding, so a dot on the first chord's outside string is drawn whole.
        let margin = size.isInPanes ? RunPanes.cardPadding : 0
        ScrollViewReader { row in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: RunShapeSize.chordSpacing) {
                    ForEach(Array(progression.changes.enumerated()), id: \.offset) { index, change in
                        ChordDiagramView(voicing: change.voicing, isActive: index == (sounding ?? 0),
                                         tint: PocketColor.practice)
                            .frame(width: width)
                            .id(Self.place(index))
                    }
                }
                .padding(.vertical, 2)
                .frame(minWidth: size.width, minHeight: height)
            }
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .onChange(of: sounding) { _, now in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                    row.scrollTo(Self.place(now ?? 0), anchor: .center)
                }
            }
        }
        .padding(.horizontal, -margin)
        .frame(height: height ?? RunShapeSize.leastChords)
    }

    private static func place(_ index: Int) -> String { "chord.\(index)" }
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
