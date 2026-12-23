import Foundation

/// A run in two panes, on an iPad on its side (ADR 0382 D4): the drill on the left, over the transport, and
/// beside it what goes with the run, down the window's whole height. On its own that is the exercise's notes,
/// takes and settings; in a routine, the routine's blocks.
///
/// **Proportions first.** Across the whole of an 11-inch iPad a drill's board had frets five times as wide as its
/// strings are apart, and the step chart was a strip. Tomisin, on the iPad, 2026-12-22: "I feel like they would
/// look a lot better and proportional with half to 2/3 of the space … we'd want whatever's on screen to be
/// proportional, not just to simply free up space". So the drill takes about 60% of the width, and is drawn at a
/// scale that keeps a phone's proportions there, not only stretched.
///
/// Every number comes from three measurements: the run screen's own size, the height it shows over its transport,
/// and the height of what stands over the tempo. Pure (Foundation only) so the rule is unit-tested:
/// `RunPanesTests`.
struct RunPanes: Equatable, Sendable {
    /// The run screen's size: under its navigation bar, transport and all.
    let size: CGSize
    /// The height the drill's pane shows over the transport. The screen less `transportHeight` until the run
    /// screen has measured its own.
    var shown: CGFloat
    /// The height of what stands over the tempo and the step chart: the shape card, and the band's chord card over
    /// it. None for a drill that plays on the beat dots, or a loop, which have the pane to themselves.
    var above: CGFloat = 0
    /// The band's chord card stands over the drill while it plays (ADR 0369 D5), so the shape leaves it room,
    /// set up as well as playing: Start doesn't change the shape's size.
    var hasChordCard = false

    /// `nil` on a screen with one column (`RunScreenLayout`).
    init?(screen size: CGSize, bottomInset: CGFloat = 0) {
        guard RunScreenLayout(screen: size, bottomInset: bottomInset) == .panes else { return nil }
        self.size = size
        shown = size.height - Self.transportHeight
    }

    // MARK: - The two panes

    /// Two panes from this width of the run screen's own, as the song player takes two columns. An 11-inch iPad on
    /// its side has them with the sidebar hidden (1194 pt) or shown (924 pt); a mini on its side with its sidebar
    /// (863 pt) keeps one column.
    static let fromWidth = SongPlayerLayout.columnsFromWidth

    /// Around both panes and between them: the run screen's own 24 pt.
    static let margin = RunScreenLayout.screenPadding

    /// The right pane's width: the song player's loops column (34%, from 360 to 420 pt).
    var sideWidth: CGFloat { SongPlayerLayout.listWidth(playerWidth: size.width) }

    /// The width of the drill's card, the tempo and the step chart on the left.
    var drillWidth: CGFloat { Self.drillWidth(screenWidth: size.width) }

    static func drillWidth(screenWidth width: CGFloat) -> CGFloat {
        width - SongPlayerLayout.listWidth(playerWidth: width) - 3 * margin
    }

    /// The transport and the gap over it: 56 pt buttons with 8 pt over them and 16 under, and the 8 pt a scroll
    /// view keeps from the inset under it (measured on iPadOS 26.5 and 18.5, 2026-12-22).
    static let transportHeight: CGFloat = 88

    /// Under the left pane's content, over the transport. The transport has 8 pt of its own.
    static let contentBottom: CGFloat = 8
    /// Under the right pane, which ends level with the transport's buttons.
    static let sideBottom: CGFloat = 16

    /// Between the shape card and what stands under it: the run screen's own spacing.
    static let spacing: CGFloat = 22

    /// The height for everything in the left pane, inside its padding.
    private var room: CGFloat { shown - Self.margin - Self.contentBottom }

    // MARK: - The shape card

    static let cardPadding: CGFloat = 16
    /// The card's title row and the gap under it.
    static let cardTitle: CGFloat = 30
    /// The gap under a fretboard and the line there, which says how fast its preview walks.
    static let cardNote: CGFloat = 25
    /// The band's chord card and the gap under it. The chord card says what plays, so a shape under it has no
    /// title or line of its own.
    static let chordCard: CGFloat = 126

    /// The width inside the shape card.
    var shapeWidth: CGFloat { drillWidth - 2 * Self.cardPadding }

    /// The width a phone's sizes suit: at 499 pt across, a fretboard's frets are about three times as wide as its
    /// strings are apart, as an iPhone's are. Everything in the card grows from there.
    static let shapeWidthAtPhoneScale: CGFloat = 499
    /// A fretboard's height at the phone's scale (`FretboardGrid`).
    static let boardHeight: CGFloat = 168

    /// What the card holds besides the shape itself, with the chord card over it when there is one.
    private func cardFrame(note: Bool) -> CGFloat {
        if hasChordCard { return Self.chordCard + 2 * Self.cardPadding }
        return 2 * Self.cardPadding + Self.cardTitle + (note ? Self.cardNote : 0)
    }

    /// The most height a shape takes in its card and leaves the tempo a phone's size under it.
    private func shapeRoom(note: Bool) -> CGFloat {
        room - cardFrame(note: note) - Self.spacing - RunReadoutSize().height
    }

    /// How much larger than a phone's the shape is drawn: in proportion to the card's width, held back in a short
    /// window so the tempo keeps its room, and never under a phone's.
    var shapeScale: CGFloat {
        max(1, min(shapeWidth / Self.shapeWidthAtPhoneScale, shapeRoom(note: true) / Self.boardHeight))
    }

    /// How the drill's shape is drawn on this screen.
    var shape: RunShapeSize {
        RunShapeSize(scale: shapeScale, width: shapeWidth, height: max(0, shapeRoom(note: false)))
    }

    // MARK: - Under the card

    /// The height left under the card, where the step chart stands before a run and the tempo during it, each in
    /// the middle. Whole points, so the content comes to the height shown and never a fraction over it, which
    /// would let the screen scroll.
    var lowerHeight: CGFloat { max(0, (room - (above > 0 ? above + Self.spacing : 0)).rounded(.down)) }

    /// The tempo figure at the shape's scale of one: 116 pt on an 11-inch.
    static let figureAtPhoneScale: CGFloat = 85

    /// The tempo's size: as large as the card's width draws it, or as the height left under the card allows, and
    /// never under a phone's.
    var readout: RunReadoutSize {
        let wide = Self.figureAtPhoneScale * shapeWidth / Self.shapeWidthAtPhoneScale
        let tall = RunReadoutSize.figure(fitting: lowerHeight)
        return RunReadoutSize(figure: max(RunReadoutSize.phoneFigure, min(wide, tall)))
    }

    // MARK: - The right pane

    /// Between the right pane's cards, and each card's padding at the sides.
    static let sideSpacing: CGFloat = 14
    static let sideCardPadding: CGFloat = 18

    /// The bars of the step chart when it stands in the right pane, paused: a phone's, or in proportion there.
    var sideStairsHeight: CGFloat {
        max(RunScreenLayout.phoneStairsHeight, (sideWidth - 2 * Self.sideCardPadding) / RunScreenLayout.stairsAspect)
    }
}

/// How large a run screen draws a drill's shape: a phone's sizes, or the ones a card in two panes takes
/// (`RunPanes`). The fretboard, the strumming lane and the chord diagrams read it from the environment.
struct RunShapeSize: Equatable, Sendable {
    /// Over a phone's sizes.
    var scale: CGFloat = 1
    /// The width inside the shape's card, or `nil` on a phone, where nothing asks.
    var width: CGFloat?
    /// The most height the shape takes there.
    var height: CGFloat = .infinity

    /// Whether the shape stands in a card in two panes.
    var isInPanes: Bool { width != nil }

    // MARK: The fretboard

    /// The most of a fret's width to a string's gap. A phone's board is about 3 to 1; wider frets than this read
    /// as a stretched board, so a shape with few frets shows more of the neck beside it instead.
    static let widestFret: CGFloat = 3.3
    /// A fretboard's height for its strings at the phone's scale: the board less its row of fret numbers.
    static let stringsHeight: CGFloat = 152

    /// The fewest frets a board of this many strings shows, so none is wider than `widestFret` gaps. `gutter` is
    /// what the board's width loses to the string names. None on a phone: a board shows the frets it needs.
    func fewestFrets(strings: Int, gutter: CGFloat) -> Int {
        guard let width, strings > 0 else { return 0 }
        let gap = Self.stringsHeight * scale / CGFloat(strings)
        return Int(((width - gutter) / (Self.widestFret * gap)).rounded(.up))
    }

    // MARK: The strumming lane

    /// The lane's height on a phone, and the width there it suits: an iPhone 17's card.
    static let phoneLane: CGFloat = 52
    static let phoneLaneWidth: CGFloat = 326

    /// How much larger than a phone's a lane is drawn: in proportion to its width, or at the shape's own scale
    /// over or under chords, which need the height.
    func laneScale(withChords: Bool) -> CGFloat {
        guard let width else { return 1 }
        return withChords ? scale : width / Self.phoneLaneWidth
    }

    // MARK: Chord diagrams

    /// Between a lane and the chords over or under it, set up and playing.
    static let laneSpacing: CGFloat = 18

    /// The height for a row of chord diagrams with their names, as tall as a fretboard would be: a drill's card is
    /// the same height set up and playing, and from one block of a routine to the next.
    func chordsHeight(withLane: Bool) -> CGFloat {
        let lane = withLane ? Self.phoneLane * laneScale(withChords: true) + Self.laneSpacing : 0
        return max(Self.leastChords, min(RunPanes.boardHeight * scale, height - lane))
    }

    /// A diagram's shape, its name's row over it, the space between two, and a phone's width and least height for
    /// one in a row (`ChordProgressionPreview`).
    static let chordAspect: CGFloat = 0.82
    static let chordName: CGFloat = 26
    static let chordSpacing: CGFloat = 14
    static let phoneChord: CGFloat = 78
    static let leastChords: CGFloat = 120

    /// The chord playing and the next one beside it, as wide as they get on a phone (`ChordNowAndNext`).
    static let phoneNow: CGFloat = 190
    static let phoneNext: CGFloat = 120

    /// The widest the chord playing and the next are drawn, in a row this tall or, on a phone, in any. The next
    /// keeps its share of the first.
    func playingChordWidths(rowHeight: CGFloat?) -> (now: CGFloat, next: CGFloat) {
        guard isInPanes, let rowHeight else { return (Self.phoneNow, Self.phoneNext) }
        let now = min(Self.phoneNow * scale, (rowHeight - Self.chordName) * Self.chordAspect)
        return (now, now * Self.phoneNext / Self.phoneNow)
    }

    /// How wide each of `count` diagrams is in a row this tall: all of them across the card while they'd be no
    /// narrower than a phone's, and no taller than the row; more than that scroll.
    func chordWidth(count: Int, rowHeight: CGFloat) -> CGFloat {
        guard let width, count > 0 else { return Self.phoneChord }
        let across = (width - CGFloat(count - 1) * Self.chordSpacing) / CGFloat(count)
        let tallest = (rowHeight - Self.chordName) * Self.chordAspect
        return min(tallest, across >= Self.phoneChord ? across : Self.phoneChord * scale)
    }
}

/// How large a run screen draws its tempo and the words under it: a phone's sizes, or larger in two panes
/// (`RunPanes`). Read from the environment.
struct RunReadoutSize: Equatable, Sendable {
    /// The figure on a phone (`TempoReadout.stopped`), and the least it is anywhere.
    static let phoneFigure: CGFloat = 76

    /// The tempo figure, in points.
    var figure: CGFloat = phoneFigure

    /// The caption, the line and the step marks under the figure, over their sizes on a phone. They grow three
    /// quarters as fast as it does: read from close by, as large as the board's own words.
    var words: CGFloat { 0.25 + 0.75 * figure / Self.phoneFigure }

    /// A line of the figure over its point size, and the height of the words under it on a phone with their gaps.
    static let figureLine: CGFloat = 1.19
    static let phoneWords: CGFloat = 66

    /// The height of the whole readout at this size.
    var height: CGFloat { figure * Self.figureLine + Self.phoneWords * words }

    /// The largest figure whose readout is no taller than this.
    static func figure(fitting height: CGFloat) -> CGFloat {
        (height - 0.25 * phoneWords) / (figureLine + 0.75 * phoneWords / phoneFigure)
    }
}
