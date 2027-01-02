import SwiftData
import SwiftUI

/// The **chord picker** (ADR 0103) — a search-first sheet that replaced the flat insert `Menu` in
/// `ChordProgressionEditor`. The **Insert** side is a set of **pages**, one per set of shapes (ADR 0335):
/// My chords · Movable · Triads · Shells · Open · Sus & 6ths · Jazz & altered on guitar, My chords · Bass
/// shapes on bass. They are changed by swiping, by a row of named tabs, or by the arrows either side of the
/// page's name; a search leaves the pages for one list grouped by page. The **Build** segment is a single
/// action that opens `CustomChordSheet` directly (ADR 0122). Additive over the shipped substrates — it
/// reads `ChordVoicing.library`, the `SavedChord` `@Query`, and generated `ChordGrip`s (browse pictures
/// via `ChordGrip.browseVoicing`); no new model, renderer untouched.
///
/// A **root row** sits over the pages (ADR 0297). With a root chosen, every movable chip is drawn *as the
/// chord it makes there* — "Cm7" at its real frets — and a tap inserts it; the fixed chips (My chords,
/// open shapes) narrow to that root. With **Any**, the movable chips are root-agnostic pictures of a
/// shape again, and tapping one opens a compact root menu (ADR 0103 D4). *Add* opens on Any, on the page a
/// chord was last picked from. A **swap** opens on the root of the chord it replaces and on its page, with
/// that chord's shape marked and scrolled to, so another shape at the same root is one tap and the same
/// shape at another root is two.
///
/// Picking any chip inserts and dismisses; managing saved chords lives in the Toolkit hub, not here
/// (ADR 0103 D5). The chips are in `ChordPickerSheet+Chips.swift`, the pages and the search list in
/// `ChordPickerSheet+Pages.swift`.
struct ChordPickerSheet: View {
    /// Called with the chosen / generated voicing. The caller routes it to the add or swap slot.
    let onInsert: (ChordVoicing) -> Void
    /// Persist a voicing built in the custom placer to "My chords" (passed through to `CustomChordSheet`).
    let onSave: (ChordVoicing) -> Void
    /// Sheet title — "Add a chord" when appending, "Swap chord" when replacing an existing slot.
    let title: String
    /// The neck being authored for (ADR 0164). On bass the guitar sections stand down entirely —
    /// barres, triads and open shapes are six-string geometry and there is no honest four-string
    /// reading of them — and `BassChordShape`'s dyads and shells take their place.
    let instrument: Instrument
    /// What a swap is replacing (ADR 0297) — its root and the shape to mark. `nil` on *Add*.
    let current: ChordPickerCurrent?
    /// The swapped chord's name and the page it is on, for the line under that page's name ("4 of 7 ·
    /// swapping Cm7"). `nil` on *Add*.
    let swapping: (name: String, page: ChordPickerPage)?
    /// This neck's pages, in order (ADR 0335).
    let pages: [ChordPickerPage]

    /// - Parameter current: the chord a swap replaces. The sheet opens on its root and its page, with its
    ///   shape marked; leave it out for *Add*, which opens on **Any**, on the page last picked from.
    init(onInsert: @escaping (ChordVoicing) -> Void, onSave: @escaping (ChordVoicing) -> Void,
         title: String = "Add a chord", instrument: Instrument = .guitar, current: ChordVoicing? = nil) {
        self.onInsert = onInsert
        self.onSave = onSave
        self.title = title
        self.instrument = instrument
        self.pages = ChordPickerPage.pages(for: instrument)
        let found = current.map(ChordPickerCurrent.init)
        self.current = found
        _root = State(initialValue: found?.rootPitchClass)
        let key = AppSettings.chordPickerPageKey(for: instrument)
        _rememberedPage = AppStorage(wrappedValue: "", key)
        if let found, let current {
            let page = ChordPickerPage.swapping(found, instrument: instrument)
            swapping = (current.name, page)
            _page = State(initialValue: page)
        } else {
            swapping = nil
            let remembered = UserDefaults.standard.string(forKey: key) ?? ""
            _page = State(initialValue: ChordPickerPage.opening(remembered: remembered, instrument: instrument))
        }
    }

    @Environment(\.dismiss) private var dismiss

    /// Newest first — the just-saved chord is at the top of My chords (ADR 0095).
    @Query(sort: \SavedChord.createdAt, order: .reverse) private var savedChords: [SavedChord]

    @State private var query = ""
    @State var showCustomBuilder = false
    /// The root the grid is drawn at (ADR 0297), or `nil` for **Any**.
    @State var root: Int?
    /// The page showing (ADR 0335). Optional because it is the pager's scroll position, which is `nil`
    /// only before the pager has settled anywhere; read it through `shownPage`.
    @State var page: ChordPickerPage?
    /// The page a chord was last picked from on this neck — where *Add* opens next time (ADR 0335 D3).
    @AppStorage private var rememberedPage: String

    /// The segmented control's two positions. **Insert** is the only state the sheet ever rests in;
    /// **Build** is a spring-loaded action (see `modeSelection`), which is why nothing stores a `Mode`.
    private enum Mode: String, CaseIterable, Identifiable {
        case insert, build
        var id: String { rawValue }
        var label: String { self == .insert ? "Insert" : "Build a chord" }
    }

    /// The id a page scrolls to: the swapped chord's chip, on whichever page shows it.
    nonisolated static let currentChipID = "chordPicker.current"

    /// **Build** is an action, not a tab (ADR 0122): selecting it opens the custom placer and leaves the
    /// segment on Insert, so dismissing the placer returns to the grid rather than to an empty pane.
    private var modeSelection: Binding<Mode> {
        Binding(get: { .insert },
                set: { picked in if picked == .build { showCustomBuilder = true } })
    }

    /// A bare root menu has nothing to spell against, so it follows the accidental preference
    /// (ADR 0123) — replacing the hand-mixed sharps-and-flats list this shipped with.
    @AppStorage(AppSettings.Key.accidentalPreference)
    private var accidentalRaw = NoteSpelling.default.rawValue

    var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    /// Root order C … B (pitch class 0 … 11), the way a key is spoken.
    var rootNames: [String] { (0..<12).map { spelling.name(pitchClass: $0) } }

    /// The sheet's width, which says how many chips stand in a row. A phone on its side has a phone's three: it's the
    /// one place the height is compact, and it's as wide as an iPad's page.
    @State private var width: CGFloat = 0
    @Environment(\.verticalSizeClass) private var heightClass
    @Environment(\.dynamicTypeSize) var textSize
    /// *Augmented* in a chip's title, about the widest word on a page.
    @ScaledMetric(relativeTo: .caption) private var widestWord = 76.0
    var columns: [GridItem] {
        let count = ChordPicker.columnCount(in: width, turnedPhone: heightClass == .compact,
                                            widestWord: textSize.isAccessibilitySize ? widestWord : nil)
        return Array(repeating: GridItem(.flexible(), spacing: 9), count: count)
    }

    /// The page showing, settled or not.
    var shownPage: ChordPickerPage { page ?? pages[0] }

    /// Whether a search is on: the pages give way to one list (ADR 0335 D2). Whitespace alone isn't a
    /// search, as it isn't to `ChordPicker.matches`.
    var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Whether the player has saved any chord for this neck — what an empty My chords says turns on it.
    var hasSavedChords: Bool { savedChords.contains { $0.voicing.isBass == (instrument == .bass) } }

    // MARK: - Filtered groups

    /// Saved chords **for this neck only**. A six-string shape inserted into a bass drill would draw a
    /// guitar box mid-progression and sound in the wrong octave, and My Chords is a single global
    /// library shared by both (ADR 0095), so the filter belongs here at the point of insertion.
    var filteredSaved: [SavedChord] {
        savedChords.filter {
            $0.voicing.isBass == (instrument == .bass)
                && ChordPicker.matches(query: query, in: $0.name)
                && ChordPicker.fixedChord($0.voicing, isAt: root)
        }
    }
    /// The bass vocabulary — empty on guitar, which is what keeps its section out of the pane.
    private var filteredBass: [BassChordShape] {
        guard instrument == .bass else { return [] }
        return BassChordShape.all.filter {
            let placed = placedBass($0)?.name
            return ChordPicker.matches(query: query, in: [placed, $0.name].compactMap { $0 }.joined(separator: " "))
        }
    }
    private var filteredMovable: [ChordGrip] {
        searched(ChordPicker.insertMovableGrips, text: ChordPicker.movableSearchText)
    }
    private var filteredTier2: [ChordGrip] {
        searched(ChordPicker.insertTier2Grips, text: ChordPicker.movableSearchText)
    }
    private var filteredTier3: [ChordGrip] {
        searched(ChordPicker.insertTier3Grips, text: ChordPicker.movableSearchText)
    }
    private var filteredTriads: [ChordGrip] {
        searched(ChordPicker.insertTriadGrips, text: ChordPicker.triadSearchText)
    }
    private var filteredShells: [ChordGrip] {
        searched(ChordPicker.insertShellGrips, text: ChordPicker.shellSearchText)
    }
    var filteredOpen: [ChordVoicing] {
        guard instrument == .guitar else { return [] }
        return ChordVoicing.library.filter {
            ChordPicker.matches(query: query, in: $0.name) && ChordPicker.fixedChord($0, isAt: root)
        }
    }

    /// Guitar grips narrowed by the search. With no search every grip stays, and none is placed at the
    /// root to build its search text: that work bought nothing, and a root tap redraws the page.
    private func searched(_ grips: [ChordGrip],
                          text: (ChordGrip, String?) -> String) -> [ChordGrip] {
        guard instrument == .guitar else { return [] }
        guard isSearching else { return grips }
        return grips.filter { ChordPicker.matches(query: query, in: text($0, placed($0)?.name)) }
    }

    /// How many chips a page shows, at the chosen root and under the search.
    func count(on page: ChordPickerPage) -> Int {
        switch page {
        case .myChords: filteredSaved.count
        case .movable: filteredMovable.count
        case .triads: filteredTriads.count
        case .shells: filteredShells.count
        case .open: filteredOpen.count
        case .susSixths: filteredTier2.count
        case .jazz: filteredTier3.count
        case .bass: filteredBass.count
        }
    }

    /// A page's chips, for its grid and for its group in a search. Each chip is told its page, which is
    /// what *Add* remembers when it is picked.
    @ViewBuilder
    func chips(on page: ChordPickerPage) -> some View {
        switch page {
        case .myChords: ForEach(filteredSaved) { savedChip($0) }
        case .movable: gripChips(filteredMovable) { movableChip($0, on: .movable) }
        case .triads: gripChips(filteredTriads) { triadChip($0) }
        case .shells: gripChips(filteredShells) { shellChip($0) }
        case .open: ForEach(filteredOpen) { openChip($0) }
        case .susSixths: gripChips(filteredTier2) { movableChip($0, on: .susSixths) }
        case .jazz: gripChips(filteredTier3) { movableChip($0, on: .jazz) }
        case .bass: ForEach(filteredBass) { bassChip($0) }
        }
    }

    /// Grips by position: `ChordGrip` isn't `Identifiable`, and a page never holds the same grip twice.
    private func gripChips<Chip: View>(_ grips: [ChordGrip],
                                       chip: @escaping (ChordGrip) -> Chip) -> some View {
        ForEach(Array(grips.enumerated()), id: \.offset) { _, grip in chip(grip) }
    }

    /// A grip as the chord it makes at the chosen root — `nil` on **Any**.
    func placed(_ grip: ChordGrip) -> ChordVoicing? {
        root.map { grip.voicing(rootPitchClass: $0, spelling: spelling) }
    }

    /// A bass shape at the chosen root — `nil` on **Any**, or where the shape can't reach that root.
    func placedBass(_ shape: BassChordShape) -> ChordVoicing? {
        root.flatMap { shape.voicing(rootPitchClass: $0, spelling: spelling) }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchField
                modePicker
                rootRow
                if isSearching {
                    searchSummary
                    Divider().overlay(PocketColor.surfaceBorder)
                    searchList
                } else {
                    tabRow
                    pageHeader
                    Divider().overlay(PocketColor.surfaceBorder)
                    pager
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                AccidentalToolbarItem(place: .practice)
            }
        }
        .tint(PocketColor.practice)
        .pageSheet()
        .fullScreenCover(isPresented: $showCustomBuilder) {
            CustomChordSheet(onInsert: { insert($0, from: nil) }, onSave: onSave, instrument: instrument)
        }
    }

    /// Route a chosen voicing to the caller and close — picking a chip is the whole interaction. A chip
    /// says which page it was on, and *Add* opens there next time (ADR 0335 D3); a chord built in the
    /// placer comes from no page and leaves the remembered one alone.
    func insert(_ voicing: ChordVoicing, from page: ChordPickerPage?) {
        if let page { rememberedPage = page.rawValue }
        onInsert(voicing)
        dismiss()
    }

}

// MARK: - Search and mode

extension ChordPickerSheet {

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityHidden(true)
            TextField("Search chords…", text: $query)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .font(.futura(.subheadline))
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(PocketColor.textSecondary)
                        .roomToTouch()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 11).fill(PocketColor.surfaceSubtle))
        .overlay(RoundedRectangle(cornerRadius: 11)
            .strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var modePicker: some View {
        Picker("Chord source", selection: modeSelection) {
            ForEach(Mode.allCases) { Text($0.label).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}
