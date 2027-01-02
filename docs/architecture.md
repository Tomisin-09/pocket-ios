# Architecture

## Layers

```
┌─────────────────────────────────────────────────────────┐
│ SwiftUI Features (Home · Library · Waveform · Metronome · Practice · Journal · PracticeLog · Toolkit · Repertoire)
│   UI       — shared components + design tokens (PocketColor; the Practice and space tokens follow the
│              moon theme through a trait-bridged \.moonTheme, ADR 0311/0312; the App Icon is the theme's
│              or one kept moon's, AppIconChoice, ADR 0314; `active`, `confirm`, `danger` and `marker` fill,
│              their `…Text` twins write, and each set has values for Increase Contrast, which
│              `drawn(at:increased:)` gives to a faint line, ADR 0440) · AdaptiveLayout (ADR 0105 iPad groundwork:
│              PocketLayout readable-width cap + readableWidth(), readableRows() for a list or a form, and
│              pageSheet() for a sheet with a lot to show, ADR 0382 D4) · WindowLayout (ADR 0382 D2:
│              the window's size → Short / Phone / Wide column / Sidebar, pure; onWindowLayoutChange
│              measures it). The app and its extensions are for iPhone and iPad (ADR 0413 D1)
│              · SidebarVisibility (pure: when the iPad's sidebar shows) · SidebarRoom (what a screen
│              tells it: I'm one of your rows, I need the room, I hold unsaved work; and
│              clearOfWindowControls, for a bar the app draws itself) (ADR 0382 D1, D3)
│              · PocketRowActions — the one row-affordance modifier every list adopts (long-press menu →
│                Favourite → Delete, plus leading/trailing swipes); RowDeletionCoordinator + the
│                \.rowDeletion environment seam back its deferred, undoable delete; UndoToastView is shared
│                with the waveform
│              · CollapsibleLibrarySection — the one collapsible grouped-list section (song / exercise /
│                loop libraries), over the pure LibrarySectionExpansion store
│              · InSheetButtonStyle — in a sheet, iOS presses a button as the finger that scrolled the page lifts.
│                These styles (.plainInSheet and its three twins, or .inSheet(_:) round one of ours) ask the page
│                first, whose scroll view has scrollsPastItsButtons(): a press while a finger scrolls it, or as it
│                lifts, isn't one. Each does nothing without the other, and both do nothing outside a sheet. Two lint
│                rules ask for them (ADRs 0430 D5, 0432) · AccidentalSwitch (♯ | ♭, the one preference of
│                ADR 0123, changed where names are picked, ADR 0433)
├─────────────────────────────────────────────────────────┤
│ Core
│   Audio    — AVAudioEngine + TimeStretcher (the one owner of the time-effect AU, its rate and its
│              rate-dependent latency; smoothness from the pure StretchQuality curve · ADR 0140), audio tap → waveform,
│              TempoMath (the one speed axis 0.25×–1.5× every surface quotes, + the custom-entry parser · ADR 0124) · TransportSkip (timed-skip clamp + increment set, ADR 0124) · TempoPeaks · TempoEstimator · AudioMath · WaveformGesture · WaveformAmplitude · BeatGrid · BeatMap (ADR 0281) · MetronomeBeats · MetronomeGrid · TempoMarking · DroneSettings · DroneSchedule · DroneSynth · ChordRhythm · ChordSchedule · ChordsSettings · LoopLanes (pure)
│   Models   — Song, Loop, Marker, Routine/RoutineItem, Goal (planner input, ADR 0073) · LongTermGoal (the *standing* goal tier, ADR 0171 — ranked rather than weighted and carrying **no date field of any kind**; `LongTermRank` maps rank → pull and `LongTermGoalStore` owns the contiguous renumber, `LongTermGoalEcho` re-uses `CandidateDeriver` so the Practice log attributes exactly what the planner would schedule; ADR 0299 adds `setSongIDs`, a **set**'s songs as loose `Song.sourceID`s rather than a to-many relationship, resolved through the repertoire path one song at a time) · Profile (local account-free artist profile — singleton, drives the home greeting; + ADR-0113 curation fields via pure `ProfileCuration` enums, feeding new-exercise tempo + planner-length defaults (S2) and the planner emphasis mix (S3), ADR 0113; ADR-0113-S4 `ArtistNameGenerator` — pure seed→name over curated Red Moon pools + blocklist, powering the offered name in the naming ceremony) · RoutineBudget · RoutineSessionCursor (pure player stepping, ADR 0071) · Planner: PlannerCandidate/SessionBlock/DueScore/SessionBuilder (back-half) + TechniqueTaxonomy/SkillCatalog/SkillFamilyMap/CandidateDeriver/GoalTemplate/PlannerLibrary/PlannerID/SessionEstimate/GenreSkillMap/PracticeEmphasis (front-half, pure; the last two = ADR-0113-S3 profile emphasis mix) + PracticePlanner (impure projector/materialiser, ADR 0072/0073), Session, SongRef, AutoName · Labels · LibrarySectioning · PracticeLibrarySort (+ `loopSections` — the Loops library's song buckets, v2 close-out Slice 5) · LibrarySectionExpansion (v2 close-out Slice 5 — which sections of a grouped list are **collapsed**, JSON-in-a-`String` for AppStorage since section titles are user text; collapse is what persists so a new bucket arrives open, an unreadable payload reads as nothing collapsed, and an optional `scope` namespaces the song library's re-bucketing keys) · NoteRate (notes-per-beat + its label and `notesPerMinute`; `Exercise.noteRate` resolves the content's own `notesPerBeat` first, then `Exercise.notesPerBeat`, else `nil` = **no rhythm stated**, which is a real answer and never a defaulted "quarters") · RhythmChange (ADR 0121 — the pure rescale behind *keep the same note speed*, clamped to the engine range with the ramp invariants restored; `Exercise.commandNotesPerBeat` binds a measured command to the rhythm it was earned at, `RhythmChangePrompt` asks the player, `ExerciseNoteRateBackfill` retires the never-wired `subdivision` into `notesPerBeat` once at launch) · SongSpeed (a song's slowest measured loop, and the four tiers the Songs library groups it by, ADR 0250 D8 / 0359 D7) · LoopProgressFormat · LoopCommandLine (the song player's command line, ADR 0359) · JournalGrouping (day-bucketing) · JournalTimeline (ADR 0100 — pure merge of notes + takes + loops' saved pieces (`JournalPiece`, ADR 0229) into one newest-first feed + scope filter + owner-label, feeding the read-only Journal space) · JournalOwnerRoute (ADR 0142 — pure resolution of a feed item to the unit its caption opens: an exercise, or a loop **in the first mode `LoopModeAccess` allows**, or in the mode an ear, transcribed or improvise note was written in while the loop still qualifies (ADR 0228, `writtenIn(_:)`), or the mode a take was recorded in on the same terms (ADR 0265, `Recording.loopRunMode`); `nil` for a song-owned take or a loop with no playable audio; `Hashable` on the unit's stable `uid`, never `persistentModelID`; ADR 0143 adds `route(for:exercises:loops:)`, resolving a session entry's practised-unit pill from a **loose uid copy** against the library the caller holds — failure is an ordinary outcome, since the entry outlives the units it names) · SessionUnitRef (ADR 0143 — pure `Codable` snapshot of a unit practised in a session: `uid` + title-at-the-time + raw kind, persisted as **JSON in a `String` column** with a computed accessor, never a `Codable` attribute; decoding is deliberately tolerant — a malformed payload reads as no units rather than throwing, because it is read inside a `@Model` accessor on the Journal feed's render path) · MusicalKey · ExerciseTemplate (closed axis, ADR 0068) · Instrument (per-exercise axis, ADR 0116 — guitar/bass, `instrumentRaw`-backed on `Exercise` defaulting from `Profile.preferredInstrument`; the tuner's lowest-first `Tuning` crosses into the highest-first fretboard engine through the single pure `Tuning.engineOpenMidi` reversal, golden-tested guitar-byte-identical; ADR-0116 S3 renders bass via `expanded(instrument:)` on the run generators + a dedicated `BassNeckLayout` 2-octave 4-string box reusing the shared `ScaleNeckLayout.ascendingTones` ladder, guitar path unchanged) · ExerciseKind (derived renderer) · StrumPattern · FretboardDrill (+ `withLegatoJoins`, ADR 0251 — a Legato drill's hammer-ons and pull-offs worked out from the frets by `NeckJoin`'s join rule, the one Name the notes uses; applied at render time through `ExerciseTemplate.articulating` inside `Exercise.fretboardDrill`, never stored, so it reaches every drill already made; drawn as the walk trail by `LegatoCue`) · FretboardRun (movable finger-pattern run, with ADR-0083 position-shifting: per-pass climb + per-string diagonal + retrace/restate come-back + slide seams; a climb wider than the comfortable board (~8 frets) drives the ADR-0083 S5 **following viewport** — the pure `FretboardDrill.displayWindow(activeIndex:)` holds an 8-fret window static and scrolls it only when the active note reaches the edge (hysteresis), landing the note near the trailing edge to prioritise the runway ahead so it reframes only ~twice over a whole climb and never while the note is visible; a gentler climb or short run keeps the static full window; plus ADR-0083 S2b **pass focus** — a transient parallel `FretboardDrill.noteGroups` (filled at generation, not encoded) lets the renderer fade off-pass notes while a multi-pass climb walks; `picksAgain(at:after:)` says where a note comes twice in a row, and the renderer dips its dot there, ADR 0427 D4)/ScaleRun (with ADR-0083 S4 `ScaleLayout` axis — `.box` default + pure `ScaleNeckLayout` `.extended` pentatonic diagonal with `.slide` seams (two canonical `ExtendedPentatonicShape` fingerings: A-G or D-B slide, whole-step seams) + `.threePerString` diatonic drill, gated by `GuitarScale.supportedLayouts`; plus an orthogonal ADR-0108 sequence axis — `SequencePattern` (straight, pairs two, three or five notes apart, triads, groups of 3–4), ordering the played run in complete groups, up and exactly back with both ends twice, and leaving `ascendingNotes` untouched (ADR 0427), `SequencedRun` holding what scales and arpeggios share about it: what fits, what it's called there and the line that says its notes; boxes labelled by root anchor with the CAGED letter demoted, opening on the flagship root-position box, ADR 0091, and going to it again when the editor changes the scale, root or layout (`onItsMostCommonShape`), ADR 0429; plus a `startsFromLowestRoot` axis (2026-07-28) trimming the box notes below the lowest root so a run opens on the tonic — applied before the octave trim, box-layout-only, and split-defaulted (`true` from `init`, `false` from `decodeIfPresent`) so new runs start on the root while saved ones keep their authored order; `positionNotes` splits the hand's shape off from the played order so the position label doesn't move with it; and a `oneOctaveRaw` axis (ADR 0338, `BoxOctave`) choosing, at one octave, the box's lower octave or its upper one, the top twelve semitones measured down from its highest note — one `BoxOctave.trimmed` rule for guitar and bass boxes, Upper skipping the root alignment and leaving the position label alone, decode-defaulting to the lower; and a `rootToRootRaw` axis (ADR 0421, `RootToRoot`) trimming a guitar box to its lowest and highest roots before the octave trim, `BoxRun` holding what scales and arpeggios share about it: `whereItHoldsTwo` from `init`, `never` when absent)/ArpeggioRun (same axes, its sequence an optional key, ADR 0428; a bass arpeggio ignores octaves and root to root)/TriadRun (ADR 0313 D4 — Arpeggios' second shape, triads on three strings: the recipe holds a key, a string set, the chords' source (a progression is a copy of its steps and bars) and *Up the neck* or *Stay in frets*; `placed()` is the whole placement policy, built on `Core/Theory/TriadShapes`, and `expanded(beatsPerBar:)` makes it the one fretboard recipe whose length reads the meter; the range rides to the board as a transient `FretboardDrill.shadedFrets`, which `displayWindow` shows whole with a fret either side and never follows, and each chord with its slots as a transient `FretboardDrill.chords` (`DrillChord`: root, triad suffix, `ChordNumeral`), so the board colours the chord being played by its degree and rings only its root; with chords, `displayWindow` follows the chord rather than the note, folding S5's scroll rule over each whole chord's frets, so the window moves only at a chord change; played Together (D7, D8), each slot sounds the shape's bass with its other two notes as transient `FretboardDrill.companions`, which `plottedPositions` and `displayWindow` count as sounding in that slot, and `notesJustLeft(chord:)` gives the board the last shape's moved notes to ring dashed)/GuitarScale (ADR 0085 catalog: pentatonics + major + all seven modes borrowing their parent-major box + blues/bebop threading a chromatic passing tone above `passingToneAnchorDegree`; symmetric diminished/whole-tone are drawn on the custom-scale canvas instead of box-generated, ADR 0107)/ArpeggioQuality/CAGEDShape/BoxFamily/FretboardContent (generative payload — shared CAGED box engine, ADR 0065, with ADR 0328's harmonic-minor, melodic-minor and diminished boxes built from it; its own file since ADR 0313 added `.triads`, which a build without the case reads as nothing) · ChordVoicing/ChordProgression (chord-diagram payload — triads fold in, ADR 0065) · ChordGrip (ADR 0084 movable-shape recipe — pure relative geometry + root string + quality, placed at a root note to generate a `ChordVoicing`; curated Tier 1–2 = E/A-shape triads + 7ths + sus2/sus4/6ths + 9ths (ADR 0101) + power chords (root+5th, ADR 0106) + four-string diminished/augmented (ADR 0313), and Tier 3 = the nine 1.7 chord types (m7♭5 to 7alt, sixteen chart shapes in `ChordGrip+Tier3.swift`, ADR 0329; the twelve maj7/7/m7 shells in `ChordGrip+Shells.swift` sit outside `curated`, like the triads, so a progression never places one, ADR 0330), reproducing the `fBarre`/`bMinorBarre` barres byte-for-byte (the A-shape triads/7ths sound the high e on the root fret as the 5th — the standard 5-string barre, ADR 0122, which is why `bMinorBarre` moved with them); browsed as Insert chips in `ChordPickerSheet` — Tier 1 as *Movable shapes*, Tier 2 as the *Sus, 6ths, 9ths, dim & aug* page (ADR 0122, a section that started collapsed until ADR 0335 made each set a page; ADR 0313 added the four-string diminished and augmented grips, so the progression builder's vii° frets at every root, and diminished and augmented triads to `ChordGrip.triads`, which retired `MovableChordSheet` and made **Build** a single spring-loaded action onto the custom placer) — and a root row over the grid that draws every movable chip as the chord it makes at the chosen root, which a swap opens on, with the replaced chord's shape read back off its frets (`ChordPickerCurrent`, ADR 0297; derived, nothing stored) — mixed inline with the open-shape library; no slide *animation* since a progression never physically slides between chords, the movable idea is a static shape-family + fret label) · BassChordShape (ADR 0164 — the **bass** chord vocabulary, and deliberately not a four-string `ChordGrip`: an interval recipe (semitones above the root + which string sounds each) slid to any root, generating the dyads and shells a bassist actually plays — root+5th/octave/major-10th/minor-10th and the R-5-8 / R-♭7-10 shells — since CAGED does not transfer to four strings and low triads are mud; refuses rather than clamps when a shape does not fit, so the intervals it declares are the intervals it spells (property-tested at every root on every string). `ChordVoicing.openMidi` is now derived from `frets.count` (4 ⇒ bass, else guitar), which is what makes the whole thing migration-free — the string count was already encoded in every voicing ever persisted; `ChordDiagramView`/`ChordBoardEditor` draw the neck their content carries and take no instrument, so instrument-free My Chords renders a saved bass chord correctly) · ProgressionStep/ProgressionKey/ProgressionResolver/ProgressionTemplate/ProgressionInsert (ADR 0218 — a progression **written as steps in a key** rather than shapes: semitones above a tonic + a grip quality + bars, placed by the pure resolver as a saved chord that fits → an open library shape → the lowest curated grip, or a `BassChordShape` on bass; roots spelled letter-from-degree in `Core/Theory/ProgressionKey`, so ♭VII in C is B♭; every quality at every root is held to resolve on both necks, which is what lets the builder offer any chord in any key) · SavedProgression/ProgressionDraft (ADR 0218 D10 — see Persistence) · WrittenTab/WrittenTabPayload (ADR 0235 D8 — see Persistence) · ToolkitSection (ADR 0235: the Toolkit's six rows, which the hub draws and the Home tile offers; its raw values are what the tile's choice is stored as) · PieceNotes (a piece's notes, bar lines and sections without the seconds: what `PieceStaff`/`PieceDrawing` draw) · EditHistory (ADR 0235 D9: `NamingHistory` made generic over an `EditStep`, 100 steps) · StringSpanEdit/NeckStringName (ADR 0184 — the picking editor's **Across** strip: which end of a string span a tap moves (nearer end; never crosses the ends over; a tap on an end collapses to a single-string run) and the two registers a string is named in, `short` for a strip cell and `full` for VoiceOver, answering for bass's four strings off `Instrument.stringCount` alone) · ExerciseAudioEngine (silent-default audio seam)
│   Theory   — TriadShapes (ADR 0313 D3: every close triad of a three-note chord on three adjacent strings, lowest first, and the nearest move between two; works from intervals so sus2/sus4 play as written, held against every `ChordGrip.triads` grip at every root; pure) · ChordNamer (ADR 0093 reverse-lookup: pitch-class set + optional bass → ranked [ChordCandidate] over the ChordQuality.catalog common-practice table; root-position preferred, inversions get slash names, symmetric chords return every root, keyless — so it spells by the accidental preference the caller passes, ADR 0123; pure) — the shared harmonic-analysis core the chord identifier + ear-training space (ADR 0094) consume · ScaleReference (ADR 0107 — scale as name + interval formula → pitch classes, reusing GuitarScale + the symmetric whole-tone/diminished scales; drives the custom-scale canvas guide, pure) · NoteSpelling (ADR 0123 — the app's single note-name table, `sharps`/`flats` with ♯/♭ glyphs; `keySpelling(root:relativeMajorSemitones:)` reads the circle of fifths through the parent major `relativeMajorSemitones` already encodes for the CAGED boxes and returns **nil** at the two positions nothing decides — C and F♯/G♭ — so a key context and a keyless one share one fallback: `AppSettings.accidentalPreference`. Scale/arpeggio runs stamp their answer onto the generated drill as a **transient** `FretboardDrill.keySpelling` (excluded from `CodingKeys`, like `noteGroups`/`openMidi` — no persisted-shape change); pure, preference arrives as a parameter) · NamingRepeat (ADR 0373 D1–D4 — Name the notes' Repeat cycle: when it plays at once, follows a move after 0.35 s, rests once every note is named, gives way to the loop; and the gap after a phrase, its length as played and never under 1.4 s) · AllNamed (ADR 0373 D5–D8 — the moment the last unnamed note goes, read as a change so opening a named piece is never it, and the strip's and the banner's words) · NeckCursor/NeckEditing (ADR 0235 D9 — the neck's placing, marking, joining and moving-on rules, lifted from Name the notes and shared with the tab writer; `NeckEditorVoice` holds each user's words) · TabContent (ADR 0235 D4/D5 — a written tab's notes with bar lines and sections kept as note indices, and how an insert or a removal shifts them; `normalised` is the one tidy) · TabDraft (ADR 0235 D3 — the writer's state: the one **+** slot, the picked note, and the step ↶ ↷ restore) · KeysVoicing (ADR 0358 D3 — the keys' notes for a chord: the root in the bass, the rest in close position around middle C, each chord voiced nearest the last; pure) · PieceVersionLines (ADR 0375 — a piece version's words: where it sits on the neck, how it relates to the one in use from the names alone, never a verdict, and its pill in Watch; pure)
│   Stats    — the practice log's read side (ADR 0117). SessionRecord is the plain value every stat is computed
│              over — no aggregation ever touches a @Model. PracticeLog: week/month/day windows on the calendar's
│              own firstWeekday · dailyBuckets that emit empty days too (the chart keeps its shape on a quiet week)
│              · daysActive as a bare count (the "4 of 7" denominator travels with the deferred streaks) · sittings
│              derived by grouping runs on time (30-min gap measured from the previous run's *end*, so six routine
│              blocks are one sit) · lifetime with truncated hours and no invented start date · lastPracticedByUnit,
│              the latest startedAt per unitUID — the planner's recency map, and the log's one non-stats consumer
│              (ADR 0137; rows with no unitUID are skipped, and the run *kind* is deliberately not distinguished).
│              Two invariants: a run
│              is attributed wholly to the day it *started* on, and minutes round once from summed seconds.
│              TempoTrajectory plots one drill's history grouped by notesPerBeat, so only the most recently
│              practised rhythm forms a line and the rest are counted and admitted (ADR 0121); a single run is not a
│              trajectory, and a downward line is stated as plainly as an upward one (ADR 0070).
│              Slice 2 adds TempoRecord (runs that beat that drill's own ceiling — per rhythm, and measured
│              against all history, not the window on screen) and PracticeProgress, which computes the whole
│              Practice log screen in one pure pass so the view does no arithmetic; now/calendar are params,
│              never .now/.current. There is no year tier and no placeholder for one (ADR 0117 defers it)
│              ADR 0241 adds PracticeLogPages (every week/month start from the first run's period to now, oldest
│              first, so the screen can page back; calendar periods, never rolling windows) and PracticeBreakdown
│              (*What you played*: runs grouped by kind, then unit — live name first, the logged unitLabel for a
│              deleted unit, a placeholder when the log never knew) and MinutesFigure ("<1 minute", never "0").
│              ADR 0242 adds the .metronome kind (one group in What you played, with no items to open) and
│              PracticeRunKind decodes an unknown raw value as .other, so a newer build's row can't fail an archive.
│              ADR 0295 adds PracticeBreakdown.songRows (the same runs by song, each song opening onto kinds of
│              work; every run in exactly one row) behind a By kind / By song switch on the list.
│              ADR 0298 adds By goal (PracticeBreakdown+Goal: goalRows over GoalClaims that GoalAttribution builds
│              from CandidateDeriver.resolve, the planner's own per-skill step, so a loop counts only in the mode
│              the goal would run it in and a target song counts whole; the rest is Free play, opening onto songs)
│              and GoalTitle, which names a song-template goal for its song wherever a goal is shown.
│              ADR 0299 lets a goal be a set: GoalClaim.songSourceIDs holds every song of it, and goalRows opens a
│              set onto its songs (the ones at nothing included) rather than kinds of work.
│              ADR 0269 adds PracticeProgress.day: a chosen day's figures, read off the same bucket the chart draws.
│              ADR 0351 adds PracticeRhythm (*When you play*): a month's minutes by part of the day, counted by
│              the hour a run started, and by weekday in the calendar's own week order; its sittings by length,
│              bucketed on printed minutes, with the middle sitting the shorter of two middles. A headline
│              names a part only when it is strictly the biggest on printed minutes, so a tie says nothing.
│              It adds PracticeGoals (*Goals*): By goal's rows put back in rank order, met goals then Free
│              play last, with last practised read under goalRows' own rule (a run two goals claim dates the
│              higher-ranked one only), and the middle of the month's practised days. The goal echo it
│              replaced (LongTermGoalEcho, ADR 0171 D7) is gone. PracticeLog.HoursFigure prints "1 h 20 min".
│              It adds MonthRecap (*‹Month›, in full*): one line per drill and rhythm that reached a new
│              tempo (TempoRecord, over all of history), ordered by the month's minutes; the two library
│              songs By song counts most; the month's takes and notes; and the first-week card's month.
│              RecapPicture is drawn into an image by ImageRenderer, the app's first use of it, and shared
│              as a UIImage with link metadata (SharePresenter); Save Image uses the add-only
│              NSPhotoLibraryAddUsageDescription, the app's only Photos key.
│              Core/Export/PracticeLogSpreadsheet (*Export as spreadsheet*, ADR 0351 D8): every run as a
│              CSV row, oldest first, named as What you played names it; RFC 4180 quoting, CRLF, a UTF-8
│              BOM, and an apostrophe before a cell that starts like a formula. Shared as a file through
│              ShareLink (PracticeLogSpreadsheetFile), written into ExportStaging's outbox on demand.
│   Services — Persistence (SwiftData), Sync (CloudKit, planned), AIClient (→ proxy).
│              MusicKit (browse) is PLANNED-ONLY and not shipped — no MusicKit import,
│              no MPMediaLibrary, no NSAppleMusicUsageDescription
│ Monetization — one plan (ADR 0256, 0277, 0280): `…plan.monthly2` (£0.99, auto-renewing, group *Red Moon*, a free week
│              as its intro offer) or `…plan.payonce` (£4.99, non-consumable), the founding prices for the first 30 days
│              on sale, then £2.99 and £14.99 (ADR 0280, 0319, 0410); neither family-shareable (ADR 0259). Playing and keeping are free, the Journal and the Toolkit included (ADR 0263); practising is the plan.
│              The moon themes and saving a metronome preset are on it too (ADR 0312, 0415).
│              `PlanStore` (Core/Plan, StoreKit 2) reads `currentEntitlements`, listens to `Transaction.updates`
│              and refreshes on every return to the foreground (a plain expiry mints no transaction). Pure
│              rules in `PlanAccess`. Gated screens wrap their own bodies in `PlanGated` (Features/Plan), so
│              the gate is on the screen, not at its doors. Nothing is persisted; access is read live.
│              0237's machinery stays deleted (`f3a4175` holds it); this is new code. Local products for the
│              simulator: `Configuration/RedMoon.storekit`, on the run scheme only. `scripts/run-device.sh`
│              builds with `PLAN_UNLOCKED` (Debug only), so the developer's phone has the plan; `-s` omits it.
│ Notifications — ADR 0186. `PracticeReminder` (`@MainActor @Observable`) schedules one repeating weekday
│              request per routine, decided by the pure `PracticeReminderPlan`, whose inputs are the days
│              and time the player chose plus `now` — and **nothing else**. It is handed no practice log,
│              no `lastPracticed`, no recency map, so the app cannot notice your absence even in principle
│              (D1), and a missed reminder is therefore silent by construction rather than by copy (D2).
│              Schedules live as JSON in `UserDefaults` keyed by routine `uid`: no `@Model`, no migration,
│              nothing added to the frozen schema. `NotificationPermission` / `NotificationAuthorization`
│              are shared with the trial reminder and read `authorizationStatus` **before** asking, because
│              the system prompt is one-shot for the whole app (D5 — a bug fix to shipped code).
│              A request handed over before anybody has allowed notifications is dropped by iOS, and one
│              taken away while they're off comes back with them (ADR 0409). So each time the app comes
│              forward, `PracticeReminder.look` reads the permission, once for every screen and the widget,
│              hands over whatever iOS isn't holding and takes back what it shouldn't be.
│              iOS sits behind the `ReminderCentre` protocol, so a test can stand in for it.
│              `reconcile` sweeps orphaned requests at launch from `HomeView`, against the system's own
│              pending list rather than the app's bookkeeping (D3). Taps arrive at the existing
│              `AppDelegate` and are posted to `HomeView` as a `uid` through `NotificationRouter` (D6),
│              which asks first if that would lose something (`RootNavigation.leaveFromOutside`, ADR 0387).
│   Analytics — none (ADR 0239). The app has no analytics module, no SDK and no consent state;
│              usage figures come from App Store Connect, which needs no code. ADR 0120/0147's
│              Aptabase pipeline is gone. Stored keys `analyticsEnabled`, `analyticsPromptSeen`,
│              `installDate` and `hasPracticed` stay inert on upgraded installs and are never reused.
├─────────────────────────────────────────────────────────┤
│ Apple: AVFoundation · SwiftData · MediaPlayer (lock-screen transport only)
│        planned, not shipped: MusicKit · CloudKit · Sign in with Apple
├─────────────────────────────────────────────────────────┤
│ Backend (Phase 4): Claude proxy — local dev / tiny AWS prod
└─────────────────────────────────────────────────────────┘
```

## Audio pipeline (local/iCloud files)

1. User imports a file via the Files picker → **copy the file into the app's own
   container** (`SongFileStore`, recording the leaf on `Song.audioFileName`) +
   a `SongRef(.localFile)`. A **security-scoped bookmark** is kept alongside it as
   provenance and as the pre-0148 fallback, no longer the primary path (ADR 0148).
2. Resolve to a URL via `SongAudioResolver` — owned copy → legacy bookmark →
   nothing — and load with AVFoundation. A pre-0148 song **adopts itself** on its
   first successful resolve, which is the migration; it runs only when the file is
   provably reachable, so a failure leaves the working bookmark untouched.
3. Playback through `AVAudioEngine` with a **`TimeStretcher`** for pitch-preserving speed control
   (0.25×–1.5×, `TempoMath`'s single axis — ADR 0124). That type owns the time-effect AU, its rate and
   its latency in one place (ADR 0140): the rate is stored rather than read back off the unit, so which
   AU is inside stays swappable, and the unit's smoothness follows the rate from the pure
   `StretchQuality` curve — more smoothing the further the audio is stretched, none at all at 1×.
   Since ADR 0305 it also owns **pitch**, for Another key only: whole semitones, held within six of the
   recording (`KeyShift`), written in cents on both backends and re-asserted with the rate after
   `engine.start()`. Pitch and rate never move together; there is still no varispeed.
   Two shifts add up (0305 D1). The **song's** (`Song.pitchShift`, slice 2) is applied by each of the three
   engine owners after its audio loads: `LoopRunModel.applyPitch` (loop runs, routine blocks and previews,
   and through `ContinuousLoopPlayer` Active listening, improvising and Watch it on the neck),
   `SongPlayAlongModel`, and `WaveformPracticeModel.applySongShift`, which the song player calls again when
   Edit song changes the shift over it. **Active listening's** session shift sits on top, in
   `LoopRunModel.setSessionShift`; the engine plays `KeyShift.total(song:session:)`.
   A loop's piece is **stored against the recording** (D5) and moved through `PieceTranscription.moved(by:)`:
   up by the song's shift to show and edit it (`Loop.heardTranscription`), down again to save it
   (`setHeardTranscription`). Frets never move; the open strings and names said by ear do, and
   `PieceTuning` names the strings again (*Standard* at +1 saves as *Half step down*). `PieceRefret` offers
   to move frets placed before the shift changed (Q5).
4. Generate the waveform from an offline read / audio tap (mirrored bars).
5. Playhead, loops, and markers are all positions in seconds, independent of
   speed. The published `currentTime` is **heard** time, not rendered time: the stretcher's
   rate-dependent latency is subtracted once, in `updateCurrentTime`, via the pure
   `AudioMath.heardPlayhead` (ADR 0140). Because the in-song click measures each beat from that same
   value, one subtraction corrects both the metronome and the waveform cursor — the loop *iteration*
   count is deliberately left on the rendered clock so a wrap can't step the ADR-0013 ramp early.

**Current status:** stages 3–5 exist as `PracticeAudioEngine` (player →
`TimeStretcher` → mixer; play/pause/seek/rate + a published `currentTime`) with pure
helpers in `AudioMath` and `StretchQuality` (unit-tested). Stages 1–2 (file import) now exist:
`SongImporter` (the `LibraryView` file picker) **copies the file into the app's own
storage** (`SongFileStore`) and keeps a security-scoped bookmark as provenance and legacy
fallback; `SongAudioResolver` prefers the copy, so a library restored from a device backup
still plays (ADR 0148); `SongRelinker` repairs a song whose audio is gone by re-pointing it at a file under its existing `sourceID`, so nothing attached to it is lost — offered both at the failure (`AudioUnavailableNotice`) and, since **ADR 0152**, unconditionally from `SongDetailsSheet` (*Song details › Audio file*, `SongAudioScreen`, a screen one tap down since ADR 0258), because a relink onto a readable-but-*wrong* file succeeds and so never raises the failure the only other door hung on. The generated arpeggio (`SampleToneGenerator`) remains only as the
preview/dev sample — the bundled demo song was dropped with ADR 0148 §7. Tap-to-seek, scrub,
A/B-span set, and edge-drag are driven by the waveform **gesture engine** (pure math
in `WaveformGesture` + the pure `ABSpan` state machine, ADR 0005 / 0041). Loop creation
is the **A/B span**: tap the A/B control to set A then B (or hold-drag to paint it), the
ephemeral span loops with no confirm gate, its A / B handles drag in place, "Save as loop"
persists it, and the slider on a saved loop's row lifts it back into A/B to re-edit (ADR 0063: its edge
no longer drags) — the old
Fine mode and capture/confirm flow are retired. The gesture engine also handles
**pinch-to-zoom** — a **page-mode**
viewport (owned `zoomSpan` + `viewportStart`): the window holds still while the
playhead sweeps across it, then pages forward at ~90% (`WaveformGesture.pagedStart`),
with a Fit / 1× reset (ADR 0010). When zoomed in, the visible window is **re-downsampled
from the source file at full detail** (`WaveformExtractor.extractWindow` → the same
`AudioMath.downsample`, off the main actor, debounced on viewport settle and cached by
window) so a deep zoom resolves real transients instead of stretching the stored
whole-song envelope; the stored 512-bar envelope stays the zoomed-out and fallback path
(ADR 0020). At draw time each bar's normalised height passes through the pure
`WaveformAmplitude` gamma curve — display-only dynamic-range compression for a fuller,
calmer skyline; the snap/marker math still reads the raw peaks (ADR 0049). On a gesture
**release** — a dragged A/B edge or a tap-seek —
the boundary **snaps to a nearby marker or saved-loop edge** if one is within an
on-screen tolerance (pure `WaveformGesture.snap`, candidates sourced and tolerance
scaled by zoom in `WaveformPracticeModel+Snap.swift`, light haptic on a catch);
continuous scrub and the minimap stay un-snapped (ADR 0021). Where the player has asked for
it, a drag ticks as it goes over a marker, a loop's edge, a bar or a beat, and a playing song
taps on each bar: the pure `SongLines` and `DragDetents` say what was crossed, and
`WaveformPracticeModel+Feel.swift` is the haptic (ADR 0441). When a song has a **BPM
and a downbeat anchor** (`Song.downbeatSeconds`), pure `BeatGrid` turns tempo + phase
into per-beat song fractions (flagging bar-start downbeats, 4/4); these are drawn as a
faint, density-aware grid behind the bars and **added to the snap candidates**, so a
release also catches the pulse — no grid is drawn or snapped to without both BPM and
the anchor (ADR 0022). Since **ADR 0154** a song may carry **more than one anchor**
(`Song.extraDownbeatSeconds` beside the primary, read together as `downbeatAnchors`):
one tempo plus one anchor is a straight line, and phase error accumulates as
∫(played − stored)·dt away from it, so a click set against a hand-played, unquantised
beat locks, slides out and slides back. `BeatGrid.beats(…anchors:…)` runs beats forward
from each anchor to the next — **restarting the bar count at each one**, since an anchor
*is* a 1 — under a single invariant that keeps it total: no two beats may be *closer*
than half an interval (so a beat crowding the next anchor is dropped, and near-duplicate
anchors collapse). The single-anchor entry point delegates to it, byte-identically.
**ADR 0281** adds a **beat map**: `Song.beatTimes` (additive, declaration-default `[Double]`)
holds every beat in seconds, and `BeatGrid.beats(bpm:map:duration:anchors:beatsPerBar:)` is the
one entry point every reader calls (the waveform through its memoised `GridKey`, which includes
the map; `SongMapInput.grid`; `CountGrid`, whose slot width becomes the local beat). With a map,
pure `BeatMap.extended` carries it to both ends of the song at the tempo there, each anchor marks
the nearest beat as a 1, and `preciseBPM` holds the map's median. Maps come from the BPM sheet's
pushed **Tap through the song** screen: taps snapped onto a clear peak of the B1 onset envelope
(`BeatMap.snapped`), then sorted, de-duplicated and gap-filled (`BeatMap.fromTaps`) in
`WaveformPracticeModel+BeatMap`. The archive's `SongRecord.beatTimes` is optional (ADR 0212 D3). A **seek release splits by gesture** (ADR 0080): a **tap** ("take
me to that structure") snaps to the full set including beats, while a free **scrub** ("put
the playhead exactly here") drops the dense beat grid and catches only the sparse landmarks
(markers + loop edges) — the same candidate set the minimap uses, so a deliberate scrub
between beats lands where the finger lifts. Beat snap for *placement* (loop-edge commit,
Fine-handle release, the downbeat) is unaffected; only the seek scrub stops catching beats.
**ADR 0194 narrows that pair without collapsing it**: one `SeekSnapping` preference —
`Structure and beat` (default, today) / `Structure only` / `Off` — where `includesBeats(scrubbing:)`
takes the *gesture*, so a scrub drops the grid at every setting that snaps and the middle value only
makes a **tap** behave the way a scrub always has. Read off `AppSettings` at release, the way
`zoomFollowsPlayhead` is read at pinch. Scoped to **seeking**, on the detail waveform and the
minimap alike (the strip already excludes beats, so `Off` is the only value that reaches it);
loop-edge releases and ADR 0099's neighbour-aware yielding are deliberately out of reach, since
`Off` there would make loops hard to place at all. Tempo and the downbeat are set behind the **metronome control** on the speed bar (`BPMSheet`, opened by holding it — or by a plain tap while the song has no tempo, the state it badges; ADR 0124 retired the "Set BPM" capsule and gave its slot to whole-song **repeat**; **ADR 0170 made that control the *only* handle on the editor**, specialising the BPM callout beside it into a gateway *out* — see below):
the sheet opens on **Find the tempo** (the on-device estimate) and holds its tempo, with where it
came from, in the pure `TempoDraft` (ADR 0284); **Tap along**, a pushed page, captures the engine's
song-time per tap (pure `TempoMath.bpm(fromTapTimes:)`, so in-loop / slowed tapping reads the true
tempo), **Type a tempo** takes a number, and **the 1** is
placed by a draggable waveform handle that **snaps to the loudest transient** near the drop
(pure `TempoPeaks.snap`, against the displayed bars so a deep zoom sharpens it). Tempo is
persisted full-precision in `Song.preciseBPM` — an **additive** optional so SwiftData
lightweight migration is safe (a type change on `bpm` is not); `Song.bpm: Int?` remains the
rounded display mirror and `Song.tempoBPM` feeds the `Double`-tempo `BeatGrid` so the grid
doesn't drift across a long song (ADR 0024). The sheet can also **estimate the tempo
on-device** (ADR 0004, rung 2): `WaveformExtractor.extractOnsetEnvelope` decodes the
source to a ~100 Hz onset-strength curve off the main actor: **spectral flux**
(`AudioMath.spectralFlux`, Accelerate's FFT over a ~46 ms Hann window, magnitudes summed into
semitone-wide bands from 30 Hz to 16 kHz, log-compressed, and each band's rise from the frame
before summed). It replaced a frame-RMS rise envelope, which heard only things getting louder, so
a melody at an even level (a song without drums) gave no tempo or a wrong one; flux hears the
energy of a new note arriving in bands that were quiet. Pure `TempoEstimator.estimateBPM`
takes the autocorrelation peak of that curve, weighting each candidate lag by a log-normal
**tempo prior** (~120 BPM) to fold the common half/double-tempo error; a flat/ambient curve
yields `nil` (no confident read). That one-beat lag is read in 10 ms frames, so
`TempoEstimator.refined` reads the same autocorrelation at the lag of 2, 3, 4, 6, 8… beats,
each searched within 4 frames of the last reading. A weak peak is skipped, and a peak on the window's
edge stops the search. The tempo comes out exact on a steady song (*Binta*: 83.9 → 83.00, ADR 0282). It also places **the 1**: a comb-filter
(`TempoEstimator.estimateDownbeat`) slides a pulse train at the detected period across the
envelope and keeps the phase whose beats collect the most onset energy — pinning the beat
phase to real hits (the *bar-1* beat isn't disambiguated, so the anchor can sit a beat off).
The estimate only **prefills** the sheet (BPM + downbeat) flagged as estimated — the user
still confirms it, so speed never depends on a guess. A 1 a beat off is fixed by ear in the same
sheet (ADR 0283): **Which beat is the 1?** moves it by whole beats of the grid Done would leave
(pure `BeatGrid.one`, held with the chosen beat in `DownbeatChoice`), while the sheet's own **Click**
plays those values before Done. The model builds that preview grid with `gridIfCommitted`, which
applies `commitTempo`'s rules, and hands the engine's click back to the song when the sheet closes
(`endClickPreview`). An active loop **loops
continuously, gaplessly and click-free** — the
engine pre-renders the loop region into a buffer whose seam is equal-power
**crossfaded** (`AudioMath.crossfadeGains`) and plays it on `.loops`, so the wrap is
both gapless and free of the splice click; the visual playhead wraps via pure
`AudioMath.loopedPlayhead`, decoupled from the audio (region math in
`AudioMath.loopSegment`; ADRs 0006 & 0008). Playback is surfaced to the system
**lock screen / Control Center / Dynamic Island** (play/pause only) by a `NowPlayingController` —
one producer's handle, which pushes a pure, unit-tested `NowPlayingState` (`reportedRate` = speed
while playing, 0 when paused). The metronome engine is titled by what it plays for (`nameOnLockScreen`, ADR 0402): the
exercise a run or a freeform block hands it, or *Metronome*. The two process-global centers have **one writer**, `NowPlayingHub`
(ADR 0303): every producer that can sound for more than a few seconds — the song screen, the
metronome, a loop run, a continuous loop, a song block, a take — *claims* the lock screen while it
plays and *lets go* when it stops, and the pure, unit-tested `NowPlayingClaims` decides what shows:
the newest claim owns it, an update from beneath is kept but not drawn, and letting go hands back to
the claim beneath (or clears). That is what keeps a routine's incoming block on the lock screen while
the outgoing one tears down (they overlap, ADR 0129). The hub registers the remote-command targets
while any claim is held and looks the owner up per command, so no closure keeps an engine alive. The
artwork is **`DefaultArtwork`, the App Icon's own render** (`derive-brand-svgs.py --app-icon` copies
it), since imported songs carry no embedded cover art. It stays Blood Moon's whatever the theme or the
icon the player keeps (ADR 0312 D3, ADR 0314 D5).

**A call pauses the transport** (ADR 0323). A call, Siri, an alarm or another app's audio stops the
non-mixing `.playback` session's audio without telling the engine, and so does the output going away
(headphones out). `PracticeAudioEngine`, `StandaloneMetronomeEngine` and `RecordingPlayer` each hold an
`AudioInterruptionObserver` and pause themselves; an owner with a transport of its own is told through
`PracticeAudioEngine.onInterrupted` (`LoopRunModel` pauses a ramp run, `ContinuousLoopPlayer` stops as
its lock-screen pause does, `SongPlayAlongModel` pauses). Nothing resumes by itself. The next start
reasserts the session the system deactivated, and the Metronome's Resume restarts its engine if it isn't running, whatever
stopped it. iOS can refuse to start an engine, as it may during a call, and `AVAudioPlayerNode.play()` on one that isn't
running does nothing and says nothing, so `AudioPlumbing.startIfNeeded` returns whether it runs and everything that plays a
node asks (ADR 0405 D8): `StandaloneMetronomeEngine` stays stopped or paused, and `PracticeAudioEngine` tells its owner it was
interrupted. Under `-uiTesting` in Debug, `UITestInterruptionDrill` answers a Darwin notification from a UI test with the
system's interruption, since a simulator can't ring.

On the song screen, `WaveformPracticeView.onDisappear` → `model.endPlaybackSession()` lets go of the lock screen and
calls `engine.stop()` (halt → deactivate the session), so
audio stops on leaving the screen — while
backgrounding mid-practice keeps playing under the existing `audio`
`UIBackgroundMode` (ADR 0025). A continuous loop's lock-screen pause **stops** it and play starts it
again (it has no paused state its screens understand), finishing a host's take first via
`onRemoteStop`; a loop's lock-screen clock is sounding time (`PlayClock`). A **metronome** can click over the song
(transport **Click** toggle): pure `MetronomeSchedule` takes the `BeatGrid`
(in source seconds), the playhead, and the playback rate and returns the beats
due in the next ~1 s with **how far ahead each sounds** — `delay = (beat − now) /
rate`, so the click *follows playback speed* (50% → half-BPM, locked to the slowed
track). The audio is a `ClickVoice`: a second `AVAudioPlayerNode` on the **same
engine** wired straight to the mixer (bypassing time-pitch, so ticks aren't
stretched) with three synthesized buffers (accented downbeat / plain beat / a quieter
subdivision tick — ADR 0043 slice 5, selected per click via `ClickLevel`). The three
buffers are voiced by a user-selectable **`ClickTimbre`** (Click / Wood block / Rim / Beep —
pure PCM synthesis, no sample assets, hybrid-ready; ADR 0114): `ClickVoice.loadTimbre` rebuilds
them from `AppSettings.clickTimbre` at each playback start, so both this in-song click and the
standalone tool stay in sync, and a Settings audition (`MetronomeSoundPreviewPlayer`, its own
throwaway engine) never touches a live session. The
engine refreshes the schedule on a 0.03 s **metronome timer**, deduping by a watermark,
and flushes-and-refills on any discontinuity (rate / seek / loop / pause). The **visual
playhead** is on its own clock: a `CADisplayLink` (`DisplayLinkTicker`) samples the audio
render position once per display frame (vsync-aligned, 60/120 Hz) so it glides rather than
stepping at the timer's sub-refresh cadence (ADR 0054). It's
enabled only when the grid exists (BPM + the 1) and **never writes back** to the
song's tempo; it's silenced on pause and screen exit (ADR 0026).

A **standalone metronome** (ADR 0043, `Features/Metronome/`) reuses the same pieces
without a song. `StandaloneMetronomeEngine` (`Core/Audio/`) owns its **own**
`AVAudioEngine` + `ClickVoice` and *generates* its grid with the pure `MetronomeBeats`
(BPM + beats-per-bar → ascending `(time, isDownbeat)` pairs). **Steadiness comes from the
sample clock:** every click is scheduled at an *absolute* sample position on the click
node's timeline, so the tempo is locked to the audio hardware and can't wander with timer
jitter. **The look-ahead is filled off the main thread** (ADR 0325): `MetronomeScheduler`
runs a 10 ms `DispatchSourceTimer` on its own `.userInteractive` queue, queuing 100 ms ahead
through a `ClickVoice.Handle`, and the decision of what each tick sounds as is the pure
`MetronomeTimeline`, a value behind a lock that the main thread writes tempo, grid and flags
into. Nothing queued is ever flushed to apply an edit, since a node can only cancel all it
holds: a tempo change splices at the last queued tick (`MetronomeGrid`, ADR 0047), and a
meter or subdivision change starts a new grid segment at the next downbeat. A click that's
turned off isn't queued, but for a count-in's beats (`clickIsOff`, ADR 0423); its node stays at
its fader's level, since iOS takes in a change of volume only as the next sound starts. The engine's
own 20 ms main-thread timer (common run-loop modes) drives only the session clock, the
ramp, the count-in and the lit dot. How each beat sounds is the engine's `beatStates`
(`BeatState`: accent, beat, ghost, off), kept apart from the meter and stored on an
exercise or a metronome preset in `MetronomeSetup`. On both that payload also carries the
subdivision and the swing (on an exercise since ADR 0365: the click's, never derived from the
drill's Rhythm, and never in the retired `subdivisionRaw` column), and the band
(`BandSetup`: each part's switch, settings and level, ADR 0364 D9; on an exercise since ADR 0368, its
chords since ADR 0369, kept by `BandSetup.forExercise` with the drone's *follow the chords* off, since
an exercise's drone follows the drill), each field read on its own and
held to its control's range as it is read. An exercise's whole click is `Exercise.clickFeel`, and
everything that plays one goes through `StandaloneMetronomeEngine.setClick(of:)`: its run, a
routine block's preview and a freeform block's click. Its band goes on through `setBand(of:)`
(`+ExerciseBand`), which only an engine built for an exercise takes, so a run and a routine's block
play it and the previews and a freeform block don't (ADR 0368 D8). `Exercise.setBand` writes it back
only when it differs from the band read, so a band a later build kept isn't rewritten by a run that
changed nothing. A preset goes
back on through `StandaloneMetronomeEngine.load(_:)` (`+Preset`): the ramp stops, the bar, the
subdivision and the swing land as one `ClickFeel.load` (the subdivision first, so a saved row with
every beat off isn't refilled), then the tempo, then each part as its page would change it, the
chords from their first bar and before the drone, which holds their key while it follows them. A
preset with no band loads as the click alone. What the Metronome last played (`LastPlayedClick`) goes back on
the same way, over the band as it was left, whenever it opens from Home (`asLastPlayed`, ADR 0415 D2) and
when a button outside Red Moon starts the click (ADR 0405). **The bar is one value** (ADR 0326): `ClickFeel`
(`Core/Models/`, pure) holds the meter, the beat row, its grouping, the subdivision and the
swing, with the rules that keep them consistent (`BeatPattern` fills the row; a new grouping
refills it; swing needs pairs). The engine writes it only through `changeFeel(_:)`, which
hands the scheduler a `ClickGrid` carrying the grouping (part of the bar's shape, so a new one
waits for the downbeat) and the swing ratio (`ClickGrid.swingDelay` moves the second tick of
each pair; beats never move). An off beat silences only itself; a withdrawn bar's downbeat is
the row's own. The same scheduler doubles as a **strum-rhythm preview**
(`StandaloneMetronomeEngine+Strum`, ADR 0071 R5): armed with a `StrumSchedule` (built from the pure
`StrumPattern.clickIntensities`), each sub-tick's click level comes from the pattern's slots (rests
silent) instead of the meter — a rhythm reference, no pitch — driven by a thin `StrumPatternPreviewPlayer`. The on-screen **beat-flash indicator** (on the
metronome, also the row's editor: `BeatIndicator(editable:)`, ADR 0326) reads
`beatInBar` and `tickInBeat`, derived from the render head shifted back by the output latency so the lit
dot lands on the *heard* click rather than leading it (the latency read at Start, on Resume and on every
route change, through `AudioInterruptionObserver`'s `onRouteChange`, ADR 0363 D8); `currentBeat` counts the whole play
stretch and is not reset by an edit (ADR 0325). Meter is the pure `TimeSignature`
(named presets — 4/4 pop, 3/4 waltz, 6/8, 12/8 slow blues, … — each carrying its accent
pattern); BPM is the click rate and the accent pattern picks the strong clicks. A
**Recorded one-shots on the click's clock** (ADR 0327, Debug only so far). 1.7's grooves and chords
will be built from recordings, and the first piece of that is built early for the recording session's
test batch: `SampleVoice` (`Core/Audio/`) is a pool of 16 `AVAudioPlayerNode`s on the main mixer, so
ringing hits overlap. A hit is handed over at a sample on the **click node's** timeline and converted
through node time to its pool node's own, so it lands on its click's sample however each node was
started; a hit takes a node whose last hit has ended, or cuts the oldest ring. `SampleFileLoader`
decodes a file with `AVAudioFile` to mono 44.1 kHz and trims nothing, and the pure `SampleAnalysis`
measures those same samples (onset, peak, body, ring, tail, clipping, pitch against `SampleName`, the
brief's file names). The Developer screen *Audition recordings* plays them through a
`SampleAuditionPlayer` with its own engine and driver thread, whose `AuditionSchedule` lays a
`SampleKit` (layers and takes) on the metronome's own `MetronomeTimeline`. All of it stays inside
`#if DEBUG`: the shipping band plays its recordings through its own voice instead (`NoteVoice`,
below), the keys since ADR 0358 and the drums since ADR 0361. The samples themselves are cut from five
CC0 libraries by `scripts/cut-sounds.py` (ADR 0357): the kit (with two kicks, `kick` and `kick_jazz`),
keys and guitar, each traced to its source file in a `provenance.json`; the libraries and the cut files
stay outside the repo.

**The synthesised drone** (ADR 0352; in the metronome since ADR 0353). `DroneSynth` (pure, Accelerate) builds a
loop of about six seconds in which every harmonic, detuned copy and breath makes a whole number of
cycles, its phase counted in integers, so the loop has no seam; the root's cycles are even, so the
fifth is an exact 3:2, and the loop's length is chosen per key to put the root within 0.01 cent.
Every loop is brought to one RMS, under a peak ceiling derived from the loudest click.
`DroneSchedule` (pure) decides the drone's **layers**, each a loop with its fades fixed to the sample
on the click's timeline: a swell in on the first downbeat that isn't a count-in's (the timeline marks a
ramp's count-in beats as it queues them, `MetronomeTimeline.Beat.countsIn`, so the drone comes in on the
bar the count-in counts in to, ADR 0360 D1; a drone already sounding plays on through one), an equal-power crossover at the next
downbeat for a new key, sound, voice or register, and a fade out for off, Pause and Stop. It follows
the downbeats `MetronomeTimeline.fillBars` reports, **every** downbeat whether it sounds or not, so a
beat turned off in the row, click withdrawal, a meter change and a tempo splice all carry it. The drone is **rendered, not
queued**: `DroneVoice` is an `AVAudioSourceNode` whose render block asks `DroneRenderer` for each slice
as the hardware pulls it, so it can't run dry when the screen is off (the reason it was rebuilt; a
queued drone broke up on the phone's speaker). The render path allocates nothing and only
tries its lock; `DroneFeed` hands it the layers, keeps each loop until the audio thread has moved past
it, and places a change no earlier than what the audio thread can have rendered, plus its latest slice
(not its largest: a phone asleep renders 85 ms at a time, and that margin outlasted the sleep). The click is still
queued 100 ms ahead. `MetronomeScheduler` drives `DroneFeed` under its own lock on each fill, after
the clicks, and measures the drone's offset against the click's clock once per play stretch.
`MetronomeDrone` (main actor) holds the player's `DroneSettings`, persists each change and builds a
new loop off the main thread. The engine's `BandHost` (ADR 0368) says who owns one: the free-play
screen's (`.metronome`), whose settings are app settings, and an exercise's run (`.exercise`), whose
drone starts from the exercise, keeps nothing in app settings (its `defaults` is `nil`), builds its
loop only once it's on, and plays in the drill's key while it follows the drill (`follow(drillKey:)`,
`playedKey`). What's heard before Start has a third (`.preview`, ADR 0430, below): chords and drums, no drone. An exercise's
`MetronomeChords` (ADR 0369) is built the same way, with no `defaults`: it reads the
drill's chords as a `DrillHarmony` (`Exercise.drillHarmony`, a `ChordLoop` the band can follow, or why
not) and plays them while *Follow the drill's chords* is on, never storing them (`follow(drill:drillKey:)`,
`playedLoop`); a loop of its own plays in the drill's key and is kept in the key it was last changed in.
A minor drill's (`FretboardDrill.readsAsMinor`) plays i–iv–i–v in place of the band's first bars while the
exercise keeps no chords of its own (`loopIsTheStart`, set by `putOn`), so nothing new is stored.
Its `ChordSchedule` counts bars from the drill's first (`inStepWithTheDrill`), so chords that load late
come in on the drill's bar. The drone never joins the chords' key there (`joinBandKey` is the
metronome's). What the exercise's holds step by is a `HeldPhrase` (0369 D4): the drill's phrase
(`Exercise.drillPhrase`, ADR 0367 D4) and, while the chords play a loop of the drill's own with
`ChordsSettings.keepsInStep` on, their bars, met at the least common multiple. `Exercise.phrase` reads it
with the stored band, for the block preview, the planner and a routine; the run screen reads the
engine's chords (`MetronomeChords.barsInStep`), so a change on the band sheet reaches the rows at once.
While a run plays with the chords on, `RunChordCardView` (0369 D5) reads the bar heard off the engine's
`stage.chord`, as the metronome's card does, and the pure `RunChordCard` adds each chord's numeral,
read against the loop's key (`ChordNumeral.read`). **The drill's own notes** (ADR 0416) are a fourth part, and only
this host has them. `DrillLine` (pure) reads the drill as Hear does, slot by slot in whole parts of a beat;
`DrillNotesSchedule` (pure) puts it on the click's beats from the first after the count-in, and goes through the same
`NotesFeed`, `NoteVoice` and `GuitarBank` as the guitar's chords; `MetronomeNotes` (main actor) holds `NotesSettings` and
loads the recordings while it's on. The board and the sound agree because both count from the beat the count-in ends on,
which the engine works out before a play begins (`countInBeats`): the timeline marks the count-in's beats with it for the
band, and `MetronomeStage.originBeat` keeps it for `RunWalk`, which the board, the strumming lane and the chord strip read.
`ClickGrid.written(at:)` undoes the click's swing for the light, where `MetronomeTimeline.Beat.sample(ofPart:of:swung:)`
puts it in for the sound. A beat's notes are placed together as it comes into the look-ahead, so when the tempo changes
part-way through one, `MetronomeTimeline.setTempo` says what moved (`Retiming`) and the schedule moves them. The drums and
the chords don't do this yet (`docs/backlog.md`). Every other player (`.none`) has the click alone. Stopping with the drone sounding hands over a fade first, and the engine stops and
releases the session 0.3 s later. The Debug screen it was first heard on (*Hear the drone*) never
shipped; its lessons are `docs/audio-gotchas.md`.

**The keys** (ADR 0358). A piano plays the bars of a `ChordLoop` (pure, in `Core/Models`): up to 64
`LoopBar`s, each one chord, or two since ADR 0372 (a `LoopSplit`: a second chord from a later beat), each
chord kept as written (letter, accidental, type) so it is named as the player chose it, or empty (*No
chord*, **Clear**), where the keys rest. `LoopBar.chord(atBeat:)` is the one place a beat's chord is read:
`ChordSchedule` asks it every beat and strikes on a change whatever the comp (0372 D4), and the playing
view's `ChordCard` counts *Now* and *Next* by it. A bar saved as one chord still decodes (0372 D8). Its key is the band's key, and setting it moves
every chord into it (`setKey`, 0358 D5), so the chords, the drone and *Start from* agree.
`ChordSchedule` (pure) turns it into **notes**, each a MIDI number with a start and an end on the
click's timeline. Like the drone, it comes in on the first downbeat that isn't a count-in's (ADR 0360
D1). It strikes on the beats `MetronomeTimeline.Fill.beats` reports, on a beat or a fourth of the way on, where the
rhythm says (ADR 0431, below). Push brings each chord in on the *and* of 4 before its bar. The whole chord struck again is
damped where the next strike begins (0.1 s), a change is adopted at the next downbeat in the loop's place (*Start from* goes
back to bar 1), and a strike the audio thread has already passed is placed at the earliest frame it
can still reach and counted. `KeysVoicing` chooses the notes. The keys are **rendered, as the drone
is**: `NoteVoice` is an `AVAudioSourceNode`, and its `NoteRenderer` plays each note from the nearest of
`KeysBank`'s 17 recordings (MIDI 36–84, three semitones apart, decoded to mono floats from the AAC
files in `Resources/Keys/`), resampled by linear interpolation through Accelerate, with the damp as
a gain ramp; the render path allocates nothing and only tries its lock. `ChordsFeed`
(`NotesFeed<ChordSchedule>`) hands it the notes and keeps each set (and the bank) alive until the
audio thread has moved past it, as `DroneFeed` does. `MetronomeScheduler` fills it after the drone on each fill, using the drone's
measured offset. While the keys play, the scheduler's look-ahead is three of the latest render slices
and a little more when that beats 100 ms (`horizonFrames`), so a strike is placed before the audio
thread can have rendered past it (ADR 0358 D7, amending 0325). A locked phone renders 85 ms at a time,
and with the screen off a fill can wait a third of a second, so asleep it adds half a second for the
wait: 768 ms at 44.1 kHz, kept for 3 s after the phone wakes by `LookAheadSlice` (ADR 0362 D8).
`MetronomeChords` (main actor) holds the player's `ChordsSettings`, persists each
change, and loads the bank off the main thread when Chords is turned on: until it has loaded, the
chords wait, and they come in at the next downbeat after. With *Follow the chords' key*
(`DroneSettings.followsChords`), the drone takes the loop's key. Each shipped file is traced to its
source WAV in `Resources/Keys/keys-provenance.json`, written by `scripts/encode-keys.py`, which checks
the WAV against the cut's provenance and the encoded length against the WAV's. While a take records
through a speaker, `BandDuck` (pure) turns the drone and the chords down 10 dB (`duck` on
`MetronomeDrone` and `MetronomeChords`, multiplying each one's level); the engine keeps the value in
`bandDuck` and applies it as each play stretch begins, so a take ending at Stop doesn't lift the
drone's fade-out (ADR 0360 D2). Every host reads the rule from the controller recording the take
(`RecordingController.backingGain`). **A loop's song reads it too** (ADR 0414 D1): `PracticeAudioEngine` has a
mixer of the song's own, `songLevel`, between the time stretch and the main mixer, because the main mixer carries
the in-song click and Apple doesn't promise a player node's volume through an effect. `setSongDuck` moves it at
once while stopped and over `BandDuck.seconds` while playing. `LoopTransport.toggle` and
`LoopRunView.commitAndStart` set it before the song sounds, and an `onChange` of `backingGain` lifts it when a
take ends and the loop plays on.

**The bar the screen shows is the bar heard** (ADR 0363 D8). `ChordSchedule.bar` moves on as the fill
passes a downbeat, which is up to the look-ahead (768 ms asleep) before it sounds, so nothing on screen
reads it. The schedule notes each downbeat it passes instead (`ChordSchedule.downbeats`: the frame, the
bar of the loop it begins, `nil` while the chords aren't in, and the loop as it then stood; the last
16), and `MetronomeScheduler.hearing(latencyFrames:)` reads, under the lock and from one render head,
the heard beat (`MetronomeTimeline.Heard`, which now carries its bar since the play began and its
bar's length in beats) and the last of those downbeats at or before the heard position: both at the
render head less the output latency, where the beat row's lit dot is read (0325), in the pure
`MetronomeScheduler.Hearing(render:latencyFrames:timeline:chords:)`, so the latency is unit-tested. The
engine's tick hands that to the pure `MetronomeStage` (`StandaloneMetronomeEngine+Stage`) and publishes
it only when it changes, about once a bar, so the title line redraws only then. The chord card also
reads the heard beat, for its count and its strip, so it redraws once a beat, in a view of its own as
the dots are; the ramp's words, which read the ramp's counter, have one too.

**The rhythms** (ADR 0431). `ChordRhythm` (pure) names all of them, for the keys and the guitar alike, and `shelves(for:beatsPerBar:)`
says which a sound offers in a meter. Each plays in one of three ways:
- **a figure** (`ChordFigure`: On 1, Two-feel, Charleston, Push, and Mix, which draws one a bar from `SeededRandom`): the whole
  chord, struck in halves of a beat;
- **a bar of strikes** (`ChordStrike`: a fourth of a beat, a `ChordStroke` that says what of the chord it plays, how long for and
  whether it's loud): a `ChordPattern` (Boom-chick, Bossa, Stabs, Up and down, Rolling, Travis), a `StrumPattern` of the app's,
  or the player's own `OwnRhythm`, kept in the loop as `{"4": [2, 0, 1, …]}`, a bar for each meter. `ChordLoop.strikes` is the
  one place a bar of them is read;
- **On 1**, in a meter it has no bar for.

`GuitarStrumming.crossed` turns a stroke into strings and `KeysHands` turns it into notes, so a rhythm is written once. A pattern
begins again on a split bar's second chord. Strikes between the beats fall where the groove's own hits do: `DrumSchedule.marking`
gives each beat the places of its groove's sixteenths (`DrumGroove.offbeats`, `Beat.offbeats`) before the chords are filled, and
with no drums they're the click's.

**The guitar** (ADR 0362). The chords' second sound, picked on the page: `ChordLoop.sound` is
`.keys` or `.guitar`, and each keeps its own rhythm (`rhythm`, `guitarRhythm`; `picked` is the one for the sound playing). The same
`ChordSchedule` plays both. The hard pick plays a comp's
strike on the bar's first place (or Push's, before it) and any loud strike; the medium the
rest. A strum's first stroke isn't picked harder: in Down-up it stood out and the up-strum cut it
short (D4). The
guitar's hands are
`GuitarHand` (pure, held by the schedule): it frets each chord's shape from `ProgressionResolver.shape`
(an open library shape where one fits, else the lowest curated grip; frets 0–13) and gives each string
one voice. A restruck string stops its last note over 25 ms, a down-strum or a new chord's first
stroke stops the strings it leaves out, and a muted strum stops everything over 60 ms, then sounds the
choked pick of each string it crosses, its two takes alternating. `GuitarStrumming` (pure) is the
recipe: 11 ms a string down, low to high; 9 ms across the top three up, 6 dB quieter; a muted stroke
goes down on a beat and up on an *and*. Each note says its voice (`.key`, `.string(n, hard:)`,
`.muted(n, take:)`) and its damp, so the one `NoteRenderer` holds keys and strings together: **the
damp is a property of each note**, not of the renderer (the drums' notes carry their 30 ms choke the
same way). `ChordsBank` holds whichever banks are loaded and maps each note to the nearest recording,
for the guitar whichever string it was recorded on. A change of sound lands at the next downbeat, the
other sound's notes held to there; a sound whose bank hasn't loaded strikes nothing, and comes in at the
first downbeat after
it arrives. `MetronomeChords` loads a sound's bank when it is picked with Chords on, and a new play
keeps only the bank of the sound it plays. `GuitarBank` holds Meta Steel Guitar's medium and hard
picks: 13 notes, MIDI 40–76 three semitones apart, each ringing up to 8 s, from the AAC files in
`Resources/Guitar/` (each traced in `guitar-provenance.json`, written by `scripts/encode-guitar.py`),
decoded through `DecodedRecordings` like the keys', about 35 MB. Three more, G5, B♭5 and C6, have the
medium pick alone (`GuitarBank.mediumOnly`, ADR 0381 D6), for a note played alone up the high e: no chord
shape reaches past F5, so the band never plays them. It makes the two muted takes as it
loads, each medium note's first 120 ms falling away at 11 or 12 ms, though no rhythm the page offers
plays them yet (D7). A bar that's all up-strums, as Reggae is, plays 9 dB up (`GuitarStrumming.upsAloneGain`), and a string or
three picked alone a little up too; on the keys a busy bar plays 2.5 dB down (`KeysHands.isBusy`). So every rhythm is about as loud
(ADR 0431 D7). `ChordSchedule.ringSeconds` (9 s) lets a note go only once it has rung out:
the guitar's 8 s last 8.5 s played a semitone down.

**The quizzes' guitar** (ADR 0378 D6, slice 1). The quizzes have a player of their own beside the
band, because the band takes a root and a quality, not a shape, and plays only on its transport.
`GuitarPhrase` (pure) is what it plays: strings picked at frets, each at a time into the phrase and at
a share of a note's power, and lifts, the strings let go. It builds:
- a note;
- an interval, either the second note `intervalGap` (0.8 s) after the first, which lets go as the
  second is picked, or the two together as a down-strum crosses them;
- a shape;
- a chord, fretted from `ProgressionResolver.shape` as the band frets it;
- a progression, a chord every 1.15 s, each lifting the strings it leaves out (0362 D4).

Strings picked together share a note's power, at 1/√n each. `QuizGuitarScore` (pure, a `PlayedNotes`)
places a phrase on a sample the audio thread hasn't reached. A string struck again or lifted stops over
25 ms. A new phrase stops what the last left sounding over 60 ms and drops what it still had to play.
Each note is read from the nearest medium recording in `GuitarBank`. Every recording is brought from its
measured loudness (`recordedLoudness`: G2 −15.3 to E5 −32.6 LUFS at the loudest 400 ms, K-weighted) to
`noteLoudness`, −23, so every note alone is as loud as the next. The band plays the recordings as they
are. Each note rings for `ringSeconds(midi:)`, 2.5 s at E2 down to 1.5 s at E5, then is let go over
0.15 s: the recordings ring four to six seconds, which Tomisin heard on the phone as too long, the high
strings most (2026-12-19).

`QuizGuitar` (`@MainActor`, `@Observable`) runs the score on an `AVAudioEngine` of its own, with one
`NoteVoice` and a `NotesFeed`, as the band does. It works like this:
- it loads the bank off the main thread once;
- it waits for the audio thread's first slice;
- it places each phrase whole at `Reach.safe`, a slice and a little past what has been rendered, so
  nothing waits on a timer while the screen is locked;
- it lets go of its claim on the session (`AudioSessionClaim`) 0.3 s after it closes.

It is heard first on Settings ▸ Developer ▸ *Quiz guitar* (`QuizGuitarDebugView`, Debug only). Its
tests render offline only: `QuizGuitarRenderTests` plays the real score and feed into a `NoteRenderer`
with no engine.

**Hear plays through it too** (ADR 0381). `HearPlayer` (`@MainActor`, `@Observable`) owns a `QuizGuitar`,
opened on the first tap rather than as its screen appears, so an editor that's only looked at never takes
the session from the player's music. It reports `startedAt`, from `QuizGuitar.heard(_:)`, when the placed
phrase starts to be heard, and the board's walk starts there. It closes, for good, when its screen goes or
the app reaches the background (`closesWhenUnseen`) and when an `AudioInterruptionObserver` reports a cut
(ADR 0323); it claims no lock screen (amending ADR 0303 D1). Three surfaces hold one:
- the exercise editors' bar, `FretboardDisplayOptionsBar`, outside the two layouts `LabeledControlRow`
  measures, with `FretboardHearButton` inside reading it. It plays `GuitarPhrase.drill(_:bpm:)`: each slot
  picked on its beat and **held** (`Pick.held`: the score sets no ring time, so a lift or the string struck
  again ends it) for as long as it's written; a lift as the next string is picked, at a rest and at the
  pass's end; ties held on; bends at their landing fret; Together slots strummed. The guitar's neck only,
  by `FretboardDrill.editorOpenMidi`. `hearsAlong` keeps the walk's token and the sound together: Watch or a
  changed drill stops the sound, and a stop clears the walk it started. One pass is `FretboardDrill.onePass`
  (ADR 0414 D2): the run's cycle and then its `homeSlots`, transient like `chords`, which each recipe's expansion
  works out as the slots it would add if it rested (0367 D2);
- the exercise run screen, whose player its card reads (`ShapeCardHear`, drawn beside *Edit shape* by
  `ShapeCardTitle`, ADR 0414 D3). A chord exercise's plays `GuitarPhrase.shapes`, its diagrams strummed in turn, and
  lights each from `startedAt`. `hearTakesTurns` stops it for a sheet over the card and for the last take played
  back in the right pane, and `commitAndStart` before the take arms;
- `ChordHearButton`, which strums a guitar voicing (`GuitarPhrase.shape`) and sounds a bass one through
  `ToneEngine`.

**An organ can hold a note under a phrase** (ADR 0418 D4 and D7, ADR 0422 D4), for the three scale quizzes and their guides. `GuitarPhrase.drone` names the
note and how long it's held. `QuizGuitar` has a `DroneVoice` and a `DroneFeed` beside its strings, on the same engine and
timeline, and `DroneFeed.hold(_:from:for:renderer:)` places the drone on the sample the phrase starts on. There are no
downbeats here, so `DroneSchedule.hold` brings a loop in where it's told and lets it go over 0.6 s at the end. The same loop
still sounding goes on and only its end moves, so one scale after another is heard over one drone. `release` fades it over
0.12 s, for a stop or for a phrase with no drone. A close waits for whichever fade is still going before it stops the engine
(`QuizGuitar.organLeft`). The loop is `DroneSynth`'s Organ holding the root alone in the middle register, made off the main
thread before the phrase is placed. The guitar keeps the last one: all that one question plays is on one root, and the next
question's is made for it. `QuizDroneRenderTests` renders it all offline, on every root, and measures it against the notes.

**The quizzes** (ADR 0378, slice 2; ADRs 0379, 0404, 0422, 0434). `Core/Quiz` is pure and Foundation-only. It holds the
sixteen quizzes' questions and answers, how a round mixes them, and what becomes of a missed question.
The screens are slice 3's, below.
- **Each kind of question is a value:** what it asks, its answers and `isRight`, and its `sound`, a
  `GuitarPhrase` with the mockup's timings (`QuizSound`). Where the pick is itself a sound (Two notes,
  Hear the gap and the two progression quizzes), it also plays the pick, *Hear yours*.
- **`make(…using:)` draws a question from any `RandomNumberGenerator`**, so a test seeds it. A round's
  `QuizAsked` keeps a quiz from asking the same thing twice where it can.
- **Where Name the note and Find the note ask is `NoteOptions`** (0379 D1): notes, frets and strings,
  with four presets. `places(on:)` is every spot they cover; `askedPlaces(on:)` widens the frets to the
  whole neck where those hold none of the notes, so a question can always be asked. Strings are kept
  counted from the lowest, so a bass reads the same options on its four. Slice 3's one setting,
  `NoteRange`, is only read now, as the same options, from a stored list or a kept question. With `mixesNames` on
  (ADR 0433 D4) a Find the note question carries the way it's spelled, and `asksTheSame(as:)` takes C♯ and D♭ for two.
- **`NeckRoute` is the way to a place** (0379 D2): from a landmark (an open string, fret 12, or a dot at
  3, 5, 7 or 9 on the low E, the A or the high E) by at most one shape and one fret. `QuizRouteTests`
  walks every place on both necks and checks each claim against the notes' MIDI.
- **`QuizNeck` reads its strings' open notes**, so the bass is another neck, not other rules (D12).
  `QuizNeck.bass` has a bass's four strings and `playedUp: 12`: `played(_:)` sounds each note on the
  guitar's string an octave up at the same fret, so every note stays inside the recording and nothing new
  is sampled. The neck quizzes take `QuizNeck.of(Profile.preferredInstrument)`; the chord-tone quizzes
  keep the guitar's shapes for everyone. Triads take `TriadShapes`' close voicings (0313), on the bass's
  A-D-G strings there. The chord tones and the progressions take the band's shapes,
  `ProgressionResolver.shape` (0362 D3). The scale quizzes take the scale exercises' own boxes, `CAGEDShape`
  (0403), as a `ScaleShape`, in the keys whose notes `ScaleSpelling` can name plainly.
- **Make the mode asks from the scale nearest its mode, or from major** (0422 D1 and D2). `MakeTheModeQuestion.startsAs` is set only
  where major isn't already the nearest, so a question has one form whichever way it was asked. `moves` maps each place that changes to
  what it becomes. Where one note changes a tap answers. Where several do, each is found, into the same `found` and `strays` that Find
  the note's *Every place* and Finish the scale count with. `FinishTheScaleQuestion.own(_:)` is the note that makes a mode what it is,
  left out before any other (0422 D3).
- **A shape to find is a `ShapeHunt`** (0434): every place it can be played, the notes tapped so far, and what a tap was, found, struck or
  the last one. *Triads* asked the other way round is one hunt on its three strings (`TriadQuestion.asksFor`), along seven frets that have the
  whole shape and don't say where it is (`frets`, D2), and Stay in
  position is a `StayHunt`, one after another inside a spot (`StayInPositionQuestion.frets(from:on:)`, five frets, or six on A-D-G). Its shapes
  come from `TriadShapes.fitting`, 0313's own, and it's asked only where every chord has one there. `QuizFindTriadTests` and
  `QuizStayInPositionTests` walk every shape, key, set of strings and spot a round can ask.
- **A round keeps to its settings** (0404 D1). `QuizQuestion.within(_:using:)` gives a kept question as the
  settings would ask it now, or `nil`, and then it waits. `isTheSame(as:)` is what makes it one question however it
  was asked, so answering it once clears it. `QuizSettingsKeptTests` draws every quiz under four sets of settings
  that share little, brings each one's missed questions into the others' rounds, and checks every question
  against the settings it was asked under.
- **`QuizRound.make` mixes a round.** It gives each ticked quiz an even share, any one-more shares
  going at random. Up to five missed questions come back, the oldest first, each inside its quiz's
  share (`MissedQuestions.comingBack`). `spread` then orders the round so no quiz asks twice running
  while another has questions left. A quiz's own new questions keep the order they were made in, each made
  knowing the last, and its missed ones are dropped in where they're least like their neighbours
  (`QuizQuestion.likeness`). In the quizzes heard and named, being alike would be having the same answer, so there
  only the very same question counts.
- **What a missed question keeps:** `QuizQuestion`, `Codable` as its quiz and its question.
  `MissedQuestions.after` is D5's rule: answered right, it's gone; missed, it's kept as missed then;
  each quiz keeps its 50 newest. A right answer that `QuizRoundProgress` counted slow (4 s or more from
  the question showing, only where the player turned on *Slow answers come back*, 0379 D3) is kept the
  same way; the time itself is never stored. The store's model is slice 3's, below.
- **Every note a question or a *Hear yours* plays stays E2 to E5,** frets 0 to 12 (D6). *Which
  interval?* asks only where all four of its answers can be played there.

**The Quizzes on screen**, which the app calls *Puzzles* (ADR 0378, slice 3; renamed 2026-12-19, the code
unchanged). `Features/Quizzes`, pushed from Home's tile beside Toolkit
(D7). The list, `QuizzesView`, keeps the one quiz picked, each quiz's settings and the length in `@AppStorage`
through `QuizChoices`, which reads a value it can't parse as the defaults rather than failing. The picking rules are
there too, pure: what a tap, a changed setting and turning *Mix* off each leave picked (ADR 0417 D1, D3). A mix is
`@State`, so it goes with the screen and the list opens on one quiz (D2). Start
presents `QuizRoundView` over a `QuizRoundModel` (`@MainActor`, `@Observable`), which owns the round's
`QuizRoundProgress`, the player's pick and a `QuizGuitar` opened for the round and closed when it goes. It rests, its
engine stopped and the session given back, when Red Moon leaves the screen or an interruption takes the sound, and the
next `play` opens it again, as it does where iOS wouldn't start it.
- **One page per quiz**, on shared parts: `QuizNeckView` draws any window of a `QuizNeck`, with D4's
  fret markers stepping aside where a note would cover them, and taps reach the model as `NeckSpot`s.
  Where a tap answers (0404 D2) one drag gesture over the whole neck reads the finger through `QuizNeckGrid`,
  which has the geometry and is pure: pressing lights a fret, sliding moves it, and `lift` says what lifting does:
  answer, play a tapped fret that can't be the answer, or nothing. `Answering.aim` says what a place means. In Find
  the note and Two notes it's the question's `meant(by:)`: on one string any row is that string, and outside the
  settings is nothing. On a page that scrolls (`quizPageScrolls`, with large text) it's a tap gesture instead, since
  the drag would take the scroll's slide.
- **A round lets go of taps for a moment as its screen changes** (`QuizTapPause`, 0404): the model begins one with each
  question, answer, end and turn, again as the view has it to show (`hasShown`), and does nothing with a tap until it's
  over. *Next* alone counts at once, where the answer left it clear of the finger: `next(in:pageMoved:)` is told by the
  card whether the page moved. Under
  `-uiTesting` there's none unless `-quizTapPause` asks for it, and a test that makes a model passes `.none`.
- **`QuizPage` lays a question out** (0404 D7): what's asked over its answers, or side by side on a short
  window (`WindowLayout.short`), with the bar and the question sharing a row. *Full screen* only turns the
  screen: `heldSideways` takes a claim on `OrientationLease`, and the layout follows the window it makes.
  Find the note's page (`QuizFindPage`) sends every tap to the model, which plays it and, on every place,
  counts the found and the struck; Which chord? and Numbers in a key are `QuizChordPages`. Name the
  note's and Find the note's settings are `QuizNoteOptionsForm`, its small neck drawn from
  `NoteOptions.places(on:)`.
- **What lights is what is heard.** A progression's chord slots light from `QuizGuitar.heard`: the play's
  number and the instant it reaches the ear, the scheduling lead and `outputLatency` included, so a slot
  lights with its chord rather than ahead of it (`docs/audio-gotchas.md`, *a screen shows what is heard*).
- **Only a round that reaches its end writes** (D5, D10). `QuizRoundModel.keep` logs one `.quiz`
  `PracticeRun`, from the first question to the start plus `QuizRoundProgress.loggedSeconds`, each
  question capped at a minute, with no unit, so no goal claims it and the goals breakdown counts it as
  Free play. It then runs `MissedQuizKeeper.keep`, which applies `MissedQuestions.after` to the store. A
  round left early writes nothing. `QuizRoundModelTests` holds all three. *Try these N* (0417 D5) is `tryMissed`, a
  round made from the missed questions alone; its right answers aren't passed to the keeper, so a question got right
  a moment after its answer was shown still comes back.
- **`MissedQuizQuestion`** is the store's row: the quiz's raw value, the question's JSON as the engine
  encoded it, and when it was missed. A row this build can't decode stays and waits, rather than failing
  the read or being deleted. It is in `PocketStore.models`, a new entity and so a lightweight migration,
  and in the backup as the optional `missedQuizQuestions`: an archive without it restores, a restore
  skips a uid the store has, and the preview counts them on their own line.
- **A timed round** (0435) has a `QuizTimedRound` and a `QuizClock`, both pure. The model starts the clock with the round and with
  each question after it (`next`), stops it at each answer (`settle`, which also counts a miss) and whenever the scene stops being
  active, so its time is the answering alone. The bar draws it with a `TimelineView` that ticks as its seconds turn. At the end
  `QuizTimeKeeper.keep` writes a `QuizBestTime` where it's the quickest and deletes the one before it. A row is never changed, so
  a restore, which goes by uid, can only add one, and the quicker counts. Rows are found by the puzzles' names joined
  (`quizzesRaw`) before the round's JSON is decoded and compared, and one holding anything this build doesn't know is no round
  of its. The line over Start queries them itself, so it follows a time set while its screen is up.
- **Quick look** (0439) is `QuizLook` (a length), `QuizLooks` (each puzzle's, in `QuizSettings`, encoded only where one is on) and
  `QuizLooking` (one question's stages: ready, looking, covered, hidden), all pure. `QuizRoundModel+Look` waits out the times, from when
  `QuizRoundView` sees the stage change, never from the page, which `ViewThatFits` lays out several times over. Until the first look the
  question takes no answer and the clock stays stopped. `QuizLookedAtNeck` takes the dots and the crossed-out strings off a neck. With
  VoiceOver on, the model drops the looks from its settings and from the `QuizTimedRound`.
- **D9, the plan:** a tap on a paid quiz and its sheet open `PlanGated(.quizzes, presentation: .modal,
  title:)`, titled with the quiz; buying runs `ThemeArrives`, which picks it and closes the sheet, as a
  theme bought from its card applies. A stored pick of a paid quiz is kept, and without the plan the list has Name the
  note picked in its place; `QuizRound.quizzes(ticked:hasPlan:)` keeps one ticked in a mix out of a round.

**A puzzle's guide** (ADR 0418). `QuizGuide.of(_:on:)` is its words, pure: tips, a heading for what's shown, and why. What's
shown and played is `QuizGuideShapes` and the small types beside it (`GuideInterval`, `GuideNote`, `GuideKey`, `GuideMove`,
`GuideProgression`), each built from the puzzle's own question, shape or sound, so a guide can't drift from what's asked.
- **`QuizGuideView`** is one page for all sixteen, with a view for what each shows. `QuizSettingsSheet` pushes it.
  `QuizRoundView` puts a `QuizGuideOpener` in the environment, which `QuizAnswerCard` reads, and presents `QuizGuideSheet` from
  its root, having hushed the round (`QuizRoundModel.hush`).
- **`QuizGuidePlayer`** plays a phrase and lights its steps from `QuizGuitar.heard(_:)`, as the round lights a progression. Over
  a round it borrows the round's guitar, and only ever stops it. From the settings it makes one at rest (`QuizGuitar(atRest:)`),
  which takes the sound with the first tap and gives it back as the guide goes. The page holds it with `@MadeOnce` (0388).

**A saved round of puzzles** (ADR 0380). A Puzzles exercise is an `Exercise` with `ExerciseTemplate.quiz`,
on 0065 T3's `flashcard` kind, and its round (`QuizExerciseContent`) is the template's payload: no new
model and no migration. The backup and a shared file carry it as they carry every payload, as nested JSON
in `ExerciseRecord.template`. `setQuizContent` writes the round and its skills (`Quiz.skills`) together,
and leaves alone a round this build reads only in part (`quizContentIsReadInPart`). The planner prices a
round by its questions rather than a ramp (`SessionEstimate.seconds(forRound:)`, about 12 s each, and 30 for *Stay in position*),
fills a generated block's share with rounds as reps (`rounds(toFill:roundMinutes:)`), and counts it as
away work without a flag (`Exercise.declaresAwayFromInstrument`). A goal skill only a puzzle serves gets
`SkillAssociation.Fix.savePuzzles`, which opens New puzzles on that puzzle.

**The drums** (ADR 0361). A groove is data: `DrumGroove` is a table of hits, one bar or two (ADR 0390), each a bar, a
beat, a place in it (on the beat, the *and*, `n` thirds through it, a triplet, `n` quarters, a sixteenth, or `n` eighths, a
thirty-second) and a `DrumSound`, a piece at a strength as the cut names them, with a trim that makes the grooves about as
loud as each other (−30.5 LUFS at 120 BPM, their peaks under −4 dBFS: ADR 0425 D8). There are nineteen, `DrumGroove.all`:
eighteen the producer's, and Jazz by hand. Each has a family, a few words on how it feels and a tempo (ADR 0430), which the
Groove page puts on its tiles (`shelves(beatsPerBar:among:)`) and its card, over the pure `BeatPicture`: the hits of two bars,
swung as they play, in a lane each for the cymbals, the snare and the kick. The Chords page draws its rhythms with it too. `DrumSchedule` (pure) lays the hits on the
beats `MetronomeTimeline.Fill.beats` reports: an *and* on `Beat.andSample`, so rock's eighths swing as
the click's do, and a triplet by `Beat.framesPerBeat`, so jazz's skip stays where it is written. A sixteenth lands on the
click's where the click plays them, and elsewhere takes the groove's own swing (0390 D2, `DrumGroove+Feel`); a thirty-second
falls halfway between the sixteenths beside it. A 12/8 groove plays in 4/4 on the beat's triplets (0390 D3).
`DrumPhrase` (pure) counts the bars, whether or not the drums are on, so a two-bar groove joins where the music is (0390
D4): from the first after a count-in, a new meter's first, and where the chords begin (0425 D6). It also says where a
fill goes (ADR 0426): every eighth bar, or the last of the chords' loop once eight have gone by. For that the scheduler
fills the chords first and marks each downbeat with the bar of the loop it begins (`ChordSchedule.marking`, `Beat.chords`).
A groove's `fill` is a bar of its own, played in place of one of the groove's while `GrooveSettings.fills` is on, never as
the drums come in.
Unlike the drone and the chords, the drums come in on the first downbeat **including** a count-in's:
the count-in is the click and the drums. Turned on, or given a new groove, while playing, they wait
for the next downbeat; in a meter the groove isn't written in they rest, and so does a groove this build hasn't
got, which keeps its name (`DrumGroove.Name` is open, ADR 0389). `GrooveStanding` (pure) says which, for the tile and
the page, and on an exercise drums that rest don't let the click go off. `Beat.withdrawal`, what click
withdrawal leaves of the beat's bar, read from the click's own cycle origin, thins them as it thins
the click: a bar kept to its downbeat keeps the groove's hits on beat 1, and a silent bar has none.
The hi-hat is one instrument, so a stroke stops the one before over 30 ms; off, Pause and Stop stop
everything ringing the same way. Each sound's takes play in turn. A hit due where the audio thread
can already have rendered is **left out and counted** (`missedHits`), never placed late. The drums
play through a second `NoteVoice`, with a 30 ms damp, fed by `DrumsFeed` (`NotesFeed<DrumSchedule>`):
the feed is generic over the `PlayedNotes` a schedule offers. `DrumBank` holds 66 hits of 27 sounds,
two or four takes each, shipped as Apple Lossless CAF in `Resources/Drums/` (1.7 MB): lossless
because a drum's attack is most of its sound, and ALAC has no encoder priming to trim. Each file is
traced to the cut and its library in `drums-provenance.json` by `scripts/encode-drums.py`, which
checks each cut WAV's checksum and length and that the encoded file decodes back to it exactly.
The producer's MIDI files become the tables in `DrumGroove+Written.swift` through `scripts/grooves-from-midi.py` and
`scripts/grooves.json`, which is also the order the app lists them in and refuses a file rather than guess at it; the hook
and CI run its tests and check that the generated file is what it would write (0390 D5). The MIDI files stay out of the
repo. `MetronomeGroove` (main actor) holds the player's `GrooveSettings` (app settings on the metronome,
the exercise's on its run, ADR 0368) and decodes the bank off the main
thread when the drums are turned on (about 19 MB of floats, through `DecodedRecordings`, which the
keys share), letting it go when they're turned off. The engine that plays the band sheet's previews keeps it while they're off
(`staysLoaded`, ADR 0431 D6), so a rhythm is heard with its groove at once. A take's duck leaves the drums at their level, as
it leaves the click (0361 D5). Stopping waits for the longest of the drone's fade, the keys' damp and
the drums' choke.

**Heard before Start** (ADR 0430 D4). What's tapped on the band sheet's Chords and Groove pages is played while the metronome
rests. `BandPreview` (pure) says what: a groove's two bars at its own tempo, or one and its fill (`DrumPhrase.barsToAFill`),
the loop once through, a rhythm over the first two bars with a chord, or one chord left to ring. `BandPreviewPlayer` plays it on an
engine of its own, `StandaloneMetronomeEngine(band: .preview)`, with the click muted, so it's the real drums and chords, placed as
Start places them. That host keeps nothing in app settings, and its engine never claims the lock screen. The sheet holds the
player with `@MadeOnce`, and it makes the engine when either page opens. The timeline queues nothing from `endBeat` on
(`MetronomeTimeline.hasEnded(before:)`); chords have one empty bar's downbeat after their last, which damps them. The heard
beat, `currentBeat`, goes on being counted by position past the end, which is how the player knows it's over. The drums ring on
for three seconds before the engine stops, and a play that's cut short has 0.15 s to die away before the next begins.

**A scroll never presses** (ADRs 0430 D5, 0432). In a sheet on an iPhone, iOS presses a button as the finger that scrolled the page lifts, on
iOS 18 always and on iOS 26 and 27 once it had rested there. On those two pages that would be heard. So their buttons have an in-sheet style and
their scroll views `scrollsPastItsButtons()` (`UI/InSheetButtonStyle.swift`), and so has every other page in a sheet, or pushed inside
one, that scrolls its buttons. A new one wants both. A `Form` or a `List` does it on iOS 18 alone, after a rest, and is left as it is
(`docs/backlog.md`).

**subdivision** (`Subdivision` — eighths / triplets / sixteenths) fills each beat with
`ticksPerBeat` evenly-spaced ticks: the on-beat one keeps the accent/beat level, the
in-between ones sound the quieter subdivision level (the on-screen flash stays on main
beats only). Transport
is three-state — **stopped → playing → paused** — with a **wall-clock session tracker**
(`elapsed`, accumulated across pause/resume, frozen while paused, zeroed on stop, *not*
persisted by the engine) kept separate from the **sample-clock beat phase** (re-anchored on a
tempo/signature change or a resume). **ADR 0242** makes that tracker the length of a practice-log
row: `MetronomeView` routes both of its ends — **■** and leaving the screen — through one
`endSession()`, which reads `elapsed` *before* `stop()` zeroes it and logs a `.metronome` run (no unit,
no tempo) through `PracticeLogWriter`, whose floor for that kind is 30 s. The start comes from the
transport leaving `.stopped` — the automator's Start can start the click too — and the bookkeeping
is the pure `MetronomeRunLog`. A click started outside Red Moon has no screen, and `LoneClick.end()` logs it the same way
(ADR 0405). The engine itself is unchanged and logs nothing, because it also drives
the exercise screens (already logged as `.exercise`) and two previews. Lock-screen / Control Center play-pause is wired
through the shared `NowPlayingController`, and the `audio` background mode (ADR 0025) keeps
the click sounding while locked. An optional **tempo automator** ramps the BPM up over the
sitting. The engine drives whichever pure ramp conforms to `TempoRamp`: the free-play
**`MetronomeAutomator`** (sibling of the in-song `AutomatorConfig`) — step a fixed amount
every N **bars** or N **seconds** and hold at a ceiling — or the command-anchored
**`CommandRamp`** (ADR 0045): warm up from the working floor to **command**, **dwell** at
command for the bulk of the reps, summit at the target reach, then **back off** below
command. The climb to the reach and the descent into the back-off can each carry
`reachSteps` / `backoffSteps` intermediate plateaus (ADR 0046 run-UI; `0` ⇒ the original
single jump), placed by the pure `intermediateBPMs(from:to:steps:)` helper. A `CommandRamp`
reaches the engine two ways: a free-play ramp where an exercise
command is loaded into the automator, or — for a Practice training run (ADR 0046) — handed
straight to `engine.run(ramp:)`, which sets `trainingRamp` and drives it directly instead of
routing through the automator setters (so arming and training are no longer mutually
exclusive). The engine accrues elapsed bars (integrated at the live tempo) and seconds since
the ramp engaged, hands them to `activeRamp` (`trainingRamp` first) each tick, and applies the
resolved BPM **phase-continuously** (ADR 0047): unlike a manual change — which hard re-anchors
to a fresh accented beat 0 — a ramp step keeps the tick counter and re-origins the grid (pure
`MetronomeGrid.reanchoredOrigin`) so the heard click splices seamlessly at the new spacing and
the downbeat stays a downbeat, instead of lurching mid-bar on every step.

**Warning before a step** (ADR 0131): both ramps also answer
`pendingChange(elapsedBars:elapsedSeconds:)`, returning a pure `PendingTempoChange` — the plateau now
holding, the one after it (`nil` at the ramp's end), and how far the boundary is in the ramp's own
unit. It takes *fractional* bars, unlike the rest of `TempoRamp`, because the warning lives inside the
final interval. The ramp reports distance only; `PendingTempoChange.window(bpm:beatsPerBar:)` decides
what counts as *soon* — at most one bar, clamped to half the plateau so a one-interval plateau can't
sit permanently lit. `StandaloneMetronomeEngine+Warning` gates it on the setting, a live ramp, and not
counting in. Carriers are visual only for now (the run's line under the tempo, `RunRampLine`, and a
static edge on `ExerciseTemplateSurface`, the one view every run configuration passes through; the
staircase pre-light went with the staircase shown while a run plays, ADR 0371); the audible mode is
deferred, but its scheduled-beat boundary is no longer missing — ADR 0132 built it (below).

**A run's line** (ADR 0371): while an exercise or a loop plays, its run screen shows no staircase, and
one line under the tempo says what the ramp does next. The pure `RunRampWords.of(_:elapsedBars:…)`
reads it from the ramp's own `pendingChange` and names the phase from `CommandRamp.phaseRanges`;
`RampStepWords` words the step for both it and the metronome's `MetronomeStageWords.rampLine`, so the
two can't disagree. The exercise reads it through `StandaloneMetronomeEngine.runRampWords`, at tick
rate, inside the small `RunRampLine` view; the loop reads it per pass from `LoopRunModel.elapsedReps`.
Under the board on the exercise (D5), the tempo is drawn at the metronome's size by `RunTempoFigure`, and
under the line the pure `RunStepMarks` (D7) fills a mark per plateau up to the current one. The exercise
reads it through `runStepMarks`, from the same counter as the line, inside the small `RunEngineStepMarks`;
the loop from `LoopRunModel.currentPlateau(in:)`.

**The click withdraws itself** (ADR 0132, Slice 1): the metronome thins out on a fixed **eight-bar**
cycle so the player carries the pulse rather than leaning on it. The pure `ClickWithdrawal`
(`Core/Audio/`) holds three named tiers — `gentle` / `standard` / `deep`, plus `off`, the default —
each a table of four bar-pairs over `Level` (`full` / `downbeatOnly` / `silent`); `verdict(forTick:…)`
turns a scheduled tick into `unchanged` / `downbeat` / `silent`. It is a per-bar use of the same
mechanism a strum pattern's rests already use: the grid keeps running, the phase never moves, and some
ticks don't sound. `scheduledLevel`'s precedence is now `count-in > warning > withdrawal > strum
pattern > meter`, asserted in tests rather than left to reading order.

`resolve(exercise:global:onMetronomeTool:rampRunning:strumArmed:)` holds all three exclusions in one
pure, tested place (§4, **as amended after the device pass**): it applies on the **free-play metronome
tool only**, and only while the click is **steady** — a running ramp suspends it, because a moving
tempo and a withdrawing click are two demands at once. The host gate is an explicit opt-in
(`allowsClickWithdrawal`, set by `MetronomeView` alone) rather than derived, so no future screen
driving this engine inherits the behaviour by accident; the control lives in that screen's meter menu
rather than in Settings, since a global row would promise app-wide behaviour the feature no longer
has. The strum exclusion stands and is now unreachable behind the host gate.

`StandaloneMetronomeEngine+Withdrawal` supplies what the pure type can't know, including
**`drillOriginTick`** — the tick the cycle counts bar 0 from, which the engine could not previously
express at all (`tickIndex` counts from `phaseOrigin`, and nothing recorded where a drill's own bars
began). It is captured lazily as the **next bar downbeat at or after** the tick withdrawal became
eligible, so a tier switched on mid-run or a ramp stopping mid-bar can't offset the cycle from the
meter; it is **dropped** whenever withdrawal is excluded, so a suspended cycle restarts at bars 1–2
full instead of resuming where the tick counter reached; and it is **re-captured, never carried**,
whenever `reanchorPhase()` restarts the tick counter, so a manual tempo/meter/subdivision change
restarts the cycle full. This is the same engine state ADR 0131 §5 specified for its deferred audible
warning, so that feature is still materially cheaper. `BeatIndicator` reads `heardWithdrawalLevel` —
**the level the click was voiced at**, so the dots cannot diverge from the audio and a visual
metronome can't take over — and the shared `RunTempoCaption` carries the static word (the VoiceOver
carrier, since the dots are `accessibilityHidden`), with a tempo warning outranking it.

The per-tick SwiftUI views (dots, session readout, warning caption and edge) are
isolated structs so the ~50 Hz updates don't re-render the controls (which would dismiss
the time-signature menu mid-play). Tap-tempo reuses `TempoMath.bpm(fromTapTimes:)`; the
Italian tempo marking is the pure `TempoMarking` lookup. The **tempo tape** (`TempoTape`, ADR 0353
D2) replaced the logarithmic slider (`TempoSliderScale`): a `Canvas` ruler with a fixed
`pointsPerBPM` (8 pt), dragged left for faster, with each marking written where `TempoMarking.starts`
says the readout starts saying it, so the two never disagree; it is adjustable for VoiceOver. The
steppers, the typed readout and tap-tempo still set absolute BPM. **On an iPad** (ADR 0382 D4) one screen serves
stopped and playing: `MetronomeLayout` picks it from the screen's own size, and `MetronomeView+Wide` draws it from
the phone's parts, with the ramp's panel open in place of its tile. The stopped screen's **band**
(`MetronomeView+Band`) is a `BandTile` per working part; the ramp's panel moved into
`MetronomeRampSheet` and the drone's settings into `MetronomeBandSheet` (Mix · Click · Drone · Chords · Groove, Chords since ADR 0358 and Groove since ADR 0361; on an exercise the same five since ADR 0369, and *Notes* last since ADR 0416, its Click page Time & feel's chips as `TimeAndFeelForm`, ADR 0368, its Chords page with *Follow the drill's chords* (`BandChordsDrill`) and the exercise's tint through `bandTint`). **While the click plays the screen is the stage view** (`MetronomeView+Stage`, ADR 0363): the chord card (`ChordCardView`, saying what the pure `ChordCard` works out from the bar heard) with Chords on, the beat row and the tempo larger (`BeatIndicator(size:)`), the line under the tempo saying what a ramp does next (`StageTempoCaption`, `MetronomeStageWords`), and pinned above the buttons the band's switches (`StageBandRow`); paused and stopped it is A. The metronome is a **pure free-play tool** (ADR 0046): its in-screen exercise UI
(save/load presets, the library sheet, the command-anchored Training Mode) has been removed —
exercises and training runs now live in the top-level **Practice** space (below). What stays is
the free-play **tempo automator** (`MetronomeAutomatorPanel`, in the Ramp sheet since ADR 0353) for ad-hoc ramps. **Arming is
separated from running** (ADR 0048): the *Ramp the tempo* switch and its By Bars / By Time control (an Off / By Bars / By Time segmented control until ADR 0358 D8) only
*configures* the ramp and previews its staircase (`automatorEnabled`); an explicit **Start**
(`startAutomatorRun`) begins the climb after a one-bar beat-synced **count-in**, and **Stop**
halts it leaving the click at the tempo reached (`automatorRunning` is what `isRampActive` keys
the free-play ramp on). A **No limit** toggle drops the target and ramps to the system ceiling
(infinite mode, *derived* from `ceiling == bpmRange.upperBound`), and a finished free-play ramp
holds at its ceiling rather than stopping the session (`finishRamp`; a Practice training run
still ends the session). Its job is *discovery* — ramp until your hands break down — and the screen's toolbar carries a one-directional **"Save as
exercise"** seam (a bookmark in the slot the journal pencil had, visible whether or not the
automator is armed, ADR 0260) that pins the current tempo and meter at the tap (`PendingDrill`) and
presents Practice's `NewExerciseSheet` on its template picker (ADR 0261, as the song player's tempo-carry does), prefilled with that tempo as the command.
The drill it saves is **command-only**: the host sets `NewExercisePlan.commandOnly`, and
`finalise(in:)` turns off warm-up, reach and back off before the insert. Both that seam and Practice's own create flow
funnel through the single `Exercise.commandAnchored(name:command:)` factory **and the single
`NewExercisePlan.finalise(in:)` insert** (ADR 0128), so the two entry points can't drift. The insert
is deliberately hung off the *plan* rather than the factory: only the two interactive entry points
build a plan, whereas the preset seeder calls the factory too, so a hook there would also fire for
every drill a fresh install seeds (the trap ADR 0120 recorded). It owns the payload encode, the ADR
0121 rhythm bind, the `insert`, the ADR 0111 song attach and the ADR 0120 event — before it existed
each host wrote its own, and a plan field left unread on one of them compiled clean and failed
silently (Swift checks a struct's writers, not its readers). **Command-anchored progress** (ADR
0045) — reach = command + ~6%, clamped — is the pure `TempoStretch`, now exercised from Practice.
The reach can also be **manually pinned** (ADR 0075): optional `Exercise.targetTempoOverride` /
`Loop.targetSpeedOverride` fields, read through the effective `reachTempo` / `targetSpeed`
accessors (`override ?? auto`), with `promoteCommand` auto-clearing a pin once command catches up.
The **back-off** tail is controllable on exercises **and loops** (user-testing note 6):
`Exercise.includeBackoff` / `Loop.includeBackoff` (default on) toggle it, and an optional
`Exercise.backoffTempoOverride` (BPM) / `Loop.backoffSpeedOverride` (×) pins the floor, fed to
`CommandRamp.backoffOverride` (nil ⇒ the `TempoStretch`-derived floor; `LoopCommandRamp` maps × → %).
Reached from the **Metronome card on the home hub** (`Features/Home/`, ADR 0044), full-screen.

**Hear — pitched-tone preview** (`ToneEngine`, `Core/Audio/`, ADR 0097). A shared, sequence-capable
tone service for the Toolkit's reference surfaces, **separate from the file-playback pipeline** (a
pitch reference, not song audio — so it does not touch ADR 0001). It owns its own tiny `AVAudioEngine`
graph over a single `AVAudioUnitSampler`: on iOS an *unloaded* sampler renders a clean built-in tone
(no accessible system GM bank), which is the **zero-asset** pitch reference v1 ships; a redistributable
(CC0) `HearGuitar.sf2` in the bundle would swap in a nylon-guitar program over the same path (deferred,
ADR 0097 D4.3). Its primitive is "sound an ordered set of MIDI notes": `sound(_:)` plays them together
(a **block chord**), `sequence(_:)` spaces them in time (scale run / arpeggio / interval), both reading
MIDI the models already expose (`ChordVoicing.midiNotes`, `ScaleRun.sequence`→`CAGEDShape.midi(_:)`).
A re-tap cancels any in-flight preview and retriggers cleanly (tracked note-on/off work items + a
ringing-note set). The *what-sounds-when* arithmetic — block vs melodic timing, rests keeping their walk
slot, absolute onset deadlines — is a pure, Foundation-only `HearPlan` (unit-tested), so the sequencer
stays a thin dispatcher over it. `start()` never reconfigures the audio session off `.playAndRecord`, so
a Hear tap can't steal the session from an in-flight recording take (ADR 0069). **What still drives it**
is a bass chord's Hear, through `ChordHearButton`, and the tuner's reference tone. A guitar chord's Hear,
and the exercise editors' Hear (taken out by ADR 0253 while this tone was all there was), play the recorded
guitar through `HearPlayer` (ADR 0381), whose session call (`ensurePlaybackSession`) leaves `.playAndRecord`
alone in the same way. `FretboardDisplayOptionsBar` reads *Hear*, *Watch* when the board isn't already
walking (ADR 0077), and *Display*.

**Deactivating the shared session is reference-counted** (`AudioPlumbing.retainSession` /
`releaseSession` over the pure `AudioSessionLease`, plus the paired-by-construction
`AudioSessionClaim`). `AVAudioSession.setActive(false)` is process-global, and two producers
legitimately overlap for a moment when one run screen hands over to the next — SwiftUI builds and
*starts* the incoming block's engine before it tears down the outgoing one. An unconditional
deactivate in the outgoing `stop()` therefore silenced the engine that had just started: its player
node never rendered, `renderSampleTime()` stayed `nil`, `tick()` bailed before advancing the beat, and
a routine **Skip** left the next block reading "Counting in 4" forever with a live UI and no click
(ADR 0129 device pass). Only the last producer out deactivates; an unbalanced release is inert.

**Practice-take recording foundations** (`Core/Audio/`, ADR 0069, slice 0) — the substrate
for a mic-only "audio journal," not yet a feature. Recording needs `.playAndRecord`, which
changes routing app-wide, so it is a *separate* session config (`AudioPlumbing.configureRecordSession`)
applied only while a take is armed — never a global flip — with `configurePlaybackSession`
as the restore path, leaving the metronome/playback graph untouched when nothing is armed.
The option set is the copyright/quality guardrail: `.defaultToSpeaker` (not the quiet earpiece)
+ `.allowBluetoothA2DP` and **deliberately not** `.allowBluetooth` — with HFP allowed iOS
collapses a Bluetooth route to phone-call quality to grab the earbud mic, so A2DP-only keeps
output clean and lets input fall to the built-in mic (the guitar is in the room, not the
earbuds). Isolation is a **route question, not a DSP one**: with mic-only capture the loop
couples in only *acoustically* (speaker → air → mic), so the pure **`RecordingRoute`** classifier
maps the current output ports to a *clean* take (private listening — headphones/BT/wired) or a
*bleed* nudge (speaker/AirPlay/car/unknown → "use headphones"), unit-tested and driving an honest
UX cue rather than a voice-tuned AEC that would mangle guitar tone. Mic access is the iOS 17+
`AVAudioApplication` flow (`MicPermission`) behind a specific `NSMicrophoneUsageDescription`.
Capture is **`TakeRecorder`** — mic-only to AAC via `AVAudioRecorder`, deliberately *not* tapping
the playback engine's graph, so both engines are untouched while a take is armed (the recorder
captures the mic, the practice engine keeps playing out, and the two never share a node — the app
therefore never renders its own playback into the file, ADR 0001/0064). Takes are **app-authored**
files — as, since ADR 0148, imported songs are too, both living in the app container and both
riding along in a device backup: the **`Recording`** `@Model` holds
`uid`/`createdAt`/`duration` + a relative `fileName`, with a **polymorphic** owner
(`loop`/`exercise`/`song` — inverse `recordings` arrays on those models, mirroring the `journal`
pillar; `ownerKind` is derived, no stored enum). Those relationships **nullify rather than cascade**
(ADR 0151): deleting a loop, exercise or song leaves every take recorded against it, because a unit
can be redrawn or rewritten and a recording of someone playing cannot be remade. Each take carries
`ownerLabelAtTake` — the owner's caption snapshotted at capture through the *same*
`JournalTimeline.ownerLabel(loop:exercise:song:)` that renders the live one — so a surviving take
still says what it was recorded against instead of degrading to a bare "Take 0:11". The same change
applies to unit-owned `JournalEntry` rows (`ownerLabelAtEntry`), bringing loops and exercises into
line with the rule session entries have followed since ADR 0143.

A take then became something you can **move around in** (ADR 0174): a screen of its own
(`TakeDetailView`, pushed from both `TakesSheet` and the Journal feed, carrying the *caller's*
`RecordingPlayer` so one take still plays at a time across a surface and the screen it pushes) with a
scrubber, a destructive trim and a note. `RecordingPlayer` grows `seek`/`pause`/`resume` and a
`position` refreshed ~20 Hz; **ADR 0153 governs who reads it** — only the `PlayheadTakeScrubber` leaf
does, with the envelope and the take's length passed in from a body that runs on real change. The
strip itself (`TakeScrubber`) is new because `WaveformView`/`Minimap` are built around a `Song`, but
everything under it is reused: `WaveformGesture` for point→fraction and handle maths, `ABSpan` for
the ordered width-clamped two-handle span, `WaveformAmplitude`/`WaveformBars` for the bars, and
`WaveformExtractor` for the envelope — **extracted on open, never stored**, since a take is short and
a persisted array would need a format version kept in step. Trimming is the one thing in the app that
**overwrites a take's audio**: pure span rules in `TakeTrim` (ordering, the minimum keep, the no-op
guard that refuses to re-encode a whole file to arrive back where it started), and the I/O in
`TakeTrimmer` — `AVAudioFile` rather than `AVAssetExportSession`, which on the iOS 17 target would
cost an availability fork and a deprecation for nothing, and which lets the encode settings be read
off the *source* so the writer's `processingFormat` matches the reader's with no converter between.
The original is never opened for writing: the span is encoded to a sibling temp, read back and
checked for real audio of about the right length, and only then swapped in by `replaceItemAt`, so
every failure path leaves the take byte-identical. The note is `Recording.note`, one additive
optional mirroring `title` — deliberately a **field on the take, not a `JournalEntry`**, so it is
read beside the audio it describes and is correspondingly absent from the Journal feed and its
search rail.

**Two takes can be heard beside each other** (ADR 0397): `ThenAndNowView`, pushed from a take's screen. What counts as a take of
the same thing is `Recording.subject` (`TakeSubject`: the living owner's id, the metronome, or the caption kept at capture once
the owner has gone), and `TakePair` holds the two in the order they were recorded and where each was left; both are pure. The
screen works from `TakeSide` copies and not from models, so a take deleted elsewhere can't take it down, and has a
`RecordingPlayer` of its own, because the take's screen stops its one as it disappears. One player for two takes, so one plays at
a time: going to the other writes down where this one was and loads the other at its own place.

**ADR 0175 builds the version 0174 parked**: a note pinned to a *point* in the take. A new
`TakeNote` entity (`uid`/`time`/`text`/`createdAt`) hangs off a new `Recording.moments`, and that
relationship is **`.cascade` — the deliberate inverse of the `.nullify` on `recordings`**: ADR 0151
keeps a take alive past its loop because the audio cannot be remade, while a moment is a *pointer
into* that audio and is unreadable once it is gone, with no `ownerLabelAtTake` equivalent that could
save it. `Recording.note` is untouched and sits above the list — two fields answering two questions
("what was this take like?" against "what happened here?"), which is why the tidier collapse into one
optionally-timed list was declined rather than migrated into. Drawing: gold pins along the top of
`TakeScrubber`, from a `momentFractions` array computed in the screen's body and passed down, so the
`PlayheadTakeScrubber` leaf keeps its per-tick dependency to the playhead alone (ADR 0153) — and for
the same reason the add control is labelled **Add note here** with *no live timecode*, reading
`player.position` once on the tap instead of twenty times a second from a body. The editor is
presented by a plain `TakeMomentDraft` value rather than a model reference: a moment being written for
the first time has no row to present by, so nothing is inserted until Save and there is no
`persistentModelID` to flip temp→permanent under an open sheet (ADR 0090). **Trim interacts**, and
the rules are pure and unit-tested in `TakeMoments`: a moment inside the keep-span is *rebased* by
`keepStart`, one outside it is *deleted with the audio it described* (clamping to the edges was
rejected — it keeps a row pointing at playing it was never about), the confirmation names the count
alongside the seconds, doomed pins draw faint while the handles move, and the whole rebase runs only
**after** `TakeTrimmer` returns so a failed trim leaves the notes as byte-identical as the file.
Moments stay off the Journal feed and its search rail for the reason the whole-take note does, harder.

**A row on the feed can be pinned** (ADR 0190). `JournalEntry.isPinned` and `Recording.isPinned` are
plain `Bool = false` columns — the additive, migration-exempt shape, ordinary work under ADR 0189 —
set from the same hold menu that deletes and filtered by `JournalTimeline.filter(_:pinnedOnly:)`. The
column is on **both** models rather than only on notes: the Journal space's premise is that notes and
takes are one feed, so a verb that worked on one row and not the row beneath it would make the gesture
depend on which kind the player is standing on.

It is the first **write** this space makes that is not a deletion, and it sits inside ADR 0100's
read-only rule rather than against it. That rule protects an entry's *snapshot* — a claim about where
the owner stood at write time, honest only from the screen that wrote it. A pin touches no snapshot and
asserts nothing about the practice; it records the reader's relationship to a record already written.
Nothing but the player sets it — no kind auto-pins, which would be the app deciding which of your
practice mattered (ADR 0070). And it **filters without reordering**: the feed is day-grouped, so a pin
floated to the top would have to render under a day it did not happen in. Pins cross into an archive as
`isPinned: Bool?` (absent = unpinned) and need no `schemaVersion` bump.

A journal entry may also belong to **nothing at all** (ADR 0155). `JournalEntryOwnerKind` carries a
fifth case, `.standalone`, backed by one additive optional column (`JournalEntry.isStandalone`) — a
*stored* flag rather than the absence of an owner, because **absence is already spoken for**: ADR
0151 spent it on `.orphan`, the note whose unit was deleted and whose relationship nullified. The two
render identically and mean opposite things (one lost its subject, one never had one), and the flag is
read **last** in `ownerKind`, after both relationships and `routineUID`, so ADR 0143's rule that the
relationships win survives the case being added under it. Standalone notes are written from the Journal
space's own ＋ through the existing `QuickJournalSheet`/`JournalWriter` path, which offers **no owner
picker**: filing a note against a unit you are not currently practising is what would make the
snapshot lie. They snapshot nothing and carry no caption, by construction.

A **take** may belong to nothing too (ADR 0224), for the same reason and in the same shape:
`Recording.isStandalone: Bool?` backs `Recording.OwnerKind.standalone`, read after the loop, exercise
and song relationships, because a take with no owner is already ADR 0151's orphan. It is set only
through `RecordingOwner.standalone.attach(to:)`, the choke point every owner goes through, which writes
no `ownerLabelAtTake`. The Journal's ＋ is a two-item menu (`JournalNewMenu`), and *Record a take*
opens `StandaloneTakeSheet`, which drives `RecordingController.toggleTake` with nothing else playing:
no held session, so the take asserts the record category as it starts and restores playback as it
stops. The owner filter buckets it with standalone notes, and the archive carries the flag as an
optional (`nil` = written before 0224, when every take had an owner).

A loop take also stores **the mode it was recorded in** (ADR 0265): `Recording.loopRunModeRaw: String?`,
additive and optional, with no declaration default, never the enum itself (0189 D4). The same choke point
writes it, because `RecordingOwner.loop` carries the mode in its case (`.loop(loop, .ear)`), so the
compiler makes every take site name one. `nil` means an exercise, song or standalone take, or a loop
take from before 0265. `TakeModeBackfill` fills those it can, once (`takeModeBackfill.v1`), from the
`PracticeRun` on the same loop whose span ±5 s holds the take's `createdAt` (its stop time), and leaves
the take `nil` when no run, or two modes, match. The archive carries it as `RecordingRecord.loopRunMode`,
optional, with no schema bump.

A note written at the **Metronome** is the sixth kind (ADR 0160), and reverses ADR 0155 §8's refusal
of one. **Nothing writes one any more**: ADR 0260 gave the metronome's toolbar pencil to *Save as
exercise*. The kind, its columns, `JournalWriter`'s path and the journal's **Metronome** filter all
stay, so notes already written still render and filter; whether metronome journalling comes back is
not decided. That refusal was aimed at recording a bare BPM — a fragment of a *unit's* context with no
unit behind it, which invites the reader to attach it to a drill that was never there. A metronome
sitting is not a fragment: it has a complete context of its own, so `.metronome` snapshots **tempo,
meter, subdivision and click withdrawal** and renders them as a settings caption
(`96 BPM · 4/4 · ♫ · gentle withdrawal`). Three things keep it honest. The snapshot goes down as
**raw values only** — two `Int`s for the meter, `String`s for the two enums — because a custom type
as a SwiftData attribute crashes on migration on device only. The kind comes from its **own stored
flag** (`isMetronome`, read before `isStandalone`, which a metronome note leaves nil so the two
partition), never from the columns being present, so the entry's kind can never become a function of
its payload. And it is pinned **when the composer opens**, not at Save, because the automator keeps
ramping behind the sheet — the moment being described is the one the player reached for the pencil
in. The withdrawal recorded is `activeWithdrawal`, the tier actually in force, so a note written
mid-ramp doesn't claim one the player never heard. The caption reads "Metronome" (a constant — the
screen can't be renamed or deleted) and goes nowhere: opening the metronome would restore whatever
state it was left in, not the sitting the note describes. The pure `MetronomeJournalContext` owns the
raw round trip and the caption; there is no backfill, since older notes written there were never
marked.

A **take** can be recorded at the metronome too (ADR 0287), and it reuses that note's whole shape:
`Recording.isMetronome` plus five raw snapshot columns (additive optionals, no declaration defaults),
`OwnerKind.metronome` read before `.standalone` (the two flags partition), and the same
`MetronomeJournalContext` for the round trip and the caption. It is written through
`RecordingOwner.metronome(context)`, the choke point every owner goes through, which also writes the
constant `JournalTimeline.metronomeLabel` into `ownerLabelAtTake`, so the take screen and the export
file name read it through their existing fallback. The snapshot is taken when the take **begins**:
`MetronomeView.startClick` begins the armed take before the click starts (Start and the automator's
Start ramp both go through it, so the session never flips to record under a running click) and reads
`engine.journalContext` once the click is running, so the withdrawal is the tier in force. No model
owns a metronome take, so `TakesSheet` lists them from a `@Query` filtered in memory
(`Recording.metronomeTakes(in:)`), never a `#Predicate` on the optional. The archive carries the six
columns as optionals on `RecordingRecord`.

**`RecordingStore`** owns the
app-container `Recordings/` directory and the retention story — delete/size plus a pure orphan sweep
that reaps files whose model row was deleted (dropping a row never drops the on-disk audio).
**That sweep had no production caller until ADR 0182** — this paragraph described behaviour the app
did not have. It is now run from *Settings ▸ Your data ▸ Reclaim space* via `OrphanSweep`, over a
referenced set built from **every** `Recording` row (never one owner's relationship: a take outlives
its loop, ADR 0151, and routine blocks record takes too, ADRs 0179/0180). Since a
nullified take keeps its row, its audio is safe by construction, and destroying a take is now only
ever the user's own hold-to-delete. On the
**loop trainer**, `RecordingController` orchestrates a take as a **pre-start arm toggle** beside Start
(permission + route sampled up front; the take begins *before* playback so the `.playAndRecord` flip
never happens mid-stream — the fix for an audible glitch), and `RecordingPlayer` plays takes back one
at a time. Takes surface **beside the journal** via the one-row `PracticeReviewBar` (Journal + Takes
count pills → each opens its sheet), keeping the review aids bounded as history builds. **Open-ended
blocks record too** (ADR 0069 amendment, 2026-08-05): improvise keeps the arm-then-Start grammar
unchanged — its play button *is* a Start, so `ContinuousLoopControls` takes an optional `recorder`
plus an owner-agnostic `onStopped`, and the three hosts own the controller as they already own the
player. A **freeform block has no Start**, so it gets a direct `RecordTakeToggle` →
`RecordingController.toggleTake(owner:context:)`, and — when the block ticks — `holdRecordSession()`
in `.onAppear` *before* the click starts, so the `.playAndRecord` flip still happens with nothing
sounding and the toggle changes no category mid-stream (`releaseRecordSession()` restores playback on
exit). The `routineContext == nil` gate lifts for these two block kinds only; ramped blocks stay
gated, since a ramp already logs a tempo as its evidence.

**`RecordingController` is a session holder** (2026-08-05 — the fix for takes being *destroyed* on
stop). It was the one audio producer without a lease, so the last other producer stopping — or
anything asserting `.playback` — deactivated or downgraded the session under a live `AVAudioRecorder`;
`currentTime` then read `0`, which the `minTakeDuration` rule treated as an accidental tap and deleted
the file. Three changes: the controller holds two `AudioSessionClaim`s (one per take, one per held
session; the invariant is stated on the property); the `.playAndRecord` guard moved out of
`StandaloneMetronomeEngine` into **`AudioPlumbing.ensurePlaybackSession` / `ensureRecordSession`** so
`PracticeAudioEngine` and `RecordingPlayer` stop stomping a record session (improvise loads its audio
*after* arming, and auditioning a take broke the next one); and `TakeRecorder.stop()` reads the real
length back off the written file (`AVAudioFile`, header-only) when `currentTime` reports nothing, so a
file holding audio is never deleted for looking empty. `LoopRunView`/`ExerciseRunView` finalise takes
from `.onChange(of: isRunning)` — after their engine released the session — so those seams carry a
comment naming the lease as what makes them safe. `Recording` also gains an optional `title`: a take
is the only Journal row with nothing but a timestamp to identify it, so it is the only kind that can
be renamed (one shared `RenameTakeAlert`, keyed on the stable `uid`, ADR 0090).

**Ear training — "the loops, re-surfaced"** (ADR 0104): a loop's settings sheet carries an **Active
listening** button (*Train your ear* until ADR 0302) opening `EarTrainingSheet`, an *away-from-the-guitar* mode that plays the loop's own audio
cycling continuously (a `ContinuousLoopPlayer` wrapping a `LoopRunModel`, with **no** auto-stop — the
difference from the routine-preview `LoopAudioPreviewPlayer`) so the player can **hum or sing it back**,
with a live **−/+ tempo control** (25–150% of original in 5% steps, `LoopRunModel.setAuditionPercent`
pushing the rate to the engine mid-listen) to slow the phrase down. The loop's identity (name + song
prominent, type/tempo/range caption) is shown up top always — no reveal toggle; "what you hear" notes
save through the shared `JournalWriter` path tagged 👂 (`EntryKind.ear`) onto the same Journal timeline
as every other note — no bespoke store. Self-judged, no score (ADR 0094 T2b/T3): the app plays, nothing
listens, the player is the judge (ADR 0070). It replays the *real* loop audio (ADR 0001), deliberately
not the Hear synth (ADR 0097). **Slice 2** makes it a **routine block**: a loop `RoutineItem` carries a
`LoopRunMode` (`.trainer`/`.ear`, String-backed like `kindRaw`), an `.ear` block resolves to
`RoutineStageKind.earLoop` and the player embeds `EarLoopRunView` (the shared `EarTrainingView` core +
routine chrome + a manual **Done**, no completion screen — nothing to grade), authored from a peer **Ear
training** bucket in `AddRoutineUnitSheet`. Same `Loop` unit, no new schema — just a mode.

**What Active listening and Improvise log** (ADR 0321): the time the loop **sounded**. The player keeps the
count, the screen writes the row. `ContinuousLoopPlayer` holds a pure `SoundedTime` (a `PlayClock` plus
when audio first sounded) and calls `syncSoundedTime()` after every change to what it plays: the loop
starting or stopping, on screen or from the lock screen, and a Name-the-notes slice. An interruption
stops the loop (ADR 0323), so it needs nothing of its own. The host takes the run with `takeSoundedRun()`, either when a standalone screen closes or on a
routine block's Done or planned length, and hands its start and sounded length to `PracticeLogWriter`.
It is in the player because a stop from the lock screen happens in the background, where a view's
`onChange` may not run until the app comes back. The write is on the screen because the same player
plays *Watch it on the neck*, which is not practice.

**What the song player logs** (ADR 0322): the time its audio sounded, split by what was sounding. A
saved loop armed with no A/B span open is that loop; anything else (the song through, a span being set
or adjusted) is *Exploring*. `WaveformPracticeModel` tells a pure `SongPlayerTime` what is sounding after
every change that could move it: `PracticeAudioEngine.onPlayingChange` (a hook only the song player
sets, fired as `isPlaying` flips, so a lock-screen pause is counted at once), the armed loop's and the
span's `didSet`. An interruption reaches it as the engine's own pause (ADR 0323). `endPlaybackSession` takes the visit's
runs before it wipes the session state: one `songPlayerLoop` row per loop played for 30 s or more, and
one `exploring` row on the song for the rest, a loop under 30 s included. Not in the engine, which the
loop trainer and the play-along share and which log their own runs (ADR 0242 D3).

**What a song block's play-along logs** (ADR 0324): the time the song sounded. `SongPlayAlongModel`
keeps a `SoundedTime`, brought up to date from its own engine's `onPlayingChange`, so a pause on screen,
from the lock screen or by a call (ADR 0323) stops it. `SongPlayAlongView` takes it with
`takeSoundedRun()` on Done or at the song's end and writes the `.song` row; Skip and exit don't.

**Count the notes** (ADR 0225) is how the same `EarTrainingView` core transcribes: tap once for each
note you hear, then name them. Since ADR 0374 the core's section is a **Transcribe** card
(`TranscribeSection`), titled by the loop's type, with the steps *Count · Name · Tab* (`TranscribeStepsView`)
and every line from the pure `TranscribeCard`. It shows a blank tab (`BlankTabView`) before a piece, and
the piece after. Counting is a sheet of its own (`CountTheNotesSheet`), presented from the core's body
root. The pieces, from the audio up:

- **The clock.** `PracticeAudioEngine.loopClock()` (in `+CountTheNotes`, because the main file sits on
  the 400-line cap) reads the player's render position *on demand* and returns a pure
  `LoopClockReading`: elapsed source seconds **unwrapped** across passes (already stretcher-corrected
  through `heard`, ADR 0140 §3), the region start, one pass's length, the rate and the route's output
  latency. `TapTally` takes `(outputLatency + ioBufferDuration) × rate` off and derives the pass from
  the unwrapped position, **not** from `loopIteration`, which counts rendered wraps a full latency
  ahead of the ear. A tap is stored as **song seconds, never beats**.
- **The passes.** `TapPasses` (pure) numbers passes across stops and restarts and never reuses a
  number, so Clear's Undo can't collide. `CountTheNotesModel` (owned by `EarTrainingView`) holds them
  for the visit, so they outlast the count sheet (0374 D5); nothing is stored until Save. The core, not
  the sheet, tells the model when the loop starts and stops (`onChange(of: player.isPlaying)`), so a
  loop started before the sheet opens counts from the right pass. The sheet's live row tells it which
  pass of the run is playing. That pass's number is worked out from both, never stored, because SwiftUI
  doesn't promise which of the two reports first.
- **Beats, for display only.** `CountGrid` builds the region's beats from `BeatGrid` (tempo + anchors)
  on first read, and `TapTally.perBeatCounts` splits taps with a 12%-of-a-beat early tolerance. Because
  taps are seconds, a 0154 anchor re-divides the same taps with nothing rewritten.
- **The render path.** Two leaves read the clock every frame (`TimelineView`s, ADR 0153), and each
  reports only a change: `LivePassRow` tells the model when the pass changes, and the naming strip's
  `HeardTapTracker`, there only while the sheet plays the loop or a phrase (`NamingStrip.Following`),
  says which chip is being heard (`NamingStrip.heard`). The neck lights that chip's placed notes from
  the same state, with no clock of its own, and never scrolls to follow (*Watch it on the neck*'s does,
  below). Since ADR 0234 D5 the glow
  moves the way the note was played: the pure `HaloMotion` (`Core/Theory`) reads the note and the one
  before it (a lead-in or join first, then a bend by its shape, ADR 0288, then a slide off, ADR 0420, then
  vibrato, else a pop; a release from the tap before, ADR 0296, glides down from the bent pitch), and
  `HeardGlows` animates
  it with `keyframeAnimator` in `FretNeckBoard`'s `beneath` slot, under the dots; Reduce Motion fades
  only.
- **The slice.** `playSlice(from:length:rate:)` reads 0.35 s of the file (from 80 ms before the tap)
  into a PCM buffer, applies `AudioSlice.gain` sample by sample (a 5 ms rise, a 60 ms fall, zero at
  both ends), pads silence for the stretcher's latency, and plays it once through the loop's own
  stretcher at the current tempo. It is **refused while the loop plays**, so a chip tapped while the
  naming strip plays the loop stops the loop first, and `ContinuousLoopPlayer.toggle()` cuts a slice
  before the loop starts, since a slice left in the player's queue would make the loop's clock late.
  `LoopRunModel` keeps a token, so a slice cut short by the next one never reports finishing.
  **A phrase** (0227 D2) is one slice spanning several taps: `AudioSlice.window(from:to:)` runs from
  the first tap's preroll to where the last tap's own slice ends, and `NamingStrip.phrase` picks the
  taps from the remembered `AppSettings.Key.namingPhraseNotes`. While it plays, the strip reads the
  slice's own clock (`sliceClock`): the player's sample time, which the stop before every slice sets
  back to zero, through the stretcher's latency and the route's, held at the slice's end.
- **Naming.** `NameTheNotesSheet` shows the loop's **saved piece** as a strip of chips over two
  sheets, Fret & string and By ear (ADR 0227). Since ADR 0234 D1 a pass is saved before it's named, so
  the saved piece is the only thing a `NamingRequest` carries. Fret & string is `FretNeckBoard`, the draw-your-own board lifted out of
  `FretboardDrillEditor` so both draw one grid with their own dots; the piece's instrument and tuning
  (`NamingTuning`, chosen in `NamingInstrumentSheet`) are its own, never the tuner's. The slice is the only thing it sounds: it no longer touches `ToneEngine`, since
  the synth isn't close enough to a guitar to compare against (0227 D8). By ear's tap rules
  (`EarPick`) and kind grouping (`EarKind`) are pure, in `Core/Theory/EarKind.swift`.
  **Correcting the count** (ADR 0231): the sheet owns the pass's `taps`, and `labels` is a view of their
  names, so a tap can be taken out or a missed one added without the pickers knowing. A missed note is
  tapped on the shared `TapPad` (moved out of the count's section, now `CountTheNotesSheet`) while the stretch around the chip
  plays; its second is the slice clock's heard second (`AudioSlice.heardSecond`), so it lands where a
  count would have put it. The stretch, the insert, the removal and the join tidy are pure
  (`PassCorrection`, in `Core/Audio`). Done hands the taps back (`NamingResult.taps`), and the saved
  piece takes them in place.
  **Since ADR 0234**:
  - Placing a note moves on silently, and the marks follow the note just placed (`NamingCursor`,
    `Core/Theory`); only a chip tap plays.
  - The neck ranks the three notes either side of the current one (`NeckNeighbours`: filled before,
    ringed after, numbered, the nearer winning a shared spot).
  - Every change to the taps or tuning goes through one `commit`, which tidies the joins and records a
    step in `NamingHistory` (`Core/Audio`, up to 100), so ↶ ↷ and ⌘Z / ⇧⌘Z / ⌘Y undo whole changes.
  - Holding a chip toggles a `Snag` on its note (`NameTheNotesSheet+Snags`). It's saved at once and
    kept outside the history.
  - Since ADR 0235 D9 the neck, its marks, *Into it* and *Chords* are `NeckNoteEditor`
    (`Features/Practice`), shared with the tab writer. The sheet holds a `NeckCursor` and hands each
    change to it through `write`, so a change is still one `commit`; the rules are the pure
    `NeckEditing`. The `.naming` voice keeps every string, and `neckAccent` (practice teal by default)
    is the only colour it takes.
  - Since ADR 0336 Draw your own (`FretboardDrillEditor`) uses the same neck in the `.drawing` voice with
    `NeckEditorParts.drawing` (no *Chords*, ✕s, lead-ins or release join; Bend and Vibrato since slice 2), a 24-fret
    board and its guide (`NeckGuide`, marked on the empty spots). Its row is `FretboardDrillEditor+Row`,
    its rules the pure `DrillDraft` = `NoteRowDraft<DrillContent>`; a drawn join is stored in
    `FretNote.technique`, and in a Legato drill one the automatic rule would make is left to the rule.
    A drawn bend, vibrato and slide off are optional `FretNote` keys (`FretNote+Marks`, read through `fretted`);
    the walking board draws them on the note being played (`BendCue`, and `SlideCue` for the slide off), with
    the painter the editors' neck uses (`BendMarks`), and plots one dot per string and fret
    (`plottedPositions` keys by `position`).
  - Since slice 3 the editor asks `FretNeckBoard` for its `.guitar` look: `NeckWood`, a `Canvas` under
    the rows in the board's coordinates (opaque board from the nut, wires, inlays, strings by thickness),
    and spots on it drawn by `NeckSpotDot`'s `surface` (`.wood`: a bare name on a patch of wood, a dot on
    a disc of it; `.open`: the grid's ring). *Names* is an `@AppStorage` Bool read by `NeckNamesSetting`
    under `AppSettings.neckShowsNamesKey(for:)`, one key for all three voices while `neckNamesShared`.
  - Since **ADR 0337** the wood is the only look: `PieceNeckView` draws it too, with `showsName: false`, so
    `FretNeckBoard`'s `look` and the grid's inlay row are gone (`NeckSpotSurface.grid` is left to the ✕
    column's ring). `NeckNoteEditor` has a `leading` slot on its top row, which Draw your own fills with its
    guide pill; the guide's key and scale are one sheet (`NeckGuideSheet`: key chips over an
    `OptionListSection`), presented from the neck's form row. `FretboardDrillEditor` lays out neck first and
    preview last, drawing `NeckNoteEditor` twice (`piece: .neck`, then `.marks`) with its row between them;
    the guide it opens on is `@AppStorage` (`AppSettings.drawGuideKey(arpeggios:)`, `drawGuideRoot`).
    ↶ ↷ are one view, `EditHistoryButton`, shared with the tab writer. `FretNeckBoard` passes the owner's
    `dots` to `NeckWood`, which leaves out an inlay beside one (`shownInlays`).
  - Since **ADR 0340** Draw your own's `.marks` piece is drawn only while its *Techniques* row is open: an
    `EditorDisclosureHeader`, the run editors' *Advanced*, whose shut line is the pure `NeckTechniques`.
    Open or shut is `@State`, opening open for `ExerciseTemplate.legato`.
  - Since **ADR 0341** a drawn drill can have a **length per slot**: `FretboardDrill.lengths`, twelfths of
    a beat parallel to `notes` (rests included), encoded only when uneven, and `FretNote.tied` (`true` or
    absent). `NoteLength` (`FretboardDrill+Lengths`) names the four lengths; `activeNoteIndex`,
    `lengthInBeats`, `paddedToWholeBars` and `rebarred` read `unevenLengths` and keep the grid arithmetic
    when it's `nil`. `notesPerBeat` is the fastest note's rate (rests excluded), which 0121's binding and
    0332's reach step read. `DrillContent` carries `lengths` and `ties` beside `labels`; *Length*, *All notes*
    and *Tie* are `DrillDraft+Rhythm`, and a note placed at the + takes the editor's length in hand through
    `adding(length:_:)`. The row's bar lines, beams and triplet marks are the pure `DrillRowRhythm`, drawn by
    `DrillRowRhythmMarks` in one overlay over the strip from each chip's bounds (`DrillChipBoundsKey`).
  - Since ADR 0301, a row over the neck (`NameTheNotesSheet+Direction`) holds *Higher*, *Same* and
    *Lower*. The arrows live in the sheet's `arrows`, keyed by tap time, and are never saved.
    `PitchDirection` (`Core/Theory`, pure) reads the note before (`Before`) at its landing pitch, and
    `NeckNarrowing` is the dim, which `NeckNoteEditor` takes as an optional input (the tab writer passes
    none). `commit` and ↶ ↷ run `PitchDirection.kept`, so an arrow goes when its note is answered or
    the note before it changes.
- **Watching** (ADR 0254). `WatchOnNeckSheet` plays a named piece back on the neck while the loop's own
  audio plays: a viewing sheet, not a `LoopRunMode`, so it has no routine block, no log and no takes. It
  holds its own `ContinuousLoopPlayer` (starting at `loop.ramp.command`) and the same one clock leaf as
  the strip (`HeardTapTracker` over `NamingStrip.heard`). `PieceNeckView` is a read-only
  `FretNeckBoard`, on the wood since ADR 0337 with the empty spots bare: every spot the piece uses in ink (`PieceNeck.spots`) and the heard tap's solid
  (`heardSpots`), drawn with the editor's `NeckSpotDot`, plus `NeckMarksLayer` and `HeardGlows` for
  the heard tap only. Under it, a read-only row of `PieceChip`s (the strip's chip face, with
  `NamingStrip.chipText` and `.heardRing`), then a `LoopPlayButton` at 52 points beside a smaller
  `LoopTempoControl` (both lifted out of the naming strip and `ContinuousLoopControls` for it). The
  board follows: it opens on `PieceNeck.span`'s centre, and `NeckFollow.target` moves it only when the
  heard tap's frets (`PieceNeck.frets`, bend and lead-in included) leave `NeckFollow.window`, the frets
  wholly in view at the board's width (the sheet's width less `NeckGeometry.namesWidth` and
  `namesSpacing`). `PieceNeck.words` says the heard tap for the line over the chips and VoiceOver. All
  of `PieceNeck` and `NeckFollow` is pure (`Core/Theory`). Seven doors (Edit loop, the Loops hold menu,
  the map's tab sheet, the Transcribe card (ADR 0374), the Journal's piece row, Name the notes'
  all-named banner, ADR 0373, and each card in Versions, ADR 0375) ask one gate,
  `PieceNeck.canWatch`: a tap on the neck and `LoopModeAccess.Facts.audioResolves`. A loop's sheet
  opens on one version (`WatchOnNeckSheet(loop:version:)`) and keeps what it draws in one `Shown`
  value. When the loop has more than one version on the neck, `WatchVersionPicker`'s pills swap that
  value while the player and its clock carry on (ADR 0375 D6).
  Since ADR 0289 the sheet also takes a **stretch of a song** (`WatchOnNeckSheet.Subject.span`): a
  section from its heading's hold menu on the song map, or the whole song from the map's toolbar
  (`SongMapView+Watch`). The pure `SectionWatch` merges every piece on the neck in the stretch into one
  `Run` in song time (the later-starting loop showing where two overlap, repeats on every pass, one
  tuning, joins dropped across loops), each tap carrying when it stops being heard, so a gap lights
  nothing (`Run.heard(at:)`, which the loop's sheet reads too, through a run of one loop).
  **Held back from 1.4** (ADR 0291): `SongMapView.opensSectionWatch` is `false`, so both map doors return
  `nil` and nothing reaches a stretch; the code and `SectionWatchTests` stay for the rethink.
  `LoopRunModel` loops either a loop's region or a span of a song (`init(song:start:end:)`), and
  `ContinuousLoopPlayer(song:from:to:)` plays it at 100%.
- **Storage.** `Loop.transcriptionData: Data?` (additive, Optional) holds a `PieceTranscription`: taps
  with optional `PieceLabel`s (pitch class · notes on the neck · chord root + `ChordQuality` suffix ·
  since ADR 0262 a dead note, `muted`, with the strings when placed, and an optional `muted` key of
  strings beside fretted notes, which an older build drops),
  plus the open strings any fret was placed against and, since ADR 0229, `changedAt` (set by a save or a
  changing *Name the notes*; the Journal's piece rows sit on that day under *All* (under *Pieces* they're
  grouped by song, ADR 0232 D20), and `PieceDateBackfill` dates older
  pieces from their 🧩 line at launch). Save writes no Journal line. Since ADR 0233, a piece saved over
  isn't lost: `Loop.keptTranscriptionsData` (additive, Optional) holds its earlier versions, newest
  first, and the pure `PieceVersions` owns the rules (save keeps the one in use, *use* swaps and keeps it,
  *delete* removes an earlier one only). `transcriptionData` still means the piece in use, so no reader
  changed and an older build or archive reads the right piece. Since ADR 0375 any version is addressed
  as a `PieceVersion` and named where it is (`PieceVersions.replace`, `Loop.setHeardPiece`), and a copy
  *played another way* is added on Done only if it changed (`keep`, `Loop.keepHeardCopy`). Both go
  through the song's shift as `heardTranscription` does. The pure `PieceVersionLines` says where a
  version sits, how it relates to the one in use (from the names alone, never a verdict) and its pill
  in Watch. Since ADR 0376 a piece also records `span`, the bounds it was counted over in song
  seconds (optional JSON, as `copiedAt` is), so the card can tell a loop that grew from a last note that
  rings: the pure `PieceFit` reads it against the loop's bounds now for the part to count and the notes
  left outside, `Loop+PieceFit` writes the merge and the trim through `pieceVersions`, and
  `PieceSpanBackfill` gives older pieces one at launch from the loop's span history (ADR 0199).
  *Count the new part* loops only that part: `LoopRunModel.setStretch`, reached through
  `ContinuousLoopPlayer.focus(on:)`, re-arms the engine on a stretch in place of the region, and the
  core puts the region back when the sheet goes. Labels are tagged JSON, so an unknown
  kind decodes as an unnamed tap. Notes on the neck are `FrettedNote`s (highest-first string, fret, and
  since ADR 0227 D9 an optional `bend` and `vibrato`, and since ADR 0230 an optional `leadIn`: a start
  fret or from below/above, and its join, for a note heard as one, on every note of a shape moving as
  one or, hammered or pulled, on each string from a fret of its own (ADR 0420), and since ADR 0288 a
  bend's shape: a released bend's size under `release` instead of `bend`, so an
  older build reads it as the fret it lands on, and an optional `preBend`; `FrettedNote+Bend` reads the
  two as one `BendShape` for the tab, the words, the glow and the drawing; since ADR 0420 a `quarterBend`,
  which isn't a size of `bend`, and a `slideOff`, `down` or `up`, both of which an older build drops) with an
  optional `into` join; one
  note is written as 0225's `fret` kind with the marks as optional keys, so an older build keeps the fret and drops the
  marks, and two or more as a `shape`, which an older build reads as unnamed. `NeckJoin` holds the join
  rule (each note from one on its own string in the tap before, which can hold more, since a chord rings on
  while one string is hammered, ADR 0420 D2; every note moving one way; the direction picks h/p or / \ and is
  never stored). What *Into it* says about a start is the pure `LeadInWords`.
  Since ADR 0296 `into` can also be `release`, a bend held on the tap before let down on this one, which
  fits on the same strings and frets instead (`NeckJoin.releases`); `NeckJoin.fits` answers for every
  join, and an older build reads `release` as no join (`PieceLabel.join(in:)`).
  `NeckShape` reads a shape through `ChordNamer` (root position first, a slash name for an inversion, an
  upside-down power chord as a 4th) or as an interval; `NeckPlacement` holds the tap rule (Chords off
  replaces; on, one note per string). The archive carries it as `LoopRecord.transcription`. `TabLine`
  draws the tab from the piece each time; no text copy is stored anywhere. For reading (ADR 0234 D8),
  the pure `PieceStaff` lays a piece out: columns with what the strings can't say above them, rows that
  fit a width in characters without splitting a column, and a by-ear piece as names in fours.
  `PieceDrawing` draws it on the Transcribe card, in Versions, the map's piece sheet and the Journal's
  Pieces row, where it folds to its count. It measures its width on an empty greedy line, never on the
  rows, because a flexible frame reports a wider child's width and would feed back.

**The song map reads the pieces** (ADR 0232, `Core/SongMap` + `Features/SongMap`). It stores nothing
of its own but four declarations: `Marker.startsSection` and `Loop.repeatsToSectionEnd` (declaration
defaults `false`), `Marker.sameAsUID` (Optional) and `Loop.repeatsTo` (an Optional String, never the
`SongMap.RepeatsTo` enum, ADR 0189), each **Optional** in `MarkerRecord`/`LoopRecord` so an older archive
still decodes. Which songs have been offered *Use your markers as sections?* is UI state, in
`UserDefaults`, not the store. Everything else is drawn each time: `SongMapInput(song:)`
copies the song into plain values (loops in seconds, their `transcription`, whether a 🧩 note is on the
loop, the markers, and the downbeats from `BeatGrid` when the song has a grid **and** `showsGridlines`), and
the pure `SongMapLayout.build` returns a `SongMap` of sections, rows (8 downbeats, or 16 s), lanes and
placements. Lane assignment is a greedy interval colouring per layer, done once per song so a piece keeps
its lane across rows; the layer comes from `PieceLabel.readsAsChord` (via `earReading`, so a shape on the
neck that spells a chord counts), else `LoopType.chords`. The screen is a `.fullScreenCover` from
`SongDetailsSheet`. Tapping a piece opens its tab sheet; holding it is a `.contextMenu` of the modes
`LoopModeAccess` allows. A mode pushes `LoopModeScreen` (ADR 0267) inside the cover's own
`NavigationStack`, after the practice screen's `pauseForNestedAudio` when the details were opened from
there; a mode picked on the tab sheet is held until the sheet's `onDismiss`, since a push can't start
under a presented sheet. `build` cuts the sections **before** placing pieces, because a repeating loop
(D14) needs its section's end: its repeats extend the interval it holds in the lane colouring, so a later
piece in that layer takes the next lane. A section's *same as* (D8) follows `sameAsUID` only to strictly
earlier section markers, which is what guarantees the chain ends. In the Tab view (D19), `SongTabLayout+SameAs.swift` writes
the earlier section's rows into it: `echo` picks its pieces, less a repeat that plays on into this section
(it draws there as itself), `shift` moves them from the downbeat nearest one start to the one nearest the
other, and `writing(_:into:spelling:)` clips each row to the earlier section and adds the lines, flagged
`isSameAs`, with `sourceStart` so a tap goes to where the pieces are. Gaps (D9) are the complement of each
layer's covered intervals (pieces and repeats) within the section, or within each row when there are no
sections, carried whole on every row they cross so the view can offer the same stretch from any of them.
A repeat's end (D15) is resolved in `SongMapLayout+Repeats.swift`: its own section's end, a later
section's, or the song's, normalised so a vanished or earlier section reads as its own.

**The map writes loops, but only its own** (D16, D17). Every write goes through `SongMapWriter`
(`@MainActor`): *Make a piece here*, copies, how far a loop repeats, and Undo. A copy's piece is computed
by the pure `SongMapCopy`: the source's taps from one pass (its length to the nearest whole bar, with a
grid) written across the target from its start, pass after pass, a new `PieceTranscription` with the
source's tuning. Undo removes only the uids the last action made: it takes them off `song.loops` before
`context.delete`, because an unsaved delete leaves the loop in the relationship (seen in a mutation run of
`SongMapWriterTests`), and the next drawing reads every loop's fields. Nothing on the map deletes any other loop, so it
needs no seam into the practice screen's model. Rows decide which pieces they hold within
`SongMapLayout.tolerance`: loop edges are stored as fractions of the song, and one ending at a section's
start reads back a hair past it.

**Put it together makes loops on the map and a routine in the review's sandbox** (D11). The pure
`SongMapTogether` reads the picked pieces as a shape and plans the blocks and the joined stretches.
`SongMapWriter.prepare` writes the command tempos asked for, the backing switch and the joined loops **in
the map's own context**, and saves. That split is forced: a loop saved from another `ModelContext` reaches
the store, but not the relationship array of a `Song` the map already holds (seen in a unit test: a fresh
fetch returned the loop while `song.loops` didn't, even after a run-loop turn). The routine itself is
built by `RoutineDetailView(container:provisional:)` in its own sandbox, which fetches the saved loops, so
backing out keeps no routine. That init's `build` closure runs when the review first draws, once a visit
(ADR 0401), and writes nothing outside the context it's handed. Whether Undo is still offered is
a fresh `RoutineItem` fetch, for the same reason.

**The Tab view is a second reading of the same `SongMap`** (ADR 0232 D10). `SongTabLayout.build(map,
spelling:)` cuts the board's sections into rows of 4 bars (or 8 s), reusing `SongMapLayout.rowSpans` and
`ticks` with shorter lengths, and turns each lane's taps into columns: a chord symbol in the chords layer,
tab cells in the notes layer when the tap was placed on the neck (`TabLine.cell`, with
`NeckJoin.symbol` in front), otherwise the name, otherwise a slash. A loop that repeats is written out on
every pass by `sounds(of:in:during:)`, each tap again at one loop length's step, with a `.repeats` column
(↻ ×N) in front of the first repeated tap (D18). A pass landing on a row's start by arithmetic is kept to one
row by `epsilon`, and the loop's start is read within `SongMapLayout.tolerance`. Spacing is pure too, in characters,
because the tab is set in a fixed-width font. `spread` puts each column just after its time, pushes it clear
of the one before, and draws a line back from the row's end, and `width(of:available:)` widens a row that
can't fit. The view turns characters into points once, from the font's advance, and scrolls a widened row
sideways. Nothing about the tab is stored, so there is nothing to keep in sync. Going from a tab row back to
its pieces needs the board row to exist, so the board is a plain `VStack` (not lazy) with typed
`SongMapAnchor` ids.

**Beside an iPad's song player the same tab follows the song** (ADR 0386, `SongTabPanel.swift`). `SongTab.drawn(from:hiding:)` builds it from the song less any loop or marker whose delete is
waiting out its Undo, and `SongTabLayout.fitting(_:width:)` breaks a row that holds more characters than the column
at its bar lines, in halves, where the map's scrolls sideways. `SongTabColumn`, a `Layout`, shares the column by the
pure `SongPlayerLayout.sideColumn`: it asks the loops' list for its natural height (a scroll view asked with no
height answers with its content's), gives it that up to half the column, and gives the tab the rest. Folded, or
saying *None*, the tab is its own height under the last loop. The pure `SongTabFollow` holds the rest: which line is
playing (in a loop, only lines the loop plays more than 0.5 s of), when the tab moves (when that line, or the next,
isn't all on show) and where a tap goes (`WaveformPracticeModel+Tab` lets a saved loop go when it doesn't reach the
line, never an unsaved one). `SongTabPlayhead` is the fourth leaf that may read the playhead: it draws nothing and
writes the line playing to `SongTabReader`, which each line reads for itself. Lines report whether they're all on
show through `onGeometryChange` and `bounds(of: .scrollView)`.

**Each mode gates on what it needs** (ADR 0138). Both surfaces that decide which loops a player can
reach — `LoopLibraryView` and `AddRoutineUnitSheet` — applied one test, `commandTempo != nil`, written
for the *trainer* and inherited by every mode after it. That put ear training, the one mode you can do
with no instrument in hand, behind a measurement you can only make **by playing the passage on your
instrument**. The preconditions now live in the pure **`LoopModeAccess`** — `allows(_ mode:_ facts:)`
over a small `Facts` value (`hasCommandTempo`, `audioResolves`): the **trainer** needs a command tempo
(its ramp is anchored on one), **ear** needs only audio it can play (the same `source != .appleMusic`
condition `playableSongs` already expresses), and ADR 0135's **improvise** needs `isBackingTrack`
**and** audio (the flag is a claim about suitability; a claim over audio that won't resolve leaves
nothing to solo over).
The `switch` is exhaustive with **no `default`**, so a new `LoopRunMode` cannot compile until its gate
is stated — the mechanical guard against exactly the inheritance that caused this. Consequently the
add-sheet's Ear bucket count now *exceeds* the Loops count (the honest difference between "captured"
and "measured"), and `LoopLibraryView` keeps the trainer gate as its default listing but adds a
**widening** "Show all loops" filter to `LibraryOptionsMenu` (Favourites narrows; this widens) with
per-row affordances built from `modes(for:)`, so an unmeasured row offers Ear and has no trainer target
at all rather than a tap into a ramp with nothing to anchor.
**ADR 0347 widened the trainer's gate to audio**: `Facts.hasCommandTempo` is gone and the trainer reads
`audioResolves`, because an unmeasured loop already had a ramp to run (`Loop.command` falls back to its
`speed`, `rampFloor` to 15 points below) and the planner already ran such loops as trainer blocks. The
library's default listing is therefore every loop that can play, the widening filter is removed from
`LibraryOptionsMenu`, and an unmeasured row says *No command tempo yet*; Start measures it.

**A loop can be a backing track** (ADR 0135, Slice 1). A section of the player's own song, looping with
no vocal over it, *is* a backing track — what was missing was classification and resurfacing, not
audio. `Loop.isBackingTrack` (a plain `Bool` with a declaration default, additive migration, the
`isFavorite` precedent) is a **player claim**, deliberately not `LoopType` (single-select, answers
*what material is this*) and not a `tags` string (open free text, string-matched — this drives a
filter, a surface and, at Slice 3, planner resolution, so it has to be exact). It is set on the loop
settings sheet under its own **Backing track** section, whose footer is guidance and not a check: the
app verifies nothing about bar boundaries, which is why the copy is musical ("a whole number of bars,
no vocal") rather than technical — the audio seam already crossfades, so there is no click to warn
about. `LoopEditSnapshot` carries the flag so the sheet's Undo covers it.

The mode is `LoopRunMode.improvise` — continuous playback of the loop's own audio at **one**
live-adjustable tempo, no ramp and no rep clock (a song block's rule, not the trainer's; ADR 0014 R1
— the app never tells you to stop playing), with notes to the same `JournalWriter` path tagged 🎸
(`EntryKind.improvise`). **Nothing listens** (ADR 0070 / 0094): no mic, no analysis, no verdict on
what was played over it. `ImproviseView` and `EarTrainingView` are the same three `LoopModeSections`
— identity header, `ContinuousLoopControls`, note capture — differing only in copy and the note's
`EntryKind`; they were extracted when the second mode arrived rather than copied. The one behavioural
difference is the seed: improvise opens at the loop's `armingSpeed` (command tempo, else **full**
tempo), because a section drawn at 70% to pick a lick off it is a poor jam tempo by default.

**Slice 2** makes it a **routine block**, mirroring ADR 0104's wiring for `.ear`: an `.improvise`
loop block resolves to `RoutineStageKind.improviseLoop` and the player embeds `ImproviseLoopRunView`
(the shared `ImproviseView` core + routine chrome + a manual **Done**, no completion screen — nothing
to grade), authored from a peer **Improvise** bucket in `AddRoutineUnitSheet` whose count sits *below*
Ear training's, since only flagged loops qualify. The Done-screen skip is now stated for the family
(`RoutineStageKind.isRampLess`) rather than testing `.earLoop` by hand.

**A block without a ramp still has a length** (ADR 0141). Ear, improvise and (once built) freeform
blocks had no defined end, so a routine containing one could not honestly state its own length — and
`PracticePlanner.estimatedMinutes(for:mode:plannedMinutes:)` discarded `plannedMinutes` for every
non-trainer mode, so it already misreported it. They now carry a planned length through the existing
ADR 0129/0130 fields, with **no new stored property**. The resolution is three-way and lives in one
place — `RoutineItem.resolvedBlockMinutes` over the pure `RampLessBlockLength` — because
`effectivePlannedMinutes` folds "the player **declined** a length" and "no session ever **sized** this
block" into the same `nil`, which are opposite intentions: the first runs open-ended, the second takes
the mode's default (ear 5 min, improvise 10). It is a **budget, not a buzzer**: `RampLessBlockChrome`
never cuts audio, never disables Done, and rounds the end **up to the next loop-region boundary**
(`finishTime`) so a phrase is never severed — which is also why such a block can overshoot its
allotment by up to one region, and why its length should be read as a floor. Since ADR 0271 the
modifier also owns the block's **Done**: one bottom bar with the time left on the leading edge and Done
on the trailing one, on the ear, improvise and freeform screens, so Done no longer sits in the nav bar
beside the routine's ✕. `RampLessBlockLengthControl`
offers **No time limit**, restoring ADR 0104 / 0135's open-ended behaviour exactly, as a choice rather
than as the only option. Reconciled with ADR 0014 R1 by separating two claims that shared one word:
R1 forbids *the app* deciding you've played enough, and the length here is the player's own — so
`RoutineBudget` still counts only `focused` blocks, and a backing loop still plans as `play` (ADR 0135
§B6a's placement stands; only its "has no defined length" rationale is amended).

Resurfacing is the flag's whole job: `LoopLibraryView` gains a **Backing tracks only** narrowing
filter beside Favourites, and the shelf reads from *every* loop rather than filtering the measured
listing — a backing track needs no command tempo, so the other way round would hide exactly the loops
a player flags and never measures. Rows carry an **Improv** button only when flagged, where **Ear**
appears on anything audible; that asymmetry is the flag's payoff. Row buttons, the long-press menu and
the pushed destination are now all driven by `LoopModeAccess.modes(for:)` over a mode + loop
`LoopLaunch` pair, so a fourth mode reaches all three at once.

**Slice 3 puts backing loops in the planner**, and closes a hole that had been open since the
taxonomy was written. `improv.vocabulary` is classed `.repertoire`, so it resolves on Path B — and
Path B opened with `guard let songUID = goal.targetSongUID else { return [] }`, while the "Improvise
in a style" goal template sets `requiresTargetSong: false`. That skill therefore produced **zero
candidates** for every player, invisibly, because the goal's two scale skills still resolved and so
the goal still looked like it worked. A backing loop is the unit that closes it: a goal naming no
target song now resolves the skill to the library's flagged, audible loops. Where Path B already
worked it is untouched — a goal that *does* name a target song still resolves to that song's own
loops first.

A jam is placed as the trailing **`play`** block, never `focused` (§B6a): `RoutineItemKind.play` is
precisely a full run-through, surfaced but unbudgeted (ADR 0014 R1), and a jam charged against a
focused budget would be miscounted work dragging ADR 0129's session sizing around. `SessionBuilder`
partitions jams out **before** selection rather than after, so scheduling one never costs the player
one of the preset's focus items; exactly one is taken (R1's structure has a single finale), and only
when the preset schedules a play-through at all — a ten-minute jam on top of a Quick fifteen would
make the short preset the long one. Its displayed minutes come from `RampLessBlockLength`, not the
candidate's `region × repeats`, because a play block carries no `plannedMinutes` and ADR 0141's mode
default is therefore what it will actually run for.

**Practice you can do without your instrument** (ADR 0139, Slice 1) — built adjacently with the
above, because both need the same structural change and neither should pay for it twice.

*The structural change.* A `LoopRunMode` now survives the whole trip: `PlannerCandidate.runMode` →
`SessionBlock.focus/​play(…, mode:)` → `RoutineItem.loopRunMode`, set by the materialiser on loop
blocks only. Without it a planned ear or improvise block persists as the **trainer** and hands the
player a ramp built from a command tempo that neither mode requires — a failure that produces a
running app and a wrong screen. The mode is deliberately **not** part of `PlannerUnitRef`: that is
the deduplication key, and a mode-bearing key would let one loop appear twice in a session, once to
train and once to sing back (§O2b).

*The third way a loop reaches a skill.* Loops now serve skills by **tag** (ADR 0074), by **flag**
(`isBackingTrack`, 0135) and by **capability** — any loop you can hear can be sung back, so audible
loops serve the three `ear.*` skills with no tag at all. That closes the mirror-image hole to the
improv one: `SkillFamilyMap` maps `ear.*` to `ExerciseTemplate.earTraining`, which left `creatable`
when ear training shipped as a loop *mode* instead (ADR 0104), leaving all three permanently
unresolvable. Both routes are stated once in `SkillFamilyMap.directLoopModes`; which loops actually
qualify is left to **`LoopModeAccess`** — the same predicate the run screens gate on, projected onto
`PlannerLoop.modeFacts`, so the planner can never schedule a mode a run screen would refuse.

*The session type.* `SessionConstraint` is a parameter on the planner's entry points, defaulted to
`.none`, not a second planner: goal weighting, dueness, prerequisite softening and block packing are
untouched, and only the pool shrinks. Under `.offGuitar` everything needing the instrument is dropped
(every exercise, every song run) and the surviving loops are **pinned** to `.ear` rather than
filtered — pinning is what lets a "learn this song" goal contribute at all, its loops arriving as
trainer work with a ramp you can't run on a train and leaving as ear work on the same material. A
pinned loop still has to qualify for the pinned mode. The warm-up is dropped with the rest
(`template == .warmup` exercises all want the instrument), and the **goal-less** Quick path takes the
constraint too, because *"fifteen minutes and no guitar"* is not a situation that waits for you to
have written a goal. Off-guitar is a property of the **mode**, never the material (§O1), which is why
a flagged backing loop is not off-guitar material as a jam but *is* as ear work. In the UI it is a
switch under the lengths on `PlannerView` (ADR 0354 D2), unpersisted (a fact about this afternoon, not a preference), and it is never
called "off-guitar" — ADR 0116 made this a multi-instrument app (§O5). The result names itself a
**Listening Session**, and the empty notice points at loops rather than exercises, since a session
built only from loops is exactly as good as the loop library and a brand-new player has none.

The **Practice space** (`Features/Practice/`, ADR 0046) is a top-level destination pushed from
the home hub's Practice card — the first-class home for trainable units, decoupling exercises
from the metronome at the product level. `PracticeView` is a **hub** of four shelves (ADR 0257): the
Today's session door, which since ADR 0354 D7 is `TodaySessionButton` (the view Home draws too,
pushing `PlannerView`) with a slim row under it for the one unsaved temporary session, then Routines, Exercises and Loops shelves, each a fixed-height sideways row
with an **All N ›** link to its library — `RoutineLibraryView`, `ExerciseLibraryView` (command-anchored
click drills) and `LoopLibraryView` (every song `Loop` that can play, measured or not — ADR 0347). A category tile opens
`ExerciseLibraryView(category:)` and a song tile `LoopLibraryView(song:)`, the same screens narrowed.
What goes on each shelf, and in what order, is the pure `PracticeHubShelves` (routine order from the
practice log, category tiles in `ExerciseTemplate.displayOrder`, song groups by recency, a card's
reminder-or-history line). The split is for clarity/accessibility; the two models stay separate
(`Exercise` is audio-free, `Loop` is file-bound) but both are "things you train," the multi-source
surface the planner composes from. The two are also **repertoire-linkable** now: a user-authored
**`Exercise.linkedSongs` ↔ `Song.linkedExercises`** edge (ADR 0111) records which songs a drill is
*for*, as a reusable association that — unlike a `RoutineItem`'s positional, disposable reference —
outlives any routine. It is the store's **first many-to-many** (every other relationship is to-one on
its inverse): `@Relationship(inverse:)` sits on the `Exercise` side only, the `Song` side is a plain
inferred-inverse array, and both delete rules are **`.nullify`** (deleting either just drops the
membership, never cascades to the counterpart). Additive optional (empty set on migration), so it's a
safe lightweight migration on two already-registered models. This narrows the old ADR-0043/0046
"`Exercise` has no relationship to `Song`" rule to *audio/tempo*-free — the edge is plain metadata,
never an audio or tempo input. It powers **"Build a routine for this song"**: the pure
`SongRoutineBuilder` reads a song's linked exercises + its loops + itself and emits `[SessionBlock]`
(exercises/loops as `.focus`, the song as a trailing `.play`), reusing the planner's
`RoutineDetailView(generatedSession:)` → `PracticePlanner.materialise` review-then-Save seam so nothing
persists until the player commits — the "planner becomes a producer of these edges" framing, with the
direct edge as the first producer. **Since ADR 0172 the edge is also walkable**, having been display
only: a drill row under *Exercises for this song* pushes `ExerciseRunScreen` inside the details
sheet's own `NavigationStack` (the same push *Build a routine* uses), while a song row on
`ExerciseDetailSheet` goes the other way through an injected `onOpenSong` — staged, sheet dismissed,
then pushed by the host, because `WaveformPracticeView` rotates (ADR 0042) and holds a keep-awake
lease and so cannot run inside a sheet. That stage → promote → clear stepping is the pure,
unit-tested **`LinkedSongRoute`**, attached by a `.linkedSongPlayer(_:)` modifier, shared by the two
hosts that inject the handler: `ExerciseLibraryView`, and `ExerciseRunView`'s ⓘ behind
`canLeaveForSong` (`!isRunning && routineContext == nil` — a *runtime* guard, since a run screen is a
setup surface before it is a running one). `RoutineBlockPreview` and `FreeformRunView` pass `nil` and
their rows stay inert. The section itself moved to **`SongDetailsSheet+Links.swift`** to keep the
sheet under the 400-line cap, mirroring `RoutineDetailView+References.swift`. The **collection-wide** sibling is `CollectionSessionBuilder`
(ADR 0118): a **Collection** is a `[String]` label axis on `Song` (ADR 0033), not an entity, so the
builder fans out across every song carrying the label, pools their linked exercises/loops/play-throughs,
**de-duplicates shared units by `uid`** (a drill linked to three songs warms the set up once), **sizes**
the pool to a `SessionLength` budget (Quick/Focused/Full, ≤ the 60-min ceiling) and **arranges** it by a
player-chosen `OrderMode` dial — `.structured` (drills→passages→play, deterministic), `.mixed` (grouped,
shuffled within), `.shuffled` (all blocks randomised) — with a small seeded `SeededGenerator` (SplitMix64)
keeping the shuffled modes pure/testable, and trailing play-throughs capped per length. Same emit-only
contract: it produces `[SessionBlock]` into the identical review-then-Save seam, no new persistence. Entry
is a **filtered-Library banner** (`CollectionSessionSheet` — a Length + Order configurator) shown only when
the Library is filtered to a single collection with ≥1 linked exercise/loop. That composition has a home:
**`Routine` + `RoutineItem`**
(ADR 0066) is the multi-unit *session* container — an ordered list of typed blocks (`focused` /
`warmup` / `play` / `rest`), each non-rest block referencing exactly one `Exercise`/`Loop`/`Song`
via a typed optional relationship (nullify-on-unit-delete, so a deleted unit orphans the block
rather than deleting the routine). An orphan block can also arrive that way from **somebody else's
routine**, and `RoutineItem.orphanLabel: String?` (additive optional, ADR 0188 S2) is what it was
called when it did — written only by the receiving door, only onto a block that resolved nothing,
and read only while `isOrphaned`, so `RoutineItemRow` can say *Chorus — Slow Bend · Skipped — not on
this device* where a locally-deleted unit still reads *Unit removed · Skipped — the unit was
deleted*. Two facts that had been sharing one row. An additive optional `Routine.lastPracticed: Date?` is stamped
when a session starts (safe SwiftData lightweight migration) and drives the home hub's "recent
routines" rail. Its pacing rules (only focused work budgeted; block caps;
proposed rests — ADR 0014) live in a pure, SwiftData-free `RoutineBudget`, which also holds the
**authoring** guard added by ADR 0127 (`allowsRest(at:in:)` / `restSlots` — a rest may never sit next
to a rest; authoring-only, so the model is untouched and an existing routine with adjacent rests
still loads and runs). Authoring is a
sandboxed editor (`RoutineDetailView`, child `ModelContext` committed only on Save; the context and the
routine in it are a `RoutineSandbox`, which the page holds with `@MadeOnce` and so makes when it opens, because SwiftUI
makes the page itself with every redraw of the screen it opens from, ADR 0401) whose two
build actions are both ADR 0127 shapes: the picker **adds without closing** (tap = add, checked row,
running tally, second tap un-adds — session-scoped, keyed on one `RoutineUnitPick.pickID` that the
editor maps to the `RoutineItem.uid` it created), and *Insert rest* **held** turns the block list into
`blocks + 1` tappable gap rows, with the guard above refusing the slots either side of an existing rest
and explaining itself in a popover anchored to the tap. Rest-insert mode suspends drag/swipe and makes
block rows inert, so every tap on that screen is a placement. And the
**player** (ADR 0071) is a *thin* session conductor — `RoutineSessionPlayer` (`@Observable`, owns no
engine) over a pure `RoutineSessionCursor` — that **embeds the real `ExerciseRunView` / `LoopRunView` /
`SongPlayAlongView` per block** (so every training aid — previews, staircase, journal — is
kept, not re-implemented), injecting a `RoutineRunContext`. Exercise blocks go through
**`ExerciseRunScreen`**, the one router that sends a `.freeform` block (ADR 0136) to `FreeformRunView`
— instructions, a clock, and an explicit Done — instead of to the tempo ramp it has no tempo for; the
library's two entry points route through the same view, because a missed branch here wouldn't crash,
it would hand the player a ramp. The routine **editor** makes the same split: tapping a freeform block
pushes `FreeformBlockPreview` (instructions, the optional click, ADR 0141's length) rather than
`ExerciseBlockPreview`'s staircase — the exercise-side mirror of the `RampLessBlockPreview` that ear
and improvise loop blocks already get, and the only block preview that is **editable**, since a
freeform block's content is the text and there is no other editor for it (progress · Skip · exit · natural-completion
hook). Each run screen keeps its own per-unit engine (`StandaloneMetronomeEngine` / `LoopRunModel` /
`SongPlayAlongModel`, the last two on a private `PracticeAudioEngine`) and signals **natural completion**
(one command-ramp pass) through additive `onRampFinished` / `onFinished` / `onReachedEnd` engine
callbacks; the conductor itself plays only the fixed rest countdown. On completion a unit lands on a
**Done screen** (`RoutineBlockDoneView` — completion beat + optional mastery tap (on a loop, a rating of the run
alone: it opens blank and is kept only on a note written there, ADR 0359 D5) + optional inline note +
an optional **command revision** card for an exercise or a loop (opt-in; ADR 0079 §7, ADR 0134 — and
since ADR 0333 D3 **Warm-up · Command · Reach** rows that follow command until stepped by hand, pure
in `CompanionTempos`, landed as a `TempoChange` through `Exercise.apply(_:)` / `Loop.apply(_:)`; since
ADR 0348 the rating leans the card only while it is off — switched on it holds its lean,
`CommandOffer.cardStance`, and a note committed with a move records it in `JournalEntry.commandBpmMovedTo`
/ `commandTempoMovedTo`) + an **Up next**
preview of the next unit, committed together on Continue/Finish; a top-left chevron exits the routine
from here) — **manual advance the default** (ADR 0071 R4); the `routineAutoAdvance` setting (default off)
advances straight through instead (skipping the Done screen and so any promote), Skip bypasses the gate. A block authored to **repeat** (`RoutineItem.reps`, ADR
0076) runs back-to-back that many times before advancing — the pure cursor carries a rep counter
alongside the block index, `advance()` steps the rep (rolling to the next block on the last one) while
a user **Skip** (`skip()`) abandons remaining reps; the Done screen shows only after the last rep, the
progress strip reads "Rep N of M", and the run screen is keyed on the rep so each restarts fresh. Each
block is previewable **before** the routine starts
(ADR 0071 R4b): tapping an exercise/loop block in the detail editor pushes a read-only `RoutineBlockPreview`
(content + tempo + staircase + a short audio audition — a `CommandTempoPreviewPlayer` metronome click for
exercises, a `LoopAudioPreviewPlayer` of the loop's real audio for loops, each on its own engine). Because
previews happen up front, **Start** runs straight into block one (`shouldAutoStart` no longer excepts the
first block; `routineAutoStart` off still waits per-block). A **song
block** is the audio-only `SongPlayAlongView` — a fixed play-along speed (no ramp, ADR 0070), play/pause
and −10s/+10s, local/iCloud files only (ADR 0001); it loops until **Done** by default, or plays through
once and advances per the `routineSongLoop` setting. Done and the play-through both log a `.song` run
through one `finish()` (ADR 0266); Skip still logs nothing. It has **zero evaluation surface** (ADR 0070) —
completion is the material's length, not a graded take. `RoutinePresets` seeds three curated in-house
starter routines once on first launch (after `PracticePresets`, resolving blocks against the seeded
exercises **by name**; exercise-only, since loops/songs need user audio at cold start). The **planner**
(ADR 0072, V2 Slice 1) is now a live producer of this same `Routine`: a pure two-stage pipeline in
`Pocket/Core/Planner/` — `DueScore` ranks candidates (`goalWeight × dueness(lastPracticed) × need`,
ADR 0015 S5: an exercise's `1 − mastery/5`; since ADR 0359 D11 a loop's distance from full speed on its
**measured** command, `(1 − command) / (1 − TempoMath.minSpeed)` clamped to 0…1, which meets the old
scale at 85% = 4, 70% = 3, 55% = 2) and `SessionBuilder.buildSession` lays the ranked `PlannerCandidate`s

**A tempo can leave the song player (ADR 0170).** Holding the speed bar's BPM callout — the
gesture that opened the tempo editor from ADR 0024 until now — lifts the **effective** tempo
(`song.bpm × speed`, the number on screen, so a slowed reading carries slowed) into
`WaveformPracticeModel.carryingTempo`, a per-hold snapshot with a minted identity, and
`CarryTempoSheet` offers two destinations. **To the metronome:** `MetronomeView(initialBPM:)` seeds
a fresh `StandaloneMetronomeEngine` through `setBPM` as it's made — through `setBPM` because
this is the first tempo to reach the metronome from outside its own controls and the song player's
range is wider (a 300 BPM song at 1.5× carries 450), and as it's made (`@MadeOnce`, ADR 0388) because the body
reads `engine.bpm` on its first pass; the song is paused first via the existing `pauseForNestedAudio`
seam. **Into a new exercise:** `NewExerciseSheet` seeded with the tempo, the song's meter
(`TimeSignature.forStored` off `Song.beatsPerBar`/`noteValue`) and the new `initialSongs`, which
pre-ticks the ADR 0111 link picker so a drill born from a song arrives tied to it; the template
picker runs (unlike the automator's `.basic` seam) and creation funnels through
`NewExercisePlan.finalise(in:)`, the shared insert, as its third host. The destination **replaces the
chooser's content in place** rather than being presented from it, so the waveform screen declares
nine presentations rather than eleven — ADR 0163's constraint on what
`WaveformPracticeView.body` reads is unchanged, and the sheet is wired through the
`carryTempoSheet(_:)` modifier to keep that body inside its size budget. The app's
`onLongPressGesture` count is unchanged at nine: this repointed an existing hold rather than
spending a new one.

**A mastery rating carries the conditions it was taken under (ADR 0169).** `Exercise.masteryTempo`
+ `masteryNotesPerBeat` and `Loop.masteryAtSpeed` are stamped by the models' own `rateMastery`, the
single write path — the same "bind the achievement to what it was measured in" rule `promoteCommand`
applies to `commandNotesPerBeat` (ADR 0121). The pure `MasteryReading` decides when a reading has
gone **stale** (the command, or an exercise's rhythm, has left the stamp; an *unstamped* pre-0169
rating is never stale), and `DueScore.masteryTerm` floors a stale rating at `masteryTerm(4)` instead
of letting a 5 zero the product. That closes a live bug in which accepting a raise on a mastery 5 —
`commitDone` writes the rating and the promote in one commit — sank the drill to the bottom of the
ranking at a tempo it had never been rated at. ("Retired" is loose: `SessionBuilder.ranked` filters
on `priority`, not score, so a 0 sorts *last* rather than being excluded.) The rating itself is never rewritten (ADR 0070); only the note that its
conditions moved is new. The stamp is read back as a caption under the mastery row on the exercise
detail's Progress section ("Rated at 90 BPM · 8ths"), never on the Done screen, which is a commit beat
rather than a read-back. **The loop half went with ADR 0359 (D5):** a loop keeps no rating, so
`Loop.rateMastery`, its stamp and its caption are gone; `masteryAtSpeed` stays in the schema and
archives, unread. A loop drill's Done card still takes a rating, which leans `CommandOffer` and is
kept only on a note written there (`JournalWriter.add(…, runRating:)`), so the card opens blank.

**A command move sets the rating aside (ADR 0250).** Each model writes `commandTempo` through
`moveCommand(to:)` — the path `promoteCommand`, `settleCommand` and the loop editor share — which moves
the rating to the additive `previousMastery: Int?` when the stamp no longer matches the new command
(or, for an unstamped rating, when the effective value actually changed). The unit then reads
unrated at its new tempo, which `DueScore` treats as most due, and the read-back caption becomes
"Last rated 5 at 70 BPM · 8ths". `ratingWouldBeSetAside(movingTo:)` is the same rule asked ahead of
the write. `rateMastery` writes nothing for an
unchanged value, so a completion screen handing back its pre-filled row on Continue can neither wipe
the set-aside rating nor re-stamp an old one at a new tempo. `MasteryStaleBackfill` runs every launch
beside `PieceDateBackfill` and sets aside any rating 0169 left stale; the stale reading and its
`DueScore` floor remain as the fallback. Since ADR 0359 all of this is an exercise's: a loop's
`moveCommand` writes the command alone (it stays the one door, for `promoteCommand`, `settleCommand`
and the editor), the backfill fetches exercises only, and `LoopTempoSnapshot`/`LoopEditSnapshot` carry
no rating fields. Slice 2 adds the pure `SongSpeed` (Foundation-only): the
slowest measured loop's command, shown beside a song's mastery on the title strip and in Song
details, never folded into it. Its `isFullSpeed` (the loop badge's rounded percent ≥ 100) is the one
full-speed rule, and `PracticeStats.isAtFullSpeed` reads it too, so *Mastered* is a loop whose
**measured** command is at full speed (ADR 0359 D12; under 0250 D10 it was a 5 at full speed, on the
effective command, which an unrated rating's pairing justified and a bare command does not).
ADR 0359 folds the two the other way: the speed is the song's one progress line. The Songs library
groups by `SongSpeed.Tier` (*Under 75%* · *75–99%* · *Full speed* · *Not measured*; `SongGrouping`
keeps the stored value `mastery`, so a library left on Mastery opens on Speed), and the cards, Home
and Song details show the speed where the dots were.
into `[SessionBlock]` honouring the ADR 0014 pacing (≤20-min blocks, U-shape with the top-due drill
last, warm-up LRU-picked / unbudgeted). **A preset denominates focused *blocks*, not minutes
(ADR 0129):** `SessionLength` is `blocks × itemsPerBlock` — Quick 1×3, Focused 2×3, Full 4×3 — each
block 15 minutes shared among the items it actually holds, with a rest **between blocks** rather than
between every item, and R7's hour reached exactly by `.full` rather than clamped. A candidate's own
`estimatedMinutes` no longer sizes its slot; the block's share does, and the run fits its ramp to that
share via `SessionEstimate.fitted` (dwell-only stretch), carried to the run screen as
`RoutineItem.plannedMinutes` → `RoutineStage` → `RoutineRunContext`. That inversion is what stopped a
one-minute-estimating drill from flooding a "Quick 15" with fifteen items and fourteen rests. **The fit
is bounded** (device pass 2026-07-31): `SessionEstimate.clampedDwell` holds it within 0.5…2.5× of the
authored dwell, and where the clamp bites the block's *estimate* gives way — `effectiveMinutes` prices
the ramp that will actually play, so the readout never promises time the run won't spend. **Loops go
through the same door** via `LoopEstimate`, a separate estimator because a loop ramp's plateaus are
percent-of-original over `regionSeconds` passes, not BPM over bars — feeding `LoopRunView.routine`, the
routine block preview, and `PracticePlanner.estimatedMinutes(for:mode:plannedMinutes:)` (ear-training
blocks have no ramp and keep region × repeats). **A block may decline the fit** (ADR 0130):
`RoutineItem.usesAuthoredLength` is a per-block opt-out — a *flag*, not a cleared `plannedMinutes`,
because the allotment is the only record of what the session asked for and clearing it would make the
control one-way — and `RoutineItem.effectivePlannedMinutes` is the single expression the run
(`RoutineSessionPlayer.stage`), the block preview and `estimatedMinutes(forRoutine:)` all read, so a
decline cannot take on one surface and not another. The block preview states both numbers where they
differ (`BlockLengthControl`) and carries the toggle; the routine's estimate re-flows on the spot,
which is what makes the opt-out a knowing spend rather than a hole in the preset's promise. **A block
may also be marked to record** (ADR 0179): `RoutineItem.recordsTake` rides the same preview beside it
(`BlockRecordControl`) and the same save discipline, reaching the run through
`RoutineStage.recordsTake` → `RoutineRunContext.recordsTake`. The run screens read it in `.onAppear`
and call `RecordingController.armIfPermitted()` — a **synchronous, non-prompting** arm added for this,
because a routine with auto-start on cannot wait on a permission dialog; the prompt happens when the
block is marked. From there the take rides the `beginArmedTake()` already in `commitAndStart`, so no
audio-session category flips mid-run. The take is owned by the `Exercise`/`Loop`, never the routine,
and the block's Done screen offers it back through `RoutineTakeLookup.take(from:since:)` — a **cutoff**
against the block's start, so the completion beat can't offer a take from an earlier day.

**Which blocks can be marked is one rule, on the model** (ADR 0180): `RoutineItem.canRecordTake`. Three
surfaces have to agree about it — `stage(for:)` that acts on the flag, `RoutineItemRow` that badges it,
and the leading **swipe** (`RoutineDetailView+Record`) that sets it — and the failure when they disagree
is a badge promising a recording nothing will make. Every `LoopRunMode` qualifies, reversing 0179's
trainer-only guard: **ear** and **improvise** blocks never auto-start, so the flag *pre-arms* their own
still-visible ring rather than replacing it, and the take begins with the backing track instead of
waiting on a tap mid-jam. A **freeform** exercise does not: `FreeformRunView` records through a live
start/stop toggle with no armed state to pre-set and no start event to hang a take on. Reorder answers
to the same gate as delete for the same reason (`blockMoveAction`) — `List` drag-reorders on a long
press with `editMode` inactive, so the unconditional `.onMove` this replaces let a saved routine be
rearranged from its read-only screen. Selection
**deals across goals** rather than skimming
the top N (`SessionBuilder.ranked` → `roundRobin`, keyed by `PlannerCandidate.goalUID`): at three items
a straight top-N gave every slot to one goal. Both import
Foundation only (no SwiftData/SwiftUI), so they're unit-tested and reusable by a future AI producer
(ADR 0002). The **front-half** (ADR 0073, V2 Slice 2) sits ahead of `buildSession`: a `Goal` (title,
`weight`, `skillIDs` indexing the pure `TechniqueTaxonomy` table, optional `targetSong`) is expanded
by `CandidateDeriver.deriveCandidates` into that ranked `[PlannerCandidate]` — Path A resolves a
technique skill to library exercises via the coarse `SkillFamilyMap` (`ExerciseTemplate → [SkillID]`,
no per-exercise tagging) **plus any loop the user tagged with a matching skill bucket** (ADR 0074,
V2 Slice 4 — `SkillFamilyMap.recognizedTemplate(for:)` reads a `Loop.tag` back to a coarse template,
projected onto `PlannerLoop.templates`; untagged loops stay Path-B only, no schema change), Path B
resolves a `repertoire` skill to the goal's target song (its loops + the song run), with a **soft**
down-weight when a skill's direct prerequisites are unrated (never a hard gate — ADR 0016 ↔ 0071 at
the selection level). The dueScore multiply stays in `SessionBuilder`,
so goal-priority and dueness/mastery compose once. `GoalTemplateLibrary` seeds ten curated goals.
**ADR 0216 slice 1** reads this machinery back to the player without changing it: `GoalReach` asks
`CandidateDeriver` what each of a goal's skills pulls — **one skill at a time**, so a drill two
skills share is credited to both — for the reach line under every skill in the goal editors;
`SkillAssociation` answers *which types work on a skill by default* in `ExerciseTemplate.displayOrder`
(never the family map's `Dictionary` order) and picks the single fix to offer for a skill that
reaches nothing; `SkillExplainer` is the text behind a skill's ⓘ — one hand-written sentence per
taxonomy row, the rest derived from the same tables the deriver reads. All three are pure.
**Slice 2** makes the link editable: `Exercise.skillIDs` / `Loop.skillIDs` state what a unit is for
— empty follows the type, non-empty replaces it (`SkillAssociation.effectiveSkills`), and a loop adds
its recognised tags (`loopSkills`) — projected onto `PlannerExercise.skills` / `PlannerLoop.skills`,
which `techniqueCandidates` and `prereqMet` read in place of `SkillFamilyMap`. A `custom:<uid>` id
names a `CustomSkill` row and resolves to every unit that states it, at the goal's weight. With
nothing stated the output is exactly the family map's, and a test holds it there. The
profile's declared taste tilts this pool via a **lift-only `PracticeEmphasis`** (ADR 0113 S3): a
`deriveCandidates(…, emphasis:)` multiplier (default `.neutral`) that raises a candidate's priority
when its skill is in the declared genres' `GenreSkillMap` union or its mode matches the dream's
`emphasisedMode` — capped below a High goal's weight so it re-orders, never gates.
The impure `PracticePlanner` (`@MainActor`) projects `Exercise`/`Loop`/`Song` into candidates
(`planQuickSession`/`planGoalSession(…, profile:)` — the latter builds the emphasis from the profile)
and materialises the blocks into a persisted `Routine`
(exercises by `uid`, loops by `uid`, songs by a deterministic `PlannerID` since `Song` has no stored
`uid`). The **UI** (ADR 0015/0073, V2 Slice 3; one question since ADR 0354) is
`Features/Practice/PlannerView` — *How long have you got?*, one button per `SessionLength`, each
building a provisional `Routine` reviewed in `RoutineDetailView` before Start. Which goals feed it is
`SessionGoalUse`: two switches, one per tier, on the `SessionGoalsSheet` behind *Edit goals*, and a
sentence (`SessionGoalSummary`) says the result; nothing in use ⇒ the Quick-session fallback. Only
**today's** `Goal`s count (`Goal.todays`, ADR 0354 D5): a short-term goal set on an earlier calendar
day is kept in the store but read by no planner, editor or Oracle path. **Start does not keep a
planner session (ADR 0243).** `RoutineDetailView` is told what Start does by its `startsAs:
ProvisionalStart` — `.temporary` from `PlannerView` and the library's Quick session, `.saved` from the
three song-side producers — and a temporary one is inserted with **`Routine.isTemporary = true`** (an
additive `Bool`, `isFavorite`'s shape), and every *other* temporary routine is deleted **in the same
save, through the review screen's sandbox** — the context that made the new blocks. Deleting through
the main context instead unlinked every block the two sessions shared (`Routine.deleteTemporaries`). "In the store" and "in Routines" are now different questions:
`Routine.saved(_:)` (`Routine+Temporary`) is the filter every *what you keep* surface reads — the library's
`presentRoutines`, Practice's count, Add to routine, the archive (`ArchiveBuilder`), name de-duplication
— while Jump back in and a session note's link read every routine as before, and the Practice hub's
row under Start today's session offers the one temporary session (ADR 0257 retired Home's Recent routines rail). On
the routine screen `existsInStore` still means in the store and `isSaved` gates reminder, references and
share; *Save as a routine* on the finish screen writes the main context, so the screen under the
player rebuilds its sandbox on the cover's dismiss. Runs and notes already hold the routine by a loose
`uid` (ADR 0117/0143), which is what makes deleting an unsaved one lose no history. That review carries an
**Estimated length** readout + soft over/under-budget hint vs. the chosen length (R3, `RoutineDetailView+Length`):
pure `SessionEstimate` turns each exercise's ramp staircase into minutes (per-plateau tempo × meter, not
a flat default), times each block's additive `RoutineItem.reps`, summed by `PracticePlanner.estimatedMinutes(forRoutine:)`
and classified by `SessionEstimate.fit` — guidance only, never a gate. A **generated** block states its
own allotted minutes (`plannedMinutes`), and the estimate prices the *fitted* run rather than reading the
allotment back as fact — the allotment is the block's ask, and a bounded fit may not reach it; the hint names the **preset** rather than quoting a minute
budget, because under ADR 0129 the player picked a block count and a freshly generated session is
on-target by construction — so it only speaks up once blocks are added or removed. `GoalEditorView`
(template picker → name → priority → skill-trim → optional target song → met/delete), with the pure
`GoalPriority` mapping Low/Normal/High ↔ the stored `weight`. Its **Add skills** button (R2) opens
`SkillPickerSheet`, a `.searchable` family-grouped picker over the whole catalog backed by the pure
`SkillCatalog` (family-by-prefix grouping + name search) — so a goal isn't limited to its template's
seeded skills, with no free-text (search only narrows the fixed `TechniqueTaxonomy`). `Exercise` gained self-rated
**`mastery: Int?`** + **`lastPracticed: Date?`** (mirroring `Loop`/`Song`; the app never grades
playing — ADR 0070/0072), stamped on run and rated on the detail sheet. `ExerciseLibraryView` owns exercise **create**
(`NewExerciseSheet`, Practice's own path now the metronome's save UI is retired — note the metronome's
toolbar "Save as exercise" seam (ADR 0260) is still a **second host** of that sheet, sharing its insert via
`NewExercisePlan.finalise(in:)`, ADR 0128), **duplicate** and **delete**;
tapping one pushes `ExerciseRunView`. `LoopLibraryView` is read-through — loops are made
and removed on the waveform screen, not here — and lists those with a measured command
(`commandTempo != nil`, an **in-memory** filter, never a SwiftData optional `#Predicate`, which
starves the main thread and froze navigation — guarded by `PracticeRunUITests`); tapping one pushes
`LoopRunView` (Phase B, below). Both libraries carry a **sort menu + search** (ADR 0056): the pure
`PracticeLibrarySort` orders each list by the persisted key/direction (loops by Song · Name ·
Command, Mastery having gone with ADR 0359 D8, whose stored value now reads back as Command;
exercises by Name · Command · Recently added) and filters by query, layered
in-memory over the loop `commandTempo` gate — mirroring the song library's `LibrarySectioning`
idiom, with the choice remembered per library via `@AppStorage`. The **exercise** Command key
ranks on `ExerciseSortFields.commandNotesPerMinute` (`command × notesPerBeat`), not on the bare
BPM: 80 BPM means four different things at quarters / eighths / triplets / sixteenths, so raw BPMs
aren't comparable across rhythms (the seeded *Spider Walk* at 80 @ sixteenths is 4.5× the note
speed of *Chord Changes* at 70, a difference bare BPM read as 14%). Bare BPM stays the first
tiebreaker, then name. **A comparison aid, never a difficulty score** — see `NoteRate`.

**Every grouped library list collapses from its section headers** (v2 close-out Slice 5).
`UI/CollapsibleLibrarySection` is a `Section` with a tappable header — chevron, title, count —
adopted by the song library, the exercise library (template sections, ADR 0068) and the loops
library, which **gained its song sections in the same slice**: it had been a flat run of every
measured loop, and `PracticeLibrarySort.loopSections` now buckets it by song (A→Z, detached loops
under "No song" last, matching `AddRoutineUnitSheet`'s grammar) with the chosen sort ordering the
loops *inside* a song. Grouping and sort are separate axes, so the descending flip reverses a
section's items and not the section order — the same rule `exerciseSections` already followed. The
collapse itself is the pure `LibrarySectionExpansion` over one `@AppStorage` string per list:
**collapsed is what's stored** (a template first used tomorrow, or a song imported next week, arrives
open rather than shut), and a **live search forces every section open**, since a query matching rows
inside a folded section is the one way a collapse reads as a bug. The song library scopes its stored
titles by grouping key, because "A" under Artist and "A" under Title are different sections.

**Row affordances are one shared modifier, not four implementations.** `.pocketRowActions(…)`
(`UI/PocketRowActions.swift`) packages a row's long-press menu (item actions → Favourite → Delete),
its leading favourite swipe and its trailing delete swipe; the exercise, routine, loop and song
libraries all adopt it, and every parameter is optional so a list declines what it doesn't own
(`LoopLibraryView` passes no delete — a loop belongs to its song). Delete routes through the
`\.rowDeletion` environment seam into a screen-scoped `RowDeletionCoordinator`, installed by
`.pocketRowUndoHost()`: the row is **hidden and the delete deferred** behind a ten-second
`UndoToastView`, committing when its time is up, a second delete arrives, the screen disappears or
the app backgrounds. `UndoMessageClock` says when its time is up, here, in the song player and on the song map
(ADRs 0424, 0440): ten seconds, the last six given up if something is presented over it. With VoiceOver on it has the message read out, and
with that or Switch Control on holds it until it's used, closed or covered. The host saves straight after each delete it commits (`saveOrLog()`), not leaving
it to autosave: the window often closes as the app leaves the foreground, and a closed app had brought
the row back on its next launch. That is the opposite of the waveform's delete-then-restore-from-snapshot (ADR
0019) and deliberately so — restoring an `Exercise` or `Song` would have to rebuild routine-block
links and song links that the real delete nullifies, whereas deferring destroys nothing. (Journal
entries and takes are no longer among them — ADR 0151 made both outlive their unit.) The coordinator is **screen-owned** (`@State`, passed into
`.pocketRowUndoHost(_:)`): a modifier applied inside `body` publishes to that view's descendants
only, so the screen needs a direct handle to project its `present…` lists, which filter pending rows
out of the list, the empty state and the filter menus; the environment seam is the rows' route in.
The trailing swipe's Delete is a plain `danger`-tinted button rather than `role: .destructive` —
that role animates the row away on tap regardless of the data, which under a deferred delete defeats
Undo. `RowUndoUITests` guards both (delete → Undo → row back, no navigation).
Duplication is pure model code (`Core/Models/UnitDuplication.swift`): `CopyNaming` for the
"X copy 2" rule, `Exercise.duplicated(named:)` and `Routine.duplicated(named:)` +
`RoutineItem.copying(_:order:)`, all carrying shape and dropping history/provenance (a fork of a
free-taste preset loses `presetSlug`, so it can't inherit the ADR 0112 run allowance).

`ExerciseRunView` **owns its own `StandaloneMetronomeEngine`**
(independent of the
metronome screen's): it edits working / command (each **typable** via `EditableTempoRow`, not
just the −/+ steppers) plus the run's shape — the phase rows of `PracticeSettingsPanel` (ADR
0221) — while stopped, shows the
routine staircase (the shared `RoutineStairs`), and on **Start** commits the edits and hands the engine the
`Exercise`-shaped `CommandRamp` via `engine.run(ramp:)`, then shows a live BPM / beat / session
readout. While a run plays, `RoutineStairs` **lights the live plateau** — fed by the engine's
`currentRampPlateau` (the pure `CommandRamp.currentPlateauIndex(…)` over the accrued elapsed) —
instead of the old permanent dwell highlight. **On an iPad** (ADR 0382 D4) the chart keeps the iPhone 17's
proportions. Each run screen reads its sizes with `onGeometryChange`, which lays nothing out, into a
`RunScreenMeasure`: the screen, what its scroll view shows between the navigation bar (or the routine's
strip) and the transport, and its content. The pure `RunScreenLayout` turns them into the bars' height: the
phone's 96 pt on a screen narrower than 700 pt or shorter than 500 (D2's lines); otherwise about 3.7 : 1 to
the width, at most 30% of the screen's height and 300 pt, and no more than the room the content leaves
(`stairsRoom`), never under 96. `RoutineStairs.barHeight(_:)` draws it. The measure keeps the bars the
content was laid out with, so the room comes out the same whatever the bars and the chart settles in one
pass. The scroll view's own height is the room: the insets its geometry reports are the window's, and taking
them off as well left 446 pt of a 640 pt room (iPadOS 26.5 and 18.5). `RoutineBlockDoneView` and the routine
player's tune-up and finish screens take 0105's readable column.

**A run in two panes** (ADR 0382 D4): from 900 pt of its own width, on a screen wider than it is tall,
`RunScreenLayout` says `.panes`, and the pure `RunPanes` works out every size from the screen, the height
shown and the height of what stands over the tempo. `RunScreenSize.panes(at:)` is where a run screen and the
routine player both ask, and it answers one column at the accessibility text sizes. The sizes go down the
environment (`runShapeSize`, `runReadoutSize`), whose defaults are the phone's, so the fretboard, the lane,
the chords and the tempo are the same views on both. They are set on the scroll view's content, so a sheet
opened from the screen keeps the phone's. The left pane is the run screen itself, with `RunShapeCardFrame` around its shape. The right one is a
trailing `safeAreaInset` put on **outside** the transport's (`runScreenSide`), so the transport stands under
the left pane alone and the live surface isn't rebuilt when the pane arrives: it holds the beat its walk
started on, and a new one would start over in the middle of a run. On a run of its own the pane is
`RunSidePane`: the notes, the last take, played by `TakePlayback`, and the settings, with the paused run's
`RunChart` in their place. In the routine player, `RoutinePlayerView` puts `RoutineSetList` there and hands
its own `RunPanes` to each block through `RoutineRunContext`, because the block's screen is only as wide as
what's left. A block says what stands under the list, its settings or its paused chart, through
`RoutineBlockAside`, kept with the run it's about so the list never draws the last block's.
`RoutineSessionPlayer.jump(to:)` goes to a tapped block, and the cursor's `finished` holds the ones that ran
to their end.

When a standalone run **finishes naturally** (the ramp's
own `onRampFinished`, never a manual stop), it presents the **same `RoutineBlockDoneView`** a routine
block finishes on (`upNext: nil` — ADR 0079 §2, reusing the integrated surface rather than a bespoke
one): completion beat + optional mastery + note + an editable **Move command to {value}** promote toggle
(defaults to `min(ceiling, reach)`, ±/typed for a custom command) that, on Finish, moves command to the
chosen value and **persists immediately** (no later Start to carry the write — ADR 0079 §3); no toggle
when the ceiling-aware `PromoteOffer.canPromote` is false. The old pre-run promote button is gone (§4). Its `practice` accent (the brand hero: terracotta since ADR 0292) marks it as a distinct space from the metronome's plum.
The `Exercise` model now stores the `CommandRamp` recipe **natively** (ADR 0046 §5): `rampStepBPM`
/ `rampIntervalCount` / `rampIntervalUnit` plus `dwellIntervals` (the command-plateau hold, **now
user-tunable** via a Dwell row in the Steps panel — ADR 0078, previously hardcoded on save),
`includeBackoff`, and the
`rampReachSteps` / `rampBackoffSteps` counts (additive `Int` fields, declaration-defaulted to `0`),
instead of borrowing the free-play automator fields the ADR 0045 shortcut reused. The `automator* → ramp*`
rename is a **lightweight, data-preserving** migration via `@Attribute(originalName:)` (no
drop+add), and the now-meaningless `automatorEnabled` / `automatorCeiling` columns are dropped;
all new columns carry declaration defaults so the store opens without a 134110 wipe. **ADR 0221**
shapes the run phase by phase: six more additive fields — `includeWarmup` / `includeReach` (switches
beside `includeBackoff`; only command is mandatory), `rampWarmupSteps: Int?` (the warm-up as a
**count** of intermediate stops, spaced like the reach and back-off; `nil` on older rows, which
derive it once from `rampStepBPM` through `Exercise.warmupSteps` and never read the stride again
after a save), and `rampWarmupHold` / `rampReachHold` / `rampBackoffHold` (intervals each rung
holds, default 1). They travel as one pure value, `RunShape`, through `Exercise.runShape` /
`applyRunShape(_:)`; `CommandRamp` takes them in place of its old `stepBPM` and clamps every phase's
rungs to its tempo gap (`rungs(steps:from:to:)`), so the count shown is the count drawn. The backup
and hand-over record (`ExerciseRecord`) carries them as Optionals, applied by
`Exercise.applyPhaseShape(from:)`. Six
**curated in-house starter exercises** (`PracticePresets`) are seeded **once** on first launch
(from the app root's `.task`) so Practice is never empty; seeding is gated by a versioned
`UserDefaults` flag rather than an empty-store check, so deleted presets stay deleted, and each is
built through the same `Exercise.commandAnchored` factory as the create flows (no special "preset"
status).

**Loop training runs (Phase B, ADR 0046).** A measured loop trains the **same** warm-up → dwell →
reach → back-off `CommandRamp` as an exercise, but against its time-stretched **audio** rather than
a click — so its tempos are **percent-of-original** (`×`), not absolute BPM. `CommandRamp` and
`TempoStretch` are **reused, not forked**: `LoopCommandRamp` maps a loop's `×` working/command/reach
to integer percent (`0.85×` → `85`) and builds a `CommandRamp` whose `.bars` interval counts loop
passes (a loop has no metronome bars), and the `×` reach derives from `TempoStretch.targetSpeed(forCommand:)` — the
unit-generic `target(forCommand:…)` with `×`-unit clamps (`+0.02…+0.10×`). `LoopRunView` mirrors
`ExerciseRunView` (working/command as %, derived reach, the same `RoutineStairs` and the same
`PracticeSettingsPanel` phase rows in % and passes, ADR 0221 D8), and — like the exercise run (ADR 0082, mirroring ADR 0079) — a **standalone
loop run that finishes naturally** now lands on the same `RoutineBlockDoneView` (completion beat +
optional mastery + note + an editable **Move command to {value}** promote toggle, `PromoteOffer` at a
200%-of-original ceiling; since a loop's command is a percent of original, every loop tempo reads with a
**`%`** and never "BPM" — the nudge reads **"90%"** and the shared `RoutineStairs` signpost, once
hardcoded to `"{n} BPM"`, now reads **"90%"** for a loop — via a single value-only `TempoUnit`
(`.bpm`/`.percent`) passed into both `RoutineBlockDoneView` and `RoutineStairs`), committing all three
through the loop's single `persist()`; the old in-setup
loop promote button is gone. A loop's trainer is reachable from Practice → Loops **and** via a
**Practice now** button in the loop edit sheet (shown once a command tempo is set — the same gate that
surfaces a loop into Practice → Loops), which the waveform launches full-screen (`practiceLoop`, staged
through `pendingPracticeLoop` so the run cover presents only after the sheet dismisses) and returns you
to the waveform on exit. It **owns a `LoopRunModel`** which in turn owns a private
`PracticeAudioEngine`: it resolves the song file (the shared `SecurityScopedAccess`, extracted from
`WaveformPracticeModel`), loops the region (`setLoop`), and polls the engine's **`loopIteration`**
each tick → `ramp.bpm(elapsedBars: reps)` → `setRate(percent/100)`, stopping at `ramp.isFinished`.
The ramp advances by **loop repetitions, not seconds** — one pass through the region is one interval,
and every hold is a number of passes (`LoopCommandRamp.passesPerInterval`, ADR 0221 D8; the command
dwell is `rampDwellIntervals`, ADR 0078). Before 0221 a player-set **reps per step** multiplied every
hold; it is folded in on read by `Loop.runShape` and retired (`rampRepsPerStep` written as 1) by the
first save through `Loop.applyRunShape(_:)`, so no stored loop changes what it plays. An exercise
does the same with its four-bar interval (ADR 0344): `Exercise.runShape` multiplies the stored holds
by `rampIntervalCount` (4 on every drill saved before), `Exercise.applyRunShape(_:)` writes them in
bars with `rampIntervalCount` as 1, and `Exercise.ramp` plays the shape at an interval of one bar. A loop's holds
range over 1…32 passes, an exercise's over 1…1,000 bars (ADR 0270), stepped by one since ADR 0344: the ceiling rides on the shape
(`RunShape.holdCeiling`, which `Loop.runShape` sets — ADR 0226 D3), so no host passes it. A folded
hold can still exceed it, and `RunShape.setHold` walks such a value down rather than snapping it. On an
exercise whose drill comes round in whole bars, the holds go by the drill (ADR 0367): the pure
`DrillPhrase` works out its **phrase**, the bars it takes to come round, from the drill as set up and
never stored, and `RunShape.inPhrases(of:)` reads each stored hold as the nearest whole number of
phrases and makes the phrase the shape's `holdStep`, so the − and + move a phrase at a time.
`Exercise.playedShape` is that reading in the stored meter, which `Exercise.ramp`, the block preview and
the planner use; the run screen reads its own shape in the phrase of the meter it holds, keeping the
phrase in state, and its save writes the holds as they played. `SessionEstimate.fitted` takes the phrase
and moves the command hold in whole phrases (D7). The holds stay stored in bars. The ramp
reuses `CommandRamp`'s `.bars` interval mechanism with "bars" reinterpreted as loop passes, and
`loopIteration` is rate-independent so a plateau holds a fixed number of reps regardless of the
tempo it plays at (and freezes naturally on pause). The tempos ride existing fields —
`speed` (working) and `commandTempo` (command), reach derived — while the **ramp shape** persists in
dedicated, declaration-defaulted fields — the ADR 0057 follow-up's `rampWarmupSteps` /
`rampReachSteps` / `rampBackoffSteps` / `rampRepsPerStep`, and ADR 0221's `includeWarmup` /
`includeReach` / `rampWarmupHold` / `rampReachHold` / `rampBackoffHold` (carried by `LoopRecord` as
Optionals, so an older backup decodes and folds as it would have) — kept **separate**
from the ADR-0013 automator (`automatorStepCount`/`automatorLoopsPerStep`, the waveform "steps to
target" ramp) since the two ramp systems carry different semantics. All are additive with
declaration defaults, so the loop keeps full ADR 0011/0012 migration discipline. Stage 4's waveform for real files is
extracted up front by `WaveformExtractor` (chunked AVFoundation read →
`AudioMath.mixToMono`/`downsample`, the reduction unit-tested) and stored on the `Song`;
the demo's waveform is still downsampled from its generated buffer (ADR 0011, Slice 2).
The reduction is **transient-resistant energy, percentile-normalised** (512 bars) —
each bar is the median of several short RMS sub-windows, so the envelope tracks the
sustained music and steps over rhythmic spikes (a snare) rather than flat-topping on
loud masters; the bucket count doubles as a stored-format version that re-extracts
pre-ADR-0017 waveforms on open. The detail waveform draws the **whole**
loop/marker library on its **borders** — markers as purple inverted triangles along
the top, loops as **per-loop coloured lines** along the bottom; overlapping/nested
loops **stack into lanes** (pure `LoopLanes` interval packing, unit-tested) so
overlap reads by position. Colour encodes loop **identity** (deterministic palette
slot, pure unit-tested `LoopColors`) with state carried by line weight; the theme is
the blue palette (blue bars anchored on `#2a6796`) on the near-black background. ADR
0023 (supersedes the colour-is-state rule of ADR 0018). A loop may also carry a manual
colour override — a palette `Loop.colorIndex` or a free `Loop.customColorHex` (colour
wheel), chosen in its edit sheet. `LoopColor.color` resolves precedence custom →
palette (pure `LoopColors.resolvedSlot`) → derived, so the waveform/minimap/transport
strip all honour it from one place; a low-contrast custom colour gets an advisory
warning via the pure `ColorContrast` (`HexColor` bridges `Color` ⇄ hex). ADR 0031. New loops are created
**instantly** on confirm — auto-named ("Loop 3", pure `AutoName`), activated, and
**looping immediately** (seek to start + play), no naming sheet (markers keep theirs);
deleting a loop/marker shows an **Undo** toast (ADR 0019). That delete is **deferred**,
not delete-then-restore (ADR 0125): the row's `uid` goes into
`pendingDeleted{Loop,Marker}UIDs`, `WaveformPracticeModel.loops` / `.markers` filter it —
one choke point, so the row leaves the list, the lanes and the minimap together — and
`context.delete` runs only when the window closes (expiry, a superseding delete, or screen
exit). Rebuilding from a snapshot restored a loop's *numbers* while its journal, takes and
routine links stayed gone. (Since ADR 0151 the journal and takes survive the delete outright,
so only the routine links are still at stake — the deferral stands on the same reasoning.)

The two reference panels **multi-select** (ADR 0125): holding a panel header swaps that
header — mode-scoped, so browse keeps its chevron — for a selection bar carrying select-all,
delete, favourite and, in the chevron's old slot, a bulk practice-categories sheet
(`LoopBulkEditSheet`). The selection rules (`PanelSelection`) and the partial edit
(`LoopBulkEdit` / `LoopSelectionSummary`, a three-state `FieldEdit` so "leave unchanged" is
distinct from `focus == nil`) are pure and unit-tested; `PanelSelectionSeam` is the closure
bundle the panels bind to. Selections key on `uid`, never `persistentModelID` (ADR 0090).

The practice screen's state and handlers live in an `@Observable`
`WaveformPracticeModel` (not the view); `WaveformPracticeView` is the thin body
that observes and binds to it (ADR 0007). It holds the model with `@MadeOnce`, which makes it, and its audio
engine, when the screen first draws: `@State` made one for every row of the Library, on every redraw (ADR 0388).
Every screen that owns an engine holds it that way, the metronome's and the tuner's too, and
`audio_engine_made_with_state` in `.swiftlint.yml` keeps it so.
Its cockpit and loops/markers reference
list are extracted as `PracticeCockpit` / `PracticeReference`
(`WaveformPracticeLayout.swift`) so the portrait (stacked) and landscape (full-width
cockpit + a slide-in loops/markers drawer) layouts compose the same pieces, and so do the
iPad's (ADR 0382 D4): a wider stack, and from 900 pt of the player's own width `PracticeColumns`
(its own file), the cockpit beside the loops. There the transport sits straight under the overview,
and markers and snags stand side by side under it (`PracticeMarkersAndSnags`), at least 104 pt tall,
which the waveform gives way to; each is open while it holds something, with a fold of its own, apart
from the list's. In a player under 670 pt tall they stay under the loops, from the player's height and
not from what the cockpit leaves, which swings while the window settles. The panels' wiring to the model
is shared as `PracticeMarkersPanel` / `PracticeSnagsPanel`. The other column is `PracticeSideColumn`: the
loops, and **the song's tab** under them (ADR 0386, below). The pure `SongPlayerLayout` picks among the four from the
window's `WindowLayout` and the player's own size, which the sidebar narrows when it stands beside
it, and sets the waveform's height (`WaveformHeight`): the phone's 140 pt, the rail's leftover
height (48 pt at the least), or about 2.76 : 1 to its width up to 300 pt. But for the rail's, it gives way to 96 pt before
anything else when the player is short. **The stacked player is `SongPlayerStack`** (ADR 0438), and `CockpitRoom` says what the
rows over its loops have room for, from their width, the player's height and its text: how large the text gets, which words are
short, and whether the overview strip is there. `SongPlayerUprightTests` measures it on every iPhone and in an iPad's windows, as
`SongPlayerRailTests` does on its side. The player ignores the keyboard's safe area, since what it shows goes by its height and
nothing on it is typed in. **Only a view that draws a moving playhead may read one**
(ADR 0153): the per-frame dependency on `engine.currentTime` is confined to three leaves in
`WaveformPlayheadViews.swift` — `PlayheadWatcher` (page-mode + the throttled lock-screen push,
drawing nothing), `PlayheadWaveform` and `PlayheadMinimap` — and, on an iPad, the tab's
`SongTabPlayhead` (ADR 0386), while the sorted loops, mapped
markers and `beatGrid` are derived by the cockpit body and passed down. Reading the playhead on
the root body instead put all seven sheet presentations on a 120 Hz rebuild; `beatGrid` is
memoised on a value key (tempo, the 1, time signature, duration) in
`WaveformPracticeModel+Grid.swift` for the same reason. The one **model-side** playhead reader is
the first-song walkthrough's (ADR 0149, ADR 0220 D3): `PracticeAudioEngine.onTick` — a sibling of
`onReachedEnd`, fired once per display frame after `currentTime` moves — hands the playhead to
`WaveformPracticeModel+Walkthrough`, which feeds the pure `StarterTrackScript` and, when a frame
plays through a starter-track marker, pauses and seeks back onto it. It is installed only while that
script runs, cleared in `endPlaybackSession`, and writes nothing observable on a frame unless the
script's stage moved. The beats themselves (`SongWalkthrough`, `Pocket/Core/Help/`) are fed by the
model's existing choke points — `abSpan`'s and `speed`'s observers and `createLoop` — and their
ledger lives in `UserDefaults` (`AppSettings+Walkthrough`), armed by `SongImporter.persist`. On the
starter track the pure `StarterTrackHints` rides beside the script (ADR 0220 D4, step 3): fed by the
same choke points plus `toggleMetronome`, the delete path and Edit loop's `onDismiss`, it decides the
click and backing-track hints, and the walkthrough now ends only when no beat is outstanding **and**
no hint is showing. The **hold tips** (ADR 0244) come after it: six controls report their bounds
through one anchor preference (`.gestureHintTarget`, `Pocket/UI/GestureHintLayer.swift`) only while
their tip is still in play, the panels' scroll view reports its visible frame (`.gestureHintViewport`),
which holds each row to the scroll view round it (an iPad's columns have two: markers and snags under
the transport, the loops beside them), and one `.gestureHintLayer` over the whole screen asks the pure
`GestureHintPolicy` (`Pocket/Core/Help/GestureHint.swift`) which tip, if any, to draw. Drawn there
rather than on the control because a row's overlay is clipped by its scroll view and covered by the
next row. The
retired set and the switch are two `UserDefaults` keys (`AppSettings+GestureHints`); the
one-per-opening latch and the walkthrough-ran flag are the observable `GestureHintOpening`, in
memory. An opening is a launch, or a return after `GestureHintPolicy.openingGap` (the practice log's
30-minute `sittingGap`) in the background, judged from the scene phase `PocketApp` reports. Landscape
is gated to this screen, and to a round of puzzles with *Full screen* on (ADR 0404 D7), by `OrientationGate.swift` (an
`AppDelegate` answering
`supportedInterfaceOrientationsFor` from a mask that a `.landscapeEnabled()` modifier
widens through a counted claim, `OrientationLease`, and narrows when the last claim goes) — ADR
0042, the lease ADR 0226 D4. On an iPad the gate allows all four orientations and stands aside (ADR
0382 D5). The side rail itself follows the window's size, `WindowLayout.short` (as
`SongPlayerLayout.rail`), not `verticalSizeClass`, which an iPad never reports compact (ADR 0382 D2). An iPad's player under
595 pt tall has it as well (ADR 0438). It's
`SongPlayerRail` (ADR 0437), which hands `PracticeCockpit` a `RailRoom`: what there's room for, from the player's size and its
text. With one, the cockpit puts the first song's guide beside the waveform, and keeps the header and the transport outside the
part that can run short. Under 440 pt tall, which is every phone on its side, `PracticeStatusLine` is in the header. An iPad's
short window has the height for that row and can be too narrow for the header: 375 pt. `SongPlayerRailTests` measures it at every
iPhone's size and in an iPad's smallest window, so a row added to the player fails there before it pushes anything off a screen. Each loop has a per-loop **automator**
(speed trainer, ADR 0013): the engine publishes `loopIteration` (loop wraps counted
in *source* frames, so it's stable across rate changes), the view feeds it to
`WaveformPracticeModel.automatorAdvance`, which sets `speed` from the pure
`AutomatorConfig.speed(atLoopIteration:)` (interpolates start→target over N steps, a few
loops each, up *or* down — or level when start = target). The ramp is **finite**: it runs
`AutomatorConfig.totalLoops` passes — the `stepCount + 1` plateaus (start, the steps, and
the target) × `loopsPerStep` — then `automatorAdvance` **pauses, rewinds** the engine to
the loop start, and **disarms** the ramp (ADR 0260), so it can be replayed. **Set ramp** arms the
config and *starts the loop playing* from the top (`startAutomator`), and the sheet **stays up**
while the ramp runs (ADR 0260): `AutomatorSheet` reads the engine's `loopIteration` and
`isPlaying` directly (the engine is `@Observable`) and lights the current plateau from the pure
`AutomatorConfig.progress(atLoopIteration:)`, so it holds no progress state of its own. Its states
are Idle → Running → (Paused) → Finished; **Stop ramp** is `stopAutomator` (disarm + pause), and the
sheet's `onDisappear` always disarms, pausing too only if the sheet started the run. Setting `speed` reuses the existing
speed→engine path; grabbing the slider disables the loop's ramp. Arming a loop is
**command-anchored** (`Loop.armingSpeed` = `commandTempo`, else 100%, ADR 0089): it arms at the
tempo you own the loop at, never the previous loop's rate, so a no-command loop resets to full tempo
(the tempo-bleed fix) — superseding ADR 0040's arm-at-last-practised. A single `didSet` on
`activeLoopID` still persists the *outgoing* loop's `speed` into `Loop.lastPracticedSpeed` on any
leave/switch/exit (the leave record, no longer read to arm). The **same `didSet`** carries the song's
own resume tempo
(`Song.lastPracticedSpeed`, ADR 0044): it holds the invariant "no loop armed ⇒ `speed` is the
song's tempo" — banking the song speed when the first loop arms, restoring it when the last
disarms — so the model opens the full song at its last-practiced tempo without a loop's speed
leaking in. This refines ADR 0029: the session opens clean (no loop armed), but the song and
its loops carry speed memory. A later slice adds a
**clean-before-fast** advance gate — an `.onConfirm` mode that holds each plateau until
the user taps step-up, plus a single-step back-off — because Pocket plays the reference
track but can't sense the user's own accuracy (ADR 0016). Opening a song's audio is **async and
off the main actor** — the engine reads the file header on a detached task (it can
block on large or not-yet-downloaded iCloud files), so the UI stays responsive; the
model exposes `isLoadingAudio` and the view shows a dimming **loading overlay**
(`AudioLoadingOverlay`) that also blocks taps on the half-ready controls until ready.

The transport bar (ADR 0030 / 0041 / 0192) carries a **skip · pause · skip** playback cluster
alongside the A/B and Marker identity dots. Both outer glyphs are **timed skips in either state**;
the armed loop changes their *scope*, not their meaning — pure, unit-tested `TransportSkip` clamps
the target to `bounds(loopRegion:duration:)`, read off the **engine's** region so an unsaved A/B span
counts, falling back to the whole song. That matters because an armed loop plays a pre-rendered
crossfaded buffer (ADR 0008): a skip past its end would be a disarm, not a seek. Loop-to-loop
navigation is the Loops panel's `activate(_:)`, and `TransportNav` is gone with the mapping it
served.
An **active-loop colour strip** (the loop's identity hue via the shared `LoopColor`, the
same slot the waveform/minimap use) makes the looping state unmistakable. A scrub starting
near the screen edge is stopped from popping the screen: the model brackets each waveform
touch (`isScrubbing`) and `SwipeBackGuard` disables the nav stack's interactive pop while a
finger is down (ADR 0030).

**There are no Apple Music tracks.** v1 ships no MusicKit and no media-library
access, so nothing ever enters this pipeline without raw audio; `SongRef.appleMusic`
is a dormant model seam constructed only in tests, and `Info.plist` carries no
`NSAppleMusicUsageDescription`. If a browse path is ever built, such tracks would
skip stages 2–4 (no raw audio) and be browse/metadata only. See
`docs/decisions/0001`.

## Toolkit hub (Features/Toolkit)

The **Toolkit** (`Features/Toolkit/`, ADR 0096) is a top-level **reference** destination — *explore /
keep* — distinct from the exercise editors' *author* job. It is the fourth home card (a `NavigationLink`
onto the home stack, like Practice/Library) in the new `PocketColor.toolkit` accent (indigo/violet then, pink since ADR 0312 D5) (baked
per-appearance `Indigo`/`IndigoCardWash`/`IndigoCircleWash` colour sets, ADR 0062/0081; deleted when ADR 0312 D5 moved the Toolkit to pink), and the free,
deterministic floor the paid AI layer (ADR 0092) will later sit on. `ToolkitView` is a landing list of
sections; **Slice 1** carries the two zero-dependency tenants and is **audio-free by construction** (ADR
0096 D4/D5 — *Hear* has no pitched-tone source yet, ADR 0001):

- **My Chords** (`MyChordsView`) promotes the `SavedChord` library (ADR 0095) from its in-context Add
  menu to a full grid of saved voicings (newest-first `@Query`). A cell pushes `MyChordDetailView` — a
  large `ChordDiagramView` plus **Rename** (`SavedChord.rename(to:)` keeps the queryable `name` column
  and the encoded voicing's own name in step) and **Delete** (pops back). **+** presents the existing
  `CustomChordSheet` in "Save" mode — a new optional `confirmTitle` (default `"Insert"`) reads `"Save"`
  here so confirming *keeps* the shape rather than *inserting* it into a progression; the dedupe reuses
  the pure `SavedChord.isAlreadySaved`. The chord picker's **My chords** group reuses the same library
  inline inside an exercise (ADR 0103); both surfaces read the same `@Query`, so this screen *manages*
  (rename/delete) while the picker *reuses* (tap-to-insert). The old inline `SavedChordsSheet` manager was
  removed with the picker redesign.
- **My Progressions** (`MyProgressionsView`, ADR 0218) is the same split for written progressions:
  a newest-first list of `SavedProgression`s, each row pushing `ProgressionBuilderView` to edit or
  delete, **+** to write one. The *Use a progression* sheet lists the same `@Query` to insert from.
  *Practice as triads* (ADR 0313 D9), on the builder's screen (`PracticeAsTriadsButton`) and a row's
  context menu, makes a `NewExerciseSeed` (pure) and opens `newExerciseFlow(seed:)`: the New exercise
  sheet skips its picker and `ConfigureExerciseForm` opens on Arpeggios, Triads, with the progression
  copied in. Gated by the sheet's own `PlanGated(.newDrill)`.
- **My tabs** (`MyTabsView`, ADR 0235) lists `WrittenTab`s, last changed first; hold or swipe to rename
  or delete. A row opens `WrittenTabView` to read, with **Edit** into `TabWriterView`: a title, a strip
  of the notes with one **+** slot (`TabDraft`, which since ADR 0336 is `NoteRowDraft<TabContent>`, the
  slot rules Draw your own shares), *Bar line* and *Section* (`TabSectionNamer`), the shared
  `NeckNoteEditor` in the `.writing` voice with `neckAccent` set to the Toolkit's colour, ↶ ↷ for the visit
  (`EditHistory<TabStep>`), and the tab drawn a section at a time (`PieceDrawing(notes:)`). Silent, and
  never typed or imported. Since **ADR 0341** D9 a tab can have a time signature: the **Rhythm** row
  opens `TabRhythmSheet`, which sets `TabContent.meter` (a `TabMeter`: beats, 4 or 8, and where the first
  note falls, for a pickup, all in twelfths of a quarter). With one, `TabContent.lengths` and `ties` are
  edited as Draw your own's are (both contents are `RhythmicRowContent`, whose rules live once in
  `NoteRowDraft+Rhythm`); *Length* is `NoteLengthControl`, *Rest* and *Tie* replace *Bar line*, and
  `shownBars` comes from the lengths (`DrillRowRhythm`, given the pickup and the meter's beat groups), the
  bars placed by hand kept for *None*. The strip lays `DrillRowRhythmMarks` over its chips, and
  `PieceDrawing` hands a piece with rhythm to `TabStaffView`, which draws the marks `PieceStaff.staff` lays
  out (`PieceStaff+Rhythm`: lines, beams, ties and text, whole bars per row, each note centred where it
  falls). Both lay their rows in `TabRows`, which makes them as they scroll into view on the two screens that are only a
  tab: a written tab's page and the preview of one you're sent (ADR 0394). Since **ADR 0342** the neck is drawn in two pieces (`.neck`, then `.marks` behind a *Techniques*
  row, `EditorDisclosureHeader`), and it writes the tab only in `done()` (`saveOrLog`, `saveFailedAlert`):
  a save as you wrote redrew My tabs under the writer, which decodes every tab, and the writer with it. A new
  tab is made on *Done* if it has a note or a title; `hasUnkeptWork` compares against `opened`, and while it
  holds, `leaveWarningBack` (`Pocket/UI/LeaveWarning.swift`) swaps the system Back for one that asks
  *Leave without saving?*. My tabs saves a delete as it happens.
- **References** (`ReferencesLibraryView`, ADR 0264) is every `ReferenceLink` in the store, read by one
  unfiltered `@Query` and grouped by the pure `ReferenceLibrary` (`Core/Models/ReferenceLibrary.swift`):
  rows sharing a normalised `urlString` are **one source** (D3), as are rows naming one stored file
  (`ReferenceLink.sourceKey`); a row with neither stands alone. Sources split into *Not filed* (no row has an owner) and *Everything*, newest first by
  their newest row; search, the Toolkit row's value, the toast's *stay in References* line and the
  delete dialog's words are functions there too. **＋** reuses `.referenceLinkEditing` and
  `.referenceAttachments` with a `KeepForLater` owner, whose empty `references` makes a new row's
  `order` 0 and lifts the per-owner file cap. `ReferenceSourceView` is opened by a **row's uid**, not the
  link, so an edit that changes the address doesn't lose the screen; its Edit writes the name and link
  to every row of the source and the note to one. Writes go through `ReferenceLinkStore`: `remove`
  (D11, an owner section's hold and swipe: `ReferenceRemoval` decides *unfile* or *delete this use*, and
  a row the context never saved goes outright, which is the routine editor's Cancel/Save contract) and
  `delete(_:in:)` (D5, every row of a source and its files). The per-owner `delete(_:from:in:)` is gone.
  D6's line is pure in `ReferenceAttachRules` over `PlanStanding` (never bought, lapsed, on the plan).
  **Filing (slice 3, D5).** A source's screen offers *Attach to…* and *Start an exercise from this*.
  What either does to the rows is the pure `ReferenceFiling` (`Core/Models/ReferenceLink+Filing.swift`):
  a row kept for later **moves** (with its note), and anything filed is **copied** with no note, so the
  source is used in one more place. A file's copy is a new row naming the **same file** on disk, so
  nothing is stored twice; `ReferenceLinkStore`'s deletes take a file's bytes only with the last row
  naming it, and Remove drops one use of a file filed elsewhere as it does a link's. `ReferenceLinkStore.attach` performs it through the owner protocol's `hold(_:)` and the
  same read-the-order-first rule as `add`. The picker is `ReferenceAttachSheet`, a store-side shell
  (`@Query` of the four owners, saved routines only) over **`ReferencePlaceList`**, which takes values
  only: `ReferenceDestination` (a kind-prefixed key, a song by its `sourceID`, a name, a parent, and a
  loop dated by its song) and `ReferenceDestinationPicker`'s rules (D6's hidden and locked kinds, *already
  here* and a file's full places, *Recent*, *Show everything* by kind, search). It is the shape slice 4's
  extension will be handed from its snapshot. *Start an exercise from this* is `newExerciseFlow(…,
  startingFrom:)`: the row's uid rides on `NewExercisePlan.startedFromReference`, and `finalise(in:)`,
  the one insert path (ADR 0128), attaches the source after the insert, read fresh from the store. The
  sheet's own plan gate is the free player's wall.
  **Save to Red Moon (slice 4, D8–D10)** is a second target, `PocketShare`, a share extension embedded
  in the app. It never opens the store. The two meet in an App Group folder (`ShareContainer`,
  `group.click.decooperations.pocket/References/`), which holds two things:
  - `owners.json`, a `ShareOwnerSnapshot` the app writes: every place as a `ReferenceDestination`, the
    places full of files, the `PlanStanding` and the appearance. Names and kinds only (0183 D1).
  - `Inbox/<uuid>/`, one folder per save the extension writes (`ShareInbox`): the shared file's bytes
    first, then `item.json` last, so a folder without one is a save that never finished.

  `ShareInboxHost`, a root modifier like `practiceReceiveHost`, drains the inbox on `.active`, then
  writes the snapshot. It writes the snapshot again on `.background` (another app's share sheet is only
  reachable with Red Moon in the background, so that write holds every edit), and when the standing or
  the appearance changes. It writes nothing until StoreKit has answered. `ShareInboxDrain` files each
  save through `ReferenceLinkStore`, so 0167's rules (http/https, the downscale, 25 MB, five files) apply
  in the app and not in the extension's tighter memory. `ShareInboxPlan` (pure) decides again against
  the store: a place gone, full, or out of D6's reach sends the save to *Not filed*. The save's id
  becomes the reference's `uid` (`addAttachment(…, uid:)`), so a drain that stops between the store's
  save and clearing the inbox never files twice. In the extension, `SharedItemLoader` loads the best
  attachment, ranked by `SharedContent.Offer` (web link, picture, PDF, Markdown, plain text), with
  `@Sendable` completion handlers. It copies a file out before the handler returns, and finds D12's
  first web link with `NSDataDetector`. `SaveToRedMoonView` draws `ReferencePlaceSections` in its
  *held* mode (`ReferencePlacePicking.held`: a radio, saved on *Save*) under its own search field and a
  *Keep for later* row. The extension compiles a named list of the app's files (`project.yml`: the
  sharing types, D6's and the picker's rules, `ReferenceURL`, `ReferenceAttachmentStore`, the place
  list, the tokens, `Colors.xcassets`) and nothing that touches SwiftData. Its activation rule is a
  predicate naming exactly 0167's kinds, one item, at most one picture or PDF. `ShareActivationRuleTests`
  evaluates the rule read out of the built appex.

The rows come from `ToolkitSection`, pushed through `ToolkitDestination`, which sets the Toolkit's tint
itself. The Home tile beside Toolkit opened the section the player picked (ADR 0235 D6) until it became
Quizzes (ADR 0378 D7); `AppSettings.Key.homeTool` stays declared and unread.
- **What the words are set in (`TextFace`, ADR 0440 D5).** One observed object holds two things: *Plain font* from Settings and iOS's
  Bold Text. `Font.futura` asks it each time a view's body runs, so SwiftUI draws again whatever asked when either changes, and no
  caller takes part. `textFaceHost()` at the root passes both on, and `TextFaces.use` tells UIKit's navigation bars and segmented
  controls, which have to be told. The widgets and the share sheet run in processes of their own: the app writes the choice into the
  two files they already read, `widgets.json` and the share's owner snapshot, and each sets its own `TextFace` before it draws. A font
  kept in a `static let` or in `@State` stays as it was when the setting changes.
- **Whether a word fits (`WholeWords` and `EvenRow`, `Pocket/UI/WholeWords.swift`, ADR 0440 D7).** SwiftUI breaks a word that's wider than
  its column and says nothing of it, so neither `ViewThatFits` nor a layout can tell. Asked how wide it would like to be, `WholeWords`
  says its longest word, and `EvenRow`, whose columns are all one width, what its widest needs for every one of them. Inside a
  `ViewThatFits(in: .horizontal)`, a row made of them gives way to a column at the size where a word would break, on that screen and in
  that font. Home's tiles, its three numbers and *Start today's session* use them.
- **`Section` and `LabeledContent`** are the app's own, by SwiftUI's names (`Pocket/UI/`, ADR 0440 D6): iOS draws a form's titles, notes
  and values in its own grey, which is too faint in light mode, and no style reaches only those. A list gets them without asking.
- **Widgets (`Pocket/Widgets/`, `Pocket/Core/Widgets/`, `Pocket/UI/Widgets/`, ADR 0396).** A third target,
  `PocketWidgets`, embedded like `PocketShare`. The store doesn't move and the extension links no SwiftData: `WidgetHost`
  writes `WidgetSnapshot` to `Widgets/widgets.json` in the App Group when the app goes to the background, and asks
  WidgetKit to draw again only when it says something new. Timelines hold one entry per midnight for a week, because the
  day is the only thing that moves without the app. The reminder's (ADR 0406) also has one as each reminder goes off and one an
  hour later: the file holds the days and times, and `WidgetSnapshot.Reminders` works out which is showing, through
  `PracticeReminderPlan`, which both targets compile. The puzzle's (ADR 0407) reads two files of its own. `puzzles.json`
  (`WidgetPuzzles`) is a deck of ready-made questions for each puzzle, which `WidgetHost` replaces only when `refreshed` says a
  deck is out of date. `puzzle-answers.json` (`PuzzleAnswers`) is written by the widget's own buttons, which run in the
  extension with the app closed. Going the other way, a widget's `widgetURL` arrives at
  `PracticeReceiveHost`'s `onOpenURL` and a Control Center button's intent runs in the app; both leave a `WidgetDoor` in
  `WidgetDoors`, and `HomeView+Widgets` opens it through `RootNavigation.leaveFromOutside`, once `answer(to:)` has said
  what the tap comes to with the app as it stands. On a phone the Metronome is a cover, so it waits until nothing else is
  presented (`onceHomeIsClear`). Practice, for a reminder's widget with none set, goes by Home as well, because writing the path
  the stack already has leaves a cover of the hub's own standing (`isClear(at:)` says when there's nothing to do).
- **The click with no screen (`LoneClick`, ADR 0405).** The Metronome widget's toggle and its Control Center switch run an
  `AudioPlaybackIntent`, which iOS performs in the app's process, launching it in the background if it has to. The intents are
  compiled into both targets and only call `ClickSwitch.flip`, which `PocketApp.init` connects to `LoneClick.shared`: the newest
  open Metronome's engine while there is one (`opened` / `closed`, from `MetronomeView`), and otherwise an engine of its own,
  started from `LastPlayedClick`. `MetronomeView` takes that engine over when it opens (`handOver`, inside its `@MadeOnce`), so
  the beat carries on. `NowPlayingController.givesWay` ends it when another producer plays, and `AudioPlumbing.ensureRecordSession`
  when something is about to listen, which is the one way a take and the tuner open the microphone. Both leave the audio session on
  (`stop(leavingSession:)`), because a take's player holds no claim on it. While it plays, the hub puts what is only opened beneath
  it (`NowPlayingClaims.claim(_:beneath:)`), and before it starts it calls `NowPlayingHub.pauseAll()`, as everything that plays over
  other screens does. `StandaloneMetronomeEngine.onTransport` fires as the transport or a ramp's tempo changes, with the app in the
  background too, where a view's `onChange` may wait, and each change is written to the widgets' file with the two buttons drawn
  again. A pause ends it, leaving a claim on the lock screen whose ▶ starts another.
- **Home and that click (`ComesToTheFront`, ADR 0405 D5).** Launched for a press, the app gets its scene too, in the background,
  and Home appears before the intent runs: `maybeOfferProfileMoment` holds its invitation and its App Store question back until
  `comeToTheFront`. As the app is left Home notes whether it was all there was (`RootNavigation.wasLeftAtHome`), and from then on
  `meetTheClick` opens the Metronome whenever Home `isQuiet` with a click going: as the app comes forward, as a page or a cover
  closes, and once a file that arrived has been read (`isReading`), had its turn (`isWaiting`) and been answered (`isReceiving`).
- **Glossary** (`GlossaryView`) is a searchable, area-grouped static terms sheet over the pure
  `GlossaryTerm` catalog (`GlossaryTerm.all`). Filtering is the pure `matches(_:)`/`matching(_:)` (case-
  and diacritic-insensitive over term **and** definition), unit-tested. Definitions state objective
  identity only — a glossary informs, never grades (ADR 0070).

**Tuner** (`TunerView`, `TunerFace` + `TunerGaugeView`, ADR 0115) is a free, live-mic tuner — the Toolkit's first
audio-*input* tenant (Slice 1's two were audio-free). `TunerEngine` (`Core/Audio`) is the app's **first
live `installTap`** on the mic (the recording path writes to a file and never taps live PCM): it
accumulates a rolling window, runs the pure autocorrelation `PitchDetector` (McLeod NSDF, octave-safe)
off the audio thread, maps the frequency to the nearest note (`TunerReading`, spelled via the shared
`GuitarScale.noteName`) against a curated `Instrument`/`Tuning` catalog (guitar + bass), and publishes a
lightly-smoothed reading (`TunerSmoother` — eases cents, snaps on note change, rides out dropouts). The
view shows the note, an arc-needle cents gauge, the nearest standard-tuning string, and a `ToneEngine`
**Hear** reference tone; it starts on appear (after mic permission) and stops on disappear / when the
scene leaves `.active`, so the mic is never held open. It reports pitch, never grades (ADR 0070).
`TunerView` owns the engines and the permission. `TunerFace` draws the page from plain values, so a test
can draw it with a note no simulator can hear, and what it says over the note is the pure `TunerStatus`.
Instrument / tuning / chromatic-mode / reference-pitch settings land in Slice 4 (Tune Settings sheet).

**ADR 0195 gives the tuner a second home, inside the routine player** — a `Tune up first?` question
before block 1 (whose `Tune up` answer leads to the full tuner screen) and an ungated `tuningfork`
button on the rest and Done screens. The question is a screen of the app's own (D7), not a system
alert: an alert has no font or colour hook, so it was the only thing in the routine flow not set in
Futura, and it needed a full-height backdrop to sit over anyway. It is deliberately *not* the
`ArtistNamePromptSheet` ceremony — that is earned by happening once ever, and this asks at the top of
every routine. The placement is an *audio session*
decision, not a UI one: a block renders under `.playback`, a tuner needs `.playAndRecord`, and flipping
the category under a live `AVAudioEngine` risks both a configuration-change stall and — where the block
was authored to capture a take (ADR 0179) — the take deletion `AudioPlumbing.ensurePlaybackSession`
exists to document. Every placement is therefore a screen the *player* owns, on which the block's run
screen has already been torn down, so its engine is stopped and its take finalised before the tuner is
built. `TunerEngine` also stops restoring `.playback` unconditionally: it now remembers whether it was
the thing that flipped the category, so a future call site with a take armed underneath cannot reach the
same trap. Tuning **during** a block is declined; the honest answer is a `Tune up` block type.

**The app's root is `RootView`, and it has one navigation stack at every size** (ADR 0382 D3). Home owns
the `NavigationStack`. `RootNavigation` (`App/`) holds its path, a list of `HomePlace`s, which Home's
tiles and the iPad's sidebar rows both write. `RootShell` draws the sidebar beside that stack in a window
of 1000 pt or more, over it from 700, and not at all on a phone. It never rebuilds the stack, so a song
keeps playing while its window is resized (`RootShellTests`). Three rules for anything that navigates
from Home, each found by experiment on iOS 18.5 and 26.5:

- Writing a **different** path removes everything above it, including screens pushed off the path
  (`isPresented` destinations and `NavigationLink { }` views), and resets their flags.
- Writing the **same** path does nothing, so the marked row's *go back to your screen* is a UIKit
  `popToViewController` on the stack `EnclosingStack` reports.
- Raising one of Home's `isPresented` destinations clears the path by itself. **Never empty the path and
  raise one in the same step**: it leaves a blank screen.

A screen says what the root has to know about it:

- `.takesSidebarRoom()`: hide the sidebar while I'm open (the song player, a run, a loop's mode). Nothing on a
  phone, or in a sheet or a cover.
- `.holdsUnsavedWork(…)`: ask before you leave me. `leaveWarningBack` says it for the pushed editors that use it,
  and `.sheetHoldsWork(…)` for the sheets that keep their work on *Save* (ADR 0343 D1), outside the sheet's own
  stack. The sheet's swipe holds for a page inside it too, so a sheet with nothing of its own to lose says
  `sheetHoldsWork()` when its pages might have (ADR 0400 D1). A sheet's hold over a routine's block also makes the
  routine wait for the sheet to close (`RootNavigation.isWorking(over:)`, D4). The words in a
  `JournalNoteComposer` are the screen's, which asks about them, or keeps them where a routine's block ends by
  itself (`.keepsNote`, D3).
  A sidebar row asks from the row. A tapped reminder has no button, so `RootNavigation.leaveFromOutside`
  asks over whatever is on top (`LeaveAlert`, ADR 0387), on a phone too, and then closes the root's own covers.
- `.asksBeforeLeaving(…)`: the same, in other words, or in none. The routine player asks while a session is in
  progress, and says which routine it is for as long as it's up, since that routine's own reminder has nothing to
  open.

**The Metronome is a place in that path where there's a sidebar, and a full-screen cover where there isn't**
(`RootNavigation.openMetronome`, ADR 0382 D3). Either way the click stops when the screen goes, through its own
`onDisappear`.

A bar the app draws itself takes `.clearOfWindowControls()`: the sidebar's header and the song player's,
which hides the navigation bar. In an iPad's window, iPadOS 26 draws its close, minimise and full-screen
buttons in the leading corner. A navigation bar moves for them by itself; without this, the song's Back
sat under them and couldn't be tapped (ADR 0382 D1).

A song opens through `navigationDestination(opening:)` (`UI/OpeningDestination.swift`), which gives the
screen the song's identity. The sidebar's **+** works with a song already open, and without that SwiftUI
kept the first song's player up.

The home destinations (Practice / Metronome · Song library / Journal · Toolkit — and the Red Moon
Oracle, **drawn but hidden** since ADR 0211 closed its door)
share one presentational `HomeTile` component — a glyph in a washed circle over a centred title, on a
washed card, two to a row inside the `HomeSection` each belongs to (ADR 0197). Each tile takes its name,
glyph and `PocketColor` hue trio from `HomeDoor`, which the iPad's sidebar rows read too, keeping the
owning link/button and the **accessibility label** in `HomeView+Map`. That file is the whole map: it replaced `HomeNavCard`'s full-width strip, whose
subtitle and chevron went with it, and it gathered the six from the three files SwiftLint's 400-line
cap had scattered them across. The labels did not change with the layout — they are ADR 0102 §1's
UI-test contract and six shoot classes read them — so the description a strip showed is now spoken
rather than drawn. One exception carries a caption: the `Song library` tile, while the library is
empty, because that line was Home's only word about adding a first song.

## Persistence

- **The store lives in the app's own Application Support, pinned** (`Core/Storage/PocketStore.swift`).
  `PocketStore.configuration` is `ModelConfiguration(groupContainer: .none, cloudKitDatabase: .none)`, and
  `PocketApp` runs on `PocketStore.container()`. Since ADR 0264 the app holds an App Group entitlement,
  and SwiftData's default `.automatic` puts the store in the first group the app is entitled to. On the
  simulator, the first launch with the group **copied the whole store into the group container and ran
  from the copy**, which is the move 0264 and 0186 D9 refused. In-memory tests can't see that, and
  neither can CI's unsigned build, which has no group. `PocketStoreTests` pins the URL, and it bites on
  a local, signed-to-run simulator. The App Group itself holds only the share extension's snapshot and
  inbox (Toolkit hub, above).
- **Every save goes through `ModelContext.saveOrLog()`** (`Core/Storage/ModelContext+SaveOrLog.swift`,
  ADR 0318), which logs a failure (file and line, the error's domain and code; category `store`) and
  returns whether the save worked. `.swiftlint.yml`'s `save_error_discarded` bans `try? ….save()`. Where
  the player has just asked for something to be kept, the caller reads the result: the screen stays as
  it was and `saveFailedAlert` (`UI/SaveFailedAlert.swift`) says *Couldn’t save*, with *Try again*
  repeating the save and never the edit. What the player makes, changes or deletes is saved as it happens
  and not left to autosave (0318 D9), and a delete comes off its parent first (`docs/swiftdata-gotchas.md`).
  Before it saves, `saveOrLog()` clears the copies SwiftData keeps of rows that an earlier save couldn't write,
  which this one would write as well (0318 D10). `clearRowsWhenAutosaveFails()`, from `PocketApp`, does it for
  autosave.
  A take is `RecordingController.unsavedTake` until its save
  works (`reportsUnsavedTake` beside `endsTakeOnInterruption`). A restore whose save fails rolls back
  and writes no file (0188 D7). `-failSaveIn <file>` fails one save in a Debug `-uiTesting` build
  (`SaveFailureDrill`), for `SaveFailedUITests`.
- **SwiftData `@Model` domain** (`Core/Models/`): `Song` is the aggregate root, with
  cascade relationships to its `Loop`s and `Marker`s. The practice screen binds to a
  persisted `Song` via the `ModelContext`; loops/markers persist across launches. ADR 0011.
  **`SavedChord`** (ADR 0095) is a standalone, relationship-free library entry — a user-saved custom
  voicing stored as an encoded `Data` blob (`voicingData`, decoded via `voicing`) plus a primitive
  `name` column for sorting, deliberately not a stored `ChordVoicing`/enum attribute (the payload-as-blob
  pattern that dodges the migration footgun). Adding it is an additive schema change (new table; nothing
  existing migrates). Surfaced as the **My chords** group in the chord picker's Insert grid (ADR 0103,
  tap-to-insert); saved from the placer's **Save to My chords**; and **managed** on the Toolkit hub's
  `MyChordsView` (grid + rename/delete, ADR 0096 — see above).
- **`SavedProgression`** (ADR 0218 D10) is `SavedChord`'s pattern applied to a progression the player
  writes: `uid`, `name`, `createdAt` and `stepsData` — a `SavedProgressionPayload` blob (`version`,
  `[ProgressionStep]`, the `tonic` it was written in) decoded tolerantly, so a missing key or a quality
  this build doesn't know degrades rather than failing. A new entity with declaration-defaulted
  attributes, so registering it is additive (ADR 0189's D1–D3 don't engage). No relationships: a drill
  filled from one holds **copies** of its chords, so editing or deleting the progression never touches
  a drill. Written in `ProgressionBuilderView` over the pure `ProgressionDraft` (whose `setTonic`
  re-expresses steps from the new tonic — the key is corrected, never transposed), inserted from the
  *Use a progression* sheet's **Your progressions**, and managed in the Toolkit's `MyProgressionsView`.
- **`WrittenTab`** (ADR 0235 D8) is the same pattern for a tab the player writes on the neck: `uid`,
  `title`, `createdAt`, `changedAt` and `tabData`, a `WrittenTabPayload` blob (`version`, the labels, the
  bar lines, the sections, the open strings and the tuning's name; since ADR 0341 optional `lengths`,
  written only when a note isn't an eighth, `ties` as the tied notes' positions, and `meter`, each read
  with `try?`: lengths that don't fit the notes read as eighths, ties out of range are dropped, and a
  meter is held to `TabMeter`'s own rules). Each label
  decodes through a lenient wrapper, so a kind this build doesn't know is an unnamed note rather than a lost tab. Declaration
  defaults and no stored enum, so registering it is additive. No relationships and no Journal line: My
  tabs is its only home.
- **Folders** (ADR 0210, S1) group exercises and routines, and are modelled on **S3 key prefixes,
  not buckets**: membership is a flat `folders: [String]` of canonical paths on each item
  (`"Technique/Alternate picking"`), `/` is just a character, and the hierarchy is **derived**. Both
  fields are declaration-defaulted primitive arrays, so the migration is exempt (CoreData 134110) and
  ADR 0189's D1–D4 do not apply. **Not a `@Relationship`**, and the model file says so in as many
  words: the flat array is what buys multi-membership — one drill in two folders, which for a teacher
  is the normal case — and what avoids every reparenting and cascade decision this project has
  already paid for twice (ADR 0151). One namespace serves both libraries, so `Beginner` is one
  folder seen from two sides.
  **`PracticeFolder`** is the one new table: a zero-byte **marker** row (`path`, `dateAdded`)
  recording that a folder *exists* while empty — a teacher builds *Grade 1…4* before filling them —
  and never who is in it, because a second source of truth about membership would be invisible in
  both the first time they disagreed. The browsable folder list is the **union** of marker paths and
  paths derived from members, ancestors included, so a library restored from an archive written
  before markers still browses correctly.
  All the arithmetic is in **`FolderPath`** — pure, SwiftUI- and SwiftData-free, beside `Labels` and
  delegating to it **per segment** so the app keeps one normaliser (ADR 0034). Two of its rules are
  where the real bugs live and both are pinned by tests named for them: `isUnder` compares **segment
  arrays**, never `hasPrefix`, or `"Beginner"` silently swallows `"Beginners/Warm-ups"`; and case
  folding is **positional**, so `Grade 1/Picking` cannot rename `Grade 2/picking`. `children(of:in:)`
  is S3's `CommonPrefixes` verbatim. **`PracticeFolderStore`** is the only writer that spans models:
  rename and delete are one pass over exercises, routines *and* markers, because a rename is a
  copy-then-delete (S3 cannot rename a prefix either — there is nothing to rename), and three holders
  edited separately are three chances to disagree about what a folder is called. Deleting a folder
  **never deletes an item**.
  `Exercise.tags` is **untouched**, and that is a reversal worth reading (D7). 0210's first cut
  retired it and backfilled every tag into a top-level folder at launch; on a device that produced
  **ten one-drill folders** from the seeded presets' keyword tags — a tag list rendered as folders,
  in a vocabulary the player never chose — so the backfill was deleted, the ⓘ sheet's tag chips went
  back where they were, and a library now starts with **no folders at all**, offering a
  `FolderInviteRow` (modelled on the empty song library's offer to import) until somebody makes one.
  A folder exists because it was asked for; nothing derives one.
- **`CustomSkill`** (ADR 0216 D7, slice 2) is a skill the player names — `uid`, `name`, `info` (the
  text behind its ⓘ), `dateAdded`, **no relationships**. Goals, drills and loops reference it as the
  string id `custom:<uid>` inside the `skillIDs` they already carry (`Exercise.skillIDs` and
  `Loop.skillIDs` are slice 2's two declaration-defaulted `[String]` fields), so renaming one changes
  one row and no references. Names are unique case-insensitively through `Labels.canonical`.
  **`CustomSkillStore`** is its one cross-model writer, as `PracticeFolderStore` is for folders:
  delete strips the id from every goal, long-term goal, drill and loop in the same save, and a drill
  left with an empty list goes back to its type's skills. `SkillVocabulary` is the read side — every
  row renders a skill through it, so a raw `custom:` id never reaches the screen.
- **`PracticeRun`** (ADR 0117, Slice 1) is the **practice log** — the app's only record of *when* you
  practised, and the substrate every time-windowed stat needs. Append-only, **one row per completed
  unit-run** rather than per practice sit: a routine of six exercises at six tempos writes six rows, and
  *sittings are recovered by grouping rows on time* (`PracticeLog.sittings`), which is what keeps the
  per-exercise tempo trajectory derivable. Going the other way — per-sit rows migrated to per-unit later —
  would cost testers their history, which is why the schema lands before the first external cohort.
  Additive new table; nothing existing migrates. It follows the two documented SwiftData rules head-on:
  `kind` is a raw `String` with a computed accessor (a stored custom enum passes in-memory tests and traps
  on device migration), and what was practised is held as **loose id copies** (`unitUID`, `routineUID`),
  never a relationship — deleting an exercise must not delete the minutes spent on it, the deliberate
  opposite of the inventory counts in `PracticeStats`, which can go down. Tempo is logged as a **fact, not
  a grade** (ADR 0070): `tempoBPM` for exercises, `tempoPercent` for loops (percent-of-original, ADR 0082),
  and `notesPerBeat` beside it because a BPM without its rhythm is only half a fact (ADR 0121).
  **ADR 0241** adds two optional `String`s, both additive and migration-exempt (no default): `songSourceID`
  — the song a play-along or loop-based run came from, by `Song.sourceID`, the key the archive already
  uses, so `Song` still has no `uid` — and `unitLabel`, the name the unit was shown under when the run
  ended. The Practice log names a live unit by its current name; the label is only the fallback for one
  that has been deleted. Rows from before 0241 carry neither and can't be backfilled.
  Writes go through one path, `PracticeLogWriter`, called from each run screen's **natural-completion
  hook** — one seam that serves a standalone run *and* a routine block, since a block is the same run
  screen with a `RoutineRunContext`. That is deliberately not the Done screen: writing there would lose
  every run where auto-advance skips it, where the block is ear-training (no Done gate at all), or where
  the player backs out. All four practice surfaces write: exercise and loop ramps on
  `engine.onRampFinished` / `model.onFinished`, an ear-training block on its **Done** (which *is* its
  completion — an ear block has no ramp, ADR 0104), and a song play-along when the track ends. A run
  **stopped by hand** logs nothing — the log records completed runs, and an aborted one has no honest
  length to claim; a *looping* play-along and standalone `EarTrainingSheet` stay unlogged under the same
  rule, being open-ended — as does the standalone `ImproviseSheet`, which inherits that open question
  along with the shape (ADR 0135 B3b's logged run is the *routine block*, which Slice 2 builds).
  **The Metronome screen is the exception (ADR 0242):** it has no course to complete, so a hand-stop
  — **■**, or leaving the screen — *is* its end, and its honest length is the engine's session clock,
  the time the click sounded with pauses left out. It logs `.metronome`, with a 30-second floor for that
  kind alone (`PracticeLogWriter.minimumSeconds(for:)`) so a tempo check doesn't mark a day. There is deliberately **no `recording` kind** despite ADR 0117 listing one: a
  take is always captured during an exercise or loop run that already logs, so a second row would
  double-count the same minutes.
  Read today by `ExerciseDetailSheet`, which queries the whole log and filters in memory (a `#Predicate`
  on the optional `unitUID` is the documented way to starve the main thread) and hands values to
  `TempoTrajectory`. The Practice log screen is Slice 2.
  **`routineUID` gained its first reader in ADR 0173** — the routine detail screen's length-and-history
  section, via the pure `PracticeLog.routineHistory`. It is the point at which the per-unit schema above
  pays for itself in the direction it was justified: because the rows are per *block*, a routine's own
  history has to **recover sittings** from them through `PracticeLog.sittings` rather than count rows,
  or a six-block routine run once on a Tuesday reports as six separate practices. Same recovery every
  other session-level statistic performs, so the routine screen and the Practice log cannot disagree about what
  one sit is. No schema change: `SessionRecord.routineUID` was already carried through.
  **The log is also the planner's time axis** (ADR 0137). `PracticeLog.lastPracticedByUnit` groups the
  rows by `unitUID` and takes the latest `startedAt`; `PracticePlanner.library` fills
  `PlannerLoop.lastPracticed` from that map instead of the `nil` it used to hard-code. `Loop` has no
  stored `lastPracticed`, so before this every loop projected as never-practised and `DueScore`'s time
  term sat pinned at 1.0 — a loop played this morning ranked level with one untouched for a year. No
  new field and no migration, so it is **retroactive**: existing rows start contributing immediately.
  The mode is deliberately not distinguished — an `.earLoop` row is the loop's recency for trainer
  ranking too, because the question is *when did you last work on this material*. **Exercises and songs
  keep their stored value**: theirs means "a run started", the log's means "a run completed", and moving
  them is a live ranking change owed its own decision. This makes the write path above a *ranking*
  concern as well as a stats one — a seam that silently failed to log would leave its unit max-due
  forever — which is why all three seams were verified against the on-device store before it shipped.
- **Reading the span history back** (ADR 0201) happens in `LoopEditSheet`, not the cockpit — a
  *How it got here* section under *Range*, absent until there is a history. The practice screen has
  no room to give: the status line holds Loop controls / Follow / Grid, the transport is full, and
  ADR 0200 took the one transient slot. The sheet is already reachable by the 0.4s hold every loop
  row has carried for a year, so the history costs the screen nothing. It shows the **three** most
  recent rows with *Show all N changes* beyond that (ADR 0202 D5) — the list has no end, and an
  unbounded one pushes *Delete* and everything else in the sheet a scroll away. **Widen back stays
  outside the fold**: it is the only thing in the section anyone acts on.

  `SpanHistory.widenTarget` walks the history **newest first** and offers the first genuinely wider
  span — a loop narrowed in three steps widens back to yesterday's size, not to the whole lick it
  started as, because isolating is a ladder and you come back down it a rung at a time. Same-width
  entries are skipped, which quietly handles `.moved`. `startWidenEdit` lands the result as an
  **A/B span** (ADR 0041), never a write: putting a loop back is where you find out whether the
  narrowing stuck, and that is a thing to hear. Save commits through `saveABSpan`, recorded by
  ADR 0199 with no second write site.

  The **return pill** that 0201 D4 and 0202 D4 put beside the speed readout was **removed by
  ADR 0245**. At phone width it truncated its own number and narrowed the slider, and `Reset`, the
  presets and numeric entry already cover the way back. One lesson outlives it. A rule fed by a
  **continuous** slider has to compare against where the gesture started, captured on the grab, and
  not against the previous write. Each frame of a drag is a tiny step, so no single frame ever
  crosses a threshold. `speedIsUserDriven` survives because the first-song walkthrough's speed beat
  (ADR 0149) reads it. That way the speed the app sets when a loop arms (ADR 0089) does not count as
  the player trying the speed.
- **`Snag`** (ADR 0200) is *a place it went wrong* — `markedAt`, `seconds`, the `speed` in force,
  and `loopUID`. Cascade-owned by its `Song`, like `Marker` and for the same reason rather than by
  copying it: both are points on that song's timeline, and a point on a song that no longer exists
  is a fact about nothing. The loop is a **loose id copy, never a relationship** — the
  `PracticeRun.unitUID` shape (ADR 0117) — because deleting a loop must not delete the record of
  what happened while you played it, and it is never filtered in a `#Predicate` (the
  optional-relationship freeze), so a bare `UUID?` is honest about how it is read.

  Since ADR 0234 D7 a snag can also be made on a note while naming, by holding its chip. It's the same
  model, with `markedWhileNaming: Bool?` (additive, Optional, a plain Bool rather than an enum) set, so
  a stuck note can be told from a stumble. Nothing reads it yet; the Oracle's context builder still
  sends every snag in a span (0204 D1). `SnagOnPiece` puts any snag on the nearest tap within a second,
  and `Loop.snagsOnPiece` gives a piece its snags in order. A snag's optional line is an ordinary 👂
  Ear `JournalEntry` on the loop, tied by `JournalEntry.snagUID: UUID?`, a loose copy like `loopUID`.
  Deleting the snag leaves the line as a plain note. `SongMapInput`'s `handTagged` ignores a line tied
  to a snag, and `JournalOwnerRoute.naming` opens *Name the notes* at its note. The archive carries both
  fields as Optionals (`SnagRecord`, `JournalEntryRecord`).

  What separates it from `Marker` is cost and scope, and that difference *is* the feature: a marker
  is a named landmark you stop to write, a snag is anonymous and costs one tap, which is the only
  price payable while playing.

  **It is not an Oracle pipe.** 0200 shipped it with a consumer in the same slice, `SnagCluster`,
  which turned marks into a proposed tighter loop that `tightenToSnags` lifted into an A/B span.
  **ADR 0249 took that offer out** (2026-10-03): it arrived the moment a snag was marked, took over the
  status line, and proposed a loop length in seconds while the player was busy playing. By then a mark
  already paid its way without it — the panel, the count on the loop's row (0206), *Snags on this
  piece* and the export — so `SnagCluster`, `SnagTightenBar` and the status line's flag were deleted.

  **ADR 0202** answers the two things 0200 shipped without.

  A snag could be *made* and never *unmade*: there was no row, no list and no delete anywhere in the
  app, only a tick on the canvas. `SnagsPanel` gives them one home — a `CollapsiblePanel` after
  Markers, folded by default, rows ordered **by position in the song** (a map of where this song
  gives trouble; recency order would scatter three marks in one bar across the list). It borrows the
  loops/markers grammar and **trims what a snag has no use for**: no edit sheet, no hold on a row,
  because there is nothing to rename, recolour or rate. Deleting one has **no undo toast**, unlike a
  loop or marker (ADR 0125) — those carry authored content a mis-tap loses, an anonymous timestamp
  does not.

  The tick geometry also became a **shared constant**, `WaveformCanvas.snagBand`. `drawSnags` grew
  its ticks 11 pt up from the loop band while the playhead's time bubble sat 12 pt up from the same
  edge, in a different file, and the bubble landed squarely across the marks. Neither number was
  wrong alone — the class of bug is *two elements measured from one edge by two literals*. The ticks
  are now 9 × 1.5 pt, quieter, which is what the ADR's own "not in the marker band, no halo, no
  label" argument asked for in the first place.

  **ADR 0203** then makes the ticks state-bearing: marks inside the **armed loop's span** draw at
  full strength, the rest at `snagFadedOpacity`. The test is **position, not `loopUID`** — and that
  is the whole decision. The Loops panel's count on each row (0206) filters by position, so fading by
  the recorded loop would dim a mark the row is still counting. Keyed on position the two agree: the
  bright marks **are** the counted ones. (Until ADR 0249 the tighten offer read the same set.) With no loop armed everything draws full —
  deliberately the opposite of `drawLoopLines`, which dims all lines when none is active, because
  that dimming exists to make one line pop out of many rather than to mark a work area. The contrast
  is made **upward** (in-loop to 1.0) rather than by pushing the rest below the old flat 0.85, since
  1.5 pt of the canvas's quietest colour does not survive being dimmed twice. No plumbing was needed:
  `WaveformView` already holds `loop` for the region tint.

  The panel rows gained the **loop's name** as a caption (0203 D2), resolved through the loops that
  still exist so a deleted one leaves the row nameless rather than inventing an owner. **Grouping by
  loop was declined**: it splits a cluster — two marks a beat apart made under different loops, which
  is precisely what narrowing between attempts produces (ADRs 0199/0201) — and it asserts a single
  owner that D1 above deliberately ignores. A bare timecode being anonymous was the real complaint,
  and a caption answers it without charging section headers against a panel made cheap to open.

  **ADR 0206** adds the one surface that survived: a **Loops panel row shows the count** of marks
  inside its span (`snagCountsByLoop`), absent rather than zero — the row's own rule for mastery
  (ADR 0039), and keyed on position so the row's number, the panel's rows and the bright ticks are
  one set. **Multi-select and a *clear all in this loop* control were built on this branch and taken
  back out before merge** (0206 D2, on the device pass): they put a fourth mode on a screen with
  three, for the cheapest object in the app, on a panel that is folded by default *because* a snag is
  not something you administer. So 0202 D2's "no multi-select" and D3's "no undo toast" stand with no
  exception, and `snagsByTime` deliberately carries **no** pending-delete filter — `loops` and
  `markers` need one because their delete is deferred behind an undo window, and a snag's is not.

  **ADR 0238** gives the row a hold after all, for the one thing a snag gained since: a **line**
  (ADR 0234 D7). A hold opens `SnagLineSheet`, presented with the marker sheet from `PanelRowSheets`
  at the body root. There is no new storage. The line is the `JournalEntry` tied by `snagUID` that
  *Name the notes* already writes, and `SnagLine` (pure) owns the three rules. **`lines`**: a snag's
  line is the latest tied note in *any* of the song's loops' Journals, and `Loop.line(forSnag:)`
  reads it that way too, because a snag belongs to the song while a Journal belongs to a loop, so the
  two places would otherwise split one line in two. **`home`**: a new line goes to the loop the snag
  was made under, else the tightest loop that holds it now, else nowhere, since a song has no Journal.
  **`kind`**: 🧗 Struggle for a stumble, 👂 Listen (*Ear* until ADR 0302) for a note snagged while naming, never 🧩. D3's no-toast
  rule stands, because the line is a Journal note, not part of the snag, and outlives it.
- **`LoopSpanChange`** (ADR 0199) is *how the loop got this narrow* — one row per edit to a loop's
  span, carrying `changedAt`, the span after, **the span before**, the playback `speed` in force and
  the song's `songDuration` at write time. It exists because `Loop.start` / `Loop.end` are
  **overwritten in place**: a loop reading `1:58 – 2:04` cannot say whether it was set there or
  arrived there from `1:44 – 2:18` across three sittings, and the second reading is the one worth
  having. It is also the rare signal that costs the player nothing — unlike mastery, tags or prose,
  narrowing a loop *is* the statement, made by everyone who does it.

  **One write site.** `saveABSpan` is the only place a saved loop's range is ever rewritten
  (creation goes through `createLoop`; everything else reads), and the row is written **before** the
  overwrite, which is the only moment the old bounds still exist. A save that moved nothing writes
  nothing — the guard is float hygiene (`SpanHistory.epsilon`, `1e-9`), deliberately not a
  "meaningful change" threshold, since every save is an explicit act and a two-frame trim is a small
  number and a real one.

  **Each row is self-contained**, carrying both spans, so one row answers *widen back to where it
  was* without walking the chain and a loop created before this ADR loses nothing — its first
  recorded change carries the bounds it was created with. That is also why **no row is written at
  creation**: the first change's `previous` pair *is* the creation record, which keeps the write to
  one site. The `speed` is on the row because the narrowing and the slowing are one behaviour rather
  than two facts; the `songDuration` is on it so a span reads back in seconds without depending on
  the audio still being linked (ADR 0152).

  Attributes are primitives and there is **no stored enum** (the ADR 0036 device-only migration
  trap): narrowed / widened / **moved** is derived by the pure `SpanHistory.kind`, where a span that
  keeps its width and slides along the song is *neither* — calling it either would put a false claim
  into everything downstream. ⚠ The inverse **cascades**, unlike `JournalEntry` / `Recording` and,
  since ADR 0264, `ReferenceLink` below: ADR 0151 keeps a take past its loop because the take is a
  recording of *you*, while a fact *about a span* has nothing to be about once the span is gone.

  **Three readers now**, all landed after the record: `LoopSpanSection` and the widen-back offer
  (ADR 0201), the Oracle context payload (ADR 0204 D2 — two widths in seconds per edit, oldest
  first, and never a `SpanHistory.Kind` verdict, which is derived), and the export (ADR 0205 D2,
  which preserves each row's `songDuration` rather than recomputing it from the song's current one).
  The record landing a slice before any of them is why they had a history to read on day one.
- **`ReferenceLink`** (ADR 0167) is *where you learned it* — a title, a URL and an optional note hung
  off the thing it explains. The note (added by the ADR's 2026-08-19 revision) is *what you took from
  the source*, as against the title's *what the source is*: a plain non-optional `String` with a
  declaration default, additive on a live table, shown as a two-line-capped third line on the row. Additive new table; nothing existing migrates. The owner is polymorphic through **four
  typed optional relationships** (`exercise` / `song` / `loop` / `routine`, **at most one** non-nil
  since ADR 0264 D1, none meaning *kept for later*), the ADR 0066 R4 shape rather than a generic
  `ownerKind + ownerID`, which would move referential integrity out of SwiftData and into
  hand-written lookups. Those inverses **nullify** since ADR 0264 D2, the rule `JournalEntry` and
  `Recording` already follow (ADR 0151): where you learned something outlives the drill made from
  it, so deleting an owner leaves its references not filed, note and file intact. ADR 0167 had them
  cascade, as a record of the owner; changing a delete rule left the store's shape alone, as 0151
  found. The export writes unfiled ones in `PracticeArchive.unfiledReferences` (0264 D7), since every
  other reference nests under its owner. `kindRaw` is a `String` with a computed `kind` accessor, and the
  relationship is never filtered in a `#Predicate` — the optional-relationship freeze. **The file
  half shipped 2026-08-31** (ADR 0167 phase 2) and was the pure addition `.image` had been carried
  for since day one — as **four** kinds rather than one: `.image`, `.pdf`, `.text` and `.markdown`,
  because a downloaded guitar tab is usually a PDF or a `.txt` and neither is ever in the camera roll.
  One new attribute, `attachmentFileName`, holds a leaf name in `Application Support/References/` —
  never bytes on the model, and never `@Attribute(.externalStorage)`, which appears nowhere in this
  codebase and is the wrong shape for CloudKit. `destination` returns `nil` for an attachment by
  construction, and **`isAttachment` keys on that filename rather than on `kind`**: an unknown
  `kindRaw` from a newer build falls back to `.link`, and a row that fell back while still carrying a
  file is exactly the one that must not reach `openURL`. The filename is the fact; the kind is the
  interpretation.
  **Every write funnels through `ReferenceLinkStore`** (`Core/Models/ReferenceLink+Owners.swift`),
  over a small `ReferenceLinkOwner` protocol the four owners conform to. That is not tidiness: it
  makes the pure **`ReferenceURL`** gate the single place a URL enters the store, so no view can add
  a link the allowlist would refuse, and it keeps the contiguous-`order` renumbering identical across
  the five surfaces that host a section — including the file paths, `addAttachment`/`updateAttachment`
  (ADR 0167 phase 2), whose bytes go through **`ReferenceAttachmentStore`**: the third instance of the
  `RecordingStore`/`SongFileStore` shape, and the one that enforces the storage rules. **Only images
  are re-encoded** — 2048px longest edge, JPEG 0.85, *inside* `adopt`, so a photo entering through
  Files cannot arrive larger than one from Photos — while a PDF, a `.txt` and a `.md` are stored
  byte-for-byte under a 25 MB ceiling, because rewriting a document loses part of it. **The bytes
  decide the kind, not the picker**: `resolve` tries ImageIO, then the `%PDF-` magic number, then
  text, and checks Markdown *before* plain text because `net.daringfireball.markdown` conforms to
  `public.plain-text`. The claim chooses only the encoding ladder — a file that says it is text gets
  the legacy single-byte fallbacks, because every single-byte encoding decodes anything and offering
  them unconditionally would turn a `.zip` into kilobytes of mojibake. The Files filter is
  `pickerTypes`, derived from `CGImageSourceCopyTypeIdentifiers()` plus the document types, rather
  than `[.image]` — that abstract supertype offers SVG, which ImageIO cannot decode, so the picker
  would advertise a file the app then refused. Until ADR 0264 the inverses cascaded, which deleted
  reference rows without running any of our code and stranded their files, so `OrphanSweep` was this
  directory's primary collector. They nullify now: a deleted owner leaves the row and its file, the
  sweep is a backstop here as everywhere else, and `ReferenceLinkStore.delete` is what removes a
  file.
  `ReferenceURL` accepts **`http` and `https` only** — an
  allowlist, because `openURL` will happily take `shortcuts://`, `mailto:` or an app's own scheme and
  a practice-log field is not the place to have opinions about those — and reads a **scheme-less
  paste as `https`**, which is the input the feature exists for (a phone share sheet hands over a
  bare host). The row's subtitle is the host, derived locally: **nothing here touches the network**.
  Fetching a page title or a favicon would be a new outbound request made against the player's
  private practice data — a privacy-policy change, not a nicety — and the app's one outbound request
  (the contact form, ADR 0161) stays one.
  The **clipboard** is treated the same way. The paste affordance is a SwiftUI `PasteButton`, not a
  `Button` that reads `UIPasteboard`: the first build read the pasteboard *inside `body`* so the
  control could name the site it would paste, which raises the system **Allow Paste?** prompt on
  merely opening the sheet — and re-runs on every body evaluation. It hung the app for sixty seconds
  under UI test. With `PasteButton` the tap is the consent and nothing is read until the player asks,
  which is the same principle as the missing network call: the app does not look at things on the
  player's behalf.
- **Reading the log** (ADR 0117, Slice 2). `PracticeProgressView` is reached from the **Journal**
  toolbar, not Home. The ADR specified "make the existing `PracticeStatsCard` tappable", but that card
  was dropped from Home in the 2026-07-09 hub rework (`a0c754e1`) and has been dead code since; Journal
  is already the read-only practice-history destination (ADR 0100), so the Practice log lives behind the same
  door and Home's grouped layout (ADR 0102) stays untouched until the deferred year tier and card
  evolution land together. **ADR 0196** closes that loop from the other end: `HomeStatsStrip` gives Home
  the *promise* tier ADR 0117 drafted — `This week` over `Minutes` · `Days` · `Notes`, one horizon,
  windowed through the new pure `PracticeLog.count(_:in:)` so a note and a run land in the same week —
  while the payoff screen stays exactly where 0176 put it, because the strip **does not navigate**. It
  holds its own queries and draws nothing while `runs.isEmpty`.
  `PracticeStatsCard` is **deleted** with it: its *Mastered* tile totals up self-ratings, which is a
  score (ADR 0070), and a dead card beside a live strip is an invitation to use the wrong one. **ADR 0176** renamed the screen (*Progress* → *Practice log*, `PracticeLogView`
  in `Features/PracticeLog/`) and moved its entry point out of the Journal's ⋯ menu onto a row above the
  timeline (`JournalTabView+PracticeLog.swift`) — a menu may hold verbs and settings, but a place needs a
  surface. Still free (ADR 0144); the pure `PracticeProgress` / `PracticeLog` types under it kept their
  names, since the screen name and the layer name would otherwise collide. The screen queries the log unfiltered, maps to `[SessionRecord]`, and calls
  `PracticeProgress.summarize` once — three horizons of boundary maths stay inside the tested pure
  layer instead of being scattered across three section views. Charts follow the same discipline as the
  rest of the design system: one series ⇒ no legend, empty days **drawn** rather than skipped, one
  direct label rather than a number on every bar, and a **single-hue four-step** sequential ramp for the
  month heatmap with unpractised days a distinct neutral (never step zero). The ramp is relative to the
  month's own **typical** practised day — the upper quartile, nearest rank, in the pure
  `PracticeProgress.Month.shade(of:)` — rather than its busiest, so one long day can't turn every
  ordinary day pale (ADR 0268). An absolute scale would need a number to be absolute against, and
  picking one would be setting a daily goal by the back door. **On an iPad** (ADR 0382 D4) the same view also
  stands beside the Journal's timeline as a column (`PracticeLogColumn`), where the window has room for the
  sidebar. The column takes nothing from the timeline, so a letter typed in the Journal's search doesn't work the
  log out again.

- **Reviewing the feed** (ADR 0190). The Journal's read-back controls are three independent filters
  and a jump, all resolved in the pure `JournalTimeline` and composed in one place (`JournalTabView.items`):
  scope (medium) → owner kind → pinned → free-text query. `OwnerFilter` buckets **takes on the same
  axis as notes**, mapping `Recording.OwnerKind` alongside `JournalEntryOwnerKind`, because the space's
  premise is one feed; the kinds that bucket to nothing (an orphan, an ownerless take, a song-owned
  take) reach the reader only in the unfiltered feed, and the two reasons for that — *no longer known*
  versus *never offered* — are kept as separate branches rather than one fall-through.

  The owner facet is **multi-select and a union** (D10): `OwnerSelection` wraps a `Set<OwnerFilter>`
  in which **empty means everything**, so no value competes with the empty set to represent the
  unfiltered feed, and ticking a second kind *widens* — ADR 0159's *OR within a facet, AND across
  facets*, which on this facet is the only coherent relation, since an item has exactly one owner kind
  and an intersection of two would always return nothing. It is a `RawRepresentable` wrapper because
  that is what crosses `@AppStorage`; the raw string is ordered by `allCases` rather than by the set
  (a `Set` has no order, and an unordered join would rewrite the key on every launch), and unknown
  tokens are dropped rather than failing the parse — `@AppStorage` falls back to its default only for
  an *absent* key, so degrading to the unfiltered feed is the only safe landing. That same tolerance is
  the whole migration from the single-select build.

  **A multi-select cannot live in a popup `Menu`**, which dismisses on every tap and has nowhere to put
  the sentence a union needs; *Show* therefore became a row that opens a sheet, over the new
  `MultiOptionListSection` beside `OptionListSection` (same `OptionRow`, a `Set`, an optional clearing
  row, a required footer). This is the third surface to leave a menu for that component family, and the
  reason has been the same every time: options a player cannot be expected to already understand need
  their explanation in the same place as the control.

  This is the **first screen in the app to persist a filter**, and the rule it establishes is narrower
  than "persist list preferences": *a filter may persist exactly when the screen shows, unopened, that
  it is in force.* The segmented control shows itself, the menu's two filters show themselves through
  the `ellipsis.circle.fill` variant (`LibraryOptionsMenu.isFiltered`'s rule, applied to the one list
  screen that doesn't use that control), and the empty state names whichever filter emptied the screen
  — all three, or the persisted state is how a player opens a year-old journal, sees nothing, and
  concludes the app lost it. The other four list screens keep their transient filters until someone
  decides for them; nothing here is retro-applied.

  **Jump to a date** is a `ScrollViewReader` over the day-keyed `ForEach`, resolved by the pure
  `JournalTimeline.jumpTarget(for:in:)` — nearest day at or before the pick, falling forwards when the
  pick precedes the journal. It filters nothing, which is the entire difference between it and the
  date search `searchHaystack` has always supported. `MonthHeatmap` was rejected for it: the practice
  log's grid counts minutes played, a journal grid would count entries written, and two grids that
  look identical and count different things one tap apart is worse than one grid — quite apart from
  shading a month by how diligently you kept a journal, which is ADR 0070's line applied to habits.

- **`Profile`** (ADR 0113 Slice 1) is the local, account-free artist profile — a **singleton** `@Model`
  (`uid` + optional `artistName` + `createdAt`), added as an additive new table (nothing existing
  migrates). It is created **lazily**: `Profile.setArtistName` is a fetch-or-create that inserts a row
  only once a non-empty name is set (and clears it back to `nil` when blanked), so an untouched install
  carries no row and the greeting reads name-free. Views read it by `@Query` `.first?.artistName` and
  feed that into the pure `HomeFeed.TimeOfDay.greeting(name:)`; it's edited in Settings ▸ You and offered
  once from Home — a ceremonial full-screen cover (`ArtistNamePromptSheet`) — after the player has
  **completed an exercise or captured a loop** (a Home-appearance check gated by the
  `artistNamePromptSeen` UserDefaults flag). Nothing leaves the device; it is deliberately not treated as PII.
  **Slice 4 (ADR 0113)** adds an **offered name** to that prompt: the signature field starts **blank**
  (providing a name is an explicit act — type, or tap **Spin a name**), and the pure
  `ArtistNameGenerator` (`seed → name` over curated Red Moon word pools + a `blocklist`, safe by
  construction) supplies one. The *first* spin is seeded from the intake answers
  (`ArtistNameGenerator.seed(experience:genres:dream:)`, a stable FNV-1a hash so it feels *fated*;
  skipped intake ⇒ random device seed); each later spin draws a fresh random seed and typing overrides
  — deterministic-then-random, fully unit-tested, no network.
  **Slice 2 (ADR 0113)** adds four **curation** fields as additive optionals — `experienceRaw`,
  `genresRaw: [String]`, `dreamRaw`, `minutesPerDayRaw` — each **backed by a primitive** with a computed
  enum accessor (`experience`/`genres`/`dream`/`minutesPerDay` over the pure `ProfileCuration` enums
  `ArtistExperience`/`MusicGenre`/`MusicalDream`/`PracticeMinutes`), never a stored enum (the
  enum-attribute migration rule). They're written by `Profile.setCuration` (a fetch-or-create that
  *does* legitimately create a still-nameless row — the first-launch intake runs before a name is
  earned). Collected by the **first-launch intake** (`ArtistIntakeView`, a skippable full-screen flow of
  six cards — five after *Just unwind* or for an answer without a neck, the order a pure `IntakeStep` —
  gated once by `artistIntakeSeen`; its goals card writes ranked `LongTermGoal`s rather than a profile
  field, ADR 0246; Home shows the intake *or* the naming prompt, never both, via
  `maybeOfferProfileMoment`) and editable any time in **Settings ▸ You**
  (`ProfileCurationSection` — its own "Your sound" top-level section until ADR 0162 folded it in with
  the artist name, since both answer the same question). That section also holds **You play** (ADR
  0248; the ADR-0116 Guitar/Bass **Instrument** row until then): the intake's first answer,
  `Profile.playsRaw` over the pure `PlayedInstrument` (nine answers, guitar and bass first). It is
  deliberately not a wider `Instrument`, which is the neck a drill is drawn on: `PlayedInstrument.fretboard`
  is the bridge, non-nil for guitar and bass only. No "Not set" — `playsOrNeck` falls back on the neck,
  then guitar. It commits through `setPlays` (which also sets `preferredInstrument` when the answer has a
  neck), *not* `setCuration`, because that writer overwrites its four fields as a set and would let an
  instrument change clear them. **The answer decides the first run's seed (ADR 0248 D4):** on the
  launch the intake shows, `seedFirstRunContent` skips the drills and routine, and the cover's
  `onDismiss` runs `seedAfterIntake` — the first-run set for guitar, bass or no answer, and for any
  other answer `PracticePresets.seedFirstRun(leansOnSongs: true)`, which marks the v1 key without
  inserting (Morning Routine then resolves nothing and does not seed). The row is what makes `Profile.preferredInstrument` reachable at all: the field,
  accessor and writer shipped with ADR 0116 while nothing in the app could write it, so both readers
  (`ExerciseLibraryView`, and `MetronomeAutomatorPanel` since ADR 0128) saw the guitar fallback
  unconditionally. Two more consumers exist, both pure and both *defaults only*:
  `ArtistExperience.defaultCommandTempo` seeds a new exercise's command tempo (`ExerciseLibraryView`
  → `NewExerciseSheet.initialCommand`), and `PracticeMinutes.usualSessionLength` marks one of the
  planner's lengths **Your usual** (`PlannerView`, ADR 0354 D2; none for *It varies*). A third consumer lands with **Slice 3** (ADR 0113,
  the planner emphasis mix): `genres` + `dream` build a pure `PracticeEmphasis` that lifts matching
  candidates' priority in `CandidateDeriver` — genres via the curated `GenreSkillMap`
  (`MusicGenre → [SkillID]`), the dream via a single `MusicalDream.emphasisedMode` tilt. Lift-only and
  capped (`≤ 1.6 < GoalPriority.high.weight`), so taste re-orders but never gates and a stated High
  goal always wins; an absent/skipped profile is `.neutral` (no change).
- **Song metadata editing** (`Features/Library/SongEditSheet.swift`, ADR 0012): the
  editable counterpart to the read-only `SongDetailsSheet` (the practice screen's
  `SongInfoPanel` was removed in ADR 0042; song facts now live only in the details sheet).
  Reached by holding a library
  card → Edit (context menu), it edits local `@State` and writes back to the `@Model` on Done (Cancel
  discards), mirroring the loop/marker sheets. `Song` carries the scalar fields
  (`album`, `year`, `comment` joined `title`/`artist`/`key`/`bpm`/`collections`);
  `annotationCount` (= loops + markers) is the pure, unit-tested stat shown in the sheet.
- **Field-model taxonomy & derived progress** (ADR 0036): every `Song`/`Loop` field is one
  of four buckets — *intrinsic fact*, *scalar/enum* the app reasons about, *descriptive
  tag* (`[String]`), or *named grouping* (`collections`). A song's progress is not stored: it
  is **derived** from its loops, since ADR 0359 as its **speed** (`SongSpeed.reading`, the
  slowest measured loop's command; `nil` ⇒ "Not measured"), kept SwiftData-free and
  unit-tested per the pure-logic rule. It replaced a derived **Mastery**, the rounded average
  of the rated loops (`MasteryRollup.rollup`, ADR 0039), deleted with ADR 0359 D2; `Loop.mastery`
  stays stored for archives and is no longer read. `Song.lastPracticed` feeds the
  planner (ADR 0014). The song **key** is the scalar/enum bucket: `MusicalKey` (pure, 12
  roots × major/minor + `.unknown`) is the typed vocabulary, with `MusicalKey.parse`
  folding legacy free text and flats onto cases. The SwiftData attribute stays
  `Song.key: String`; `Song.musicalKey` parses on read and writes the canonical raw value
  on save, so the typed model lands without a schema migration. The loop adds the rest of
  the scalar/enum bucket — `Loop.focus` (`Int?` 1–3 intent), `Loop.commandTempo` (`Double?`,
  fastest tempo played cleanly as a fraction, the loop's one measure since ADR 0359), and `Loop.loopType` (the pure `LoopType` enum —
  Lick / Riff / Chords / Passage + `.unset`, where Passage is the composite for a loop that
  spans more than one). `loopType` stores a backing `String` (`loopTypeRaw`)
  with a computed enum over it — like `key`/`MusicalKey` — because a custom enum `@Model`
  attribute does **not** survive lightweight migration (existing rows fault on first read).
  The three **judgment** scalars (`mastery`, `focus`, `commandTempo`) are **Optional with no
  declaration default** (ADR 0039): `nil` = never set, the honest state for a new or migrated
  loop, so a default never reads as a real rating. Optionals are *exempt* from the
  mandatory-attribute rule, so they migrate pre-0039 loops to `nil` for free; `loopType`'s
  backing `String` keeps its `""` default. All fill pre-0036/0039 loops without a store wipe.
  Display percent + the `nil → "—"` fallback live in the pure `LoopProgressFormat`.
- **Two-axis annotation** (`[String]`, shared `Labels` canonicaliser): the descriptive-tag
  bucket is `Song.collections` (song scope, ADR 0033) and `Loop.tags` (loop scope, ADR 0034) —
  one scope-agnostic normaliser (trim → collapse whitespace → case-insensitive de-dup, first-seen
  form), two callers, so neither set fragments into `Blues`/`blues`. Both edit sheets suggest from
  values already used across the library (`Labels.suggestions` over a `flatMap`-aggregated pool —
  all songs' collections / all loops' tags, fetched on demand via `LibraryPools` from the sheet's
  `.task`, **not** a standing `@Query`: these sheets open over playing audio and a whole-table read
  during presentation was felt, ADR 0153) so entries converge rather than
  multiply. Both are declaration-default `[String]` arrays (migration-safe, CloudKit-clean — no
  `@Model` promotion). The cross-song *filter by tag* payoff is gated on its first consumer (the
  planner, ADR 0014); collections already filter the library (intersection/AND, ADR 0033).
- **Song time signature** (`Song.beatsPerBar`/`noteValue`, ADR 0051): declaration-default
  4/4 additive fields (CoreData 134110 rule). `beatGrid` passes `beatsPerBar` to
  `BeatGrid.beats`, so downbeats are real bar lines; set in the BPM sheet. `Song.showsGridlines`
  (default on) is a per-song view flag gating the grid *draw* only (snap candidates still read
  `beats`).
- `SongRef` is the song's identity (stored on `Song`), so practice data survives the
  underlying file being moved or re-granted.
- **`MetronomeExercise`** (ADR 0043 / 0045): a standalone, **audio-free** `@Model` — a savable
  metronome preset that *is* a practice exercise (name, absolute BPM tempos, time signature,
  `accentBeats`, subdivision, the automator recipe, `tags`, `notes`).
  Deliberately **not** related to `Song`/`Loop` (a `Loop` carries audio assumptions an
  exercise has none of). Joins the same store as an additive migration (registered in the
  app's `modelContainer`), following the 0011/0012/0036 discipline: a `uid: UUID`, declaration
  defaults on every non-optional attribute (CoreData 134110), and the `Subdivision` /
  `MetronomeIntervalUnit` enums stored through `String` backing fields with computed views
  (the enum-attribute migration rule). Three tempos (ADR 0045): the warm-up **working** floor
  (the existing `currentTempo`, aliased `workingTempo`), the measured **`commandTempo: Int?`**
  (`nil` until promoted — an additive optional like `Loop.commandTempo`, falling back to
  working), and the command-derived **`targetTempo`** reach. "Command tempo" now means the
  same thing — fastest clean tempo owned — on both exercises (absolute BPM) and `Loop` (song
  fraction).
- CloudKit-backed sync (Phase 4) is a configuration step on the same `@Model` graph, not
  a re-model.
- **User preferences** (`App/AppSettings.swift`, ADR 0050): `UserDefaults`-backed toggles, not
  SwiftData. `AppSettings` is a thin wrapper so both SwiftUI (`@AppStorage(AppSettings.Key.…)`,
  as in `SettingsView`) and plain engine/helper code (`AppSettings.countInEnabled` in the
  metronome, `AppSettings.hapticsEnabled` in `haptic(_:)`) read the same key without a shared
  object. The pure `resolvedBool(storedValue:default:)` keeps a never-set key at its **default
  (on)** rather than `UserDefaults.bool`'s `false` — unit-tested. UserDefaults is already in the
  privacy manifest (CA92.1), so no new required-reason API and no migration.
- **The Settings surface is a hub of destinations** (`Features/Settings/`, ADR 0162), not a flat
  `Form`. `SettingsView` holds ten `NavigationLink` rows; each pushes a screen owning one group,
  sharing chrome via a single `settingsScreen(title:)` modifier and ⓘ copy via `SettingsInfo`. The
  hub reads a handful of keys purely to *summarise* each row — the destinations own the bindings that
  write them. This is presentation only: the storage layer above is untouched, which is why the
  reorganisation needed no migration and `AppSettingsTests` needed no edit. It exists because the
  flat screen had grown one section per ADR until `SettingsView` sat at 344 of SwiftLint's 400 lines
  and three files carried "add no row here" warnings — a structure out of room.

## Export and restore (Core/Export, ADRs 0181 and 0188)

Two file-out paths and two file-in paths, sharing one DTO tree, one encoder and one version gate. `Settings ▸ Your data ▸ Export` writes everything a
player has built into one zip and hands it to the system share sheet; the app transmits nothing and
does not know where the file goes, which is what keeps the published "no audio upload path" claim
true (ADR 0150 §118-121).

- **A separate DTO tree, not `Codable` models.** `PracticeArchive` and its records are plain
  `Sendable` values. No `@Model` conforms to `Codable` and none should: SwiftData will not persist a
  `Codable` attribute, the models carry installation-scoped state that must never leave the device
  (`Song.bookmark`), and a graph with both cascade and nullify relationships has no single correct
  serialisation. Cascade relationships **nest** (a song owns its loops, a routine its blocks, a take
  its moments); nullify relationships are written as **ids**, because both ends outlive each other
  (ADR 0151). Identity is the stable business `uid` throughout (ADR 0090) — except `Song`, which has
  none and is keyed on `sourceID`, the same identity its audio file is named for.
- **`ArchiveBuilder` holds the rules and is where they are tested.** `snapshot` is `@MainActor`
  (reading a `@Model` is main-actor work); `encode`/`decode` are `nonisolated`. Never exported:
  `Song.bookmark`, `Song.amplitudes` (512 derived `Double`s per song), any **computed** property, and
  any statistic — ADR 0117 and ADR 0070 permit a count and a date and refuse anything that grades.
  The three JSON-in-`Data` columns (`Exercise.templatePayload`, `SavedChord.voicingData`,
  `JournalEntry.practisedUnitsRaw`) are **decoded and nested** as real JSON rather than base64.
  Restored into an **older** build, a `templatePayload` it can't decode plays as a click, and
  `Exercise.hasUnreadableContent` keeps every setter (so every editor's Done) off it (ADR 0313 D4).
  **ADR 0205** adds the two children 0181 left on the floor: `SongRecord.snags` and
  `LoopRecord.spanChanges`. A snag nests under the **song** because that is what cascade-owns it —
  nesting it under a loop would assert an ownership the store does not have *and* silently drop every
  mark made with no loop armed — and its `loopUID` resolves on restore because a restore preserves
  the loop's own `uid` (ADR 0188 D1). A span change keeps the `songDuration` it was **written** with,
  so a relink cannot rewrite history. `currentSchemaVersion` stays at **1** under this file's own
  rule: a version moves when a field changes meaning, not when one is added.
  **An additive field's tolerance is not free, and the rule for buying it now has two halves.** A
  declaration default does *not* survive a missing key — the synthesized `Decodable` calls
  `decode(_:forKey:)` and throws `keyNotFound`, so an archive written before the field fails to
  decode entirely (ADR 0205 D5, found by the test written to assert the opposite). An additive
  **collection** therefore takes a named `KeyedDecodingContainer` overload in `ArchiveCoding.swift`
  — named types, never a generic over `[T]`, which would default every missing array in every
  `Codable` type in the app and turn a corrupt file into a silently half-read one. An additive
  **scalar** cannot use that mechanism at all, because `String`/`Int`/`Bool` are owned by nothing and
  an overload on one would reach the whole app; it is declared `Optional` instead and read through
  `??` at its call sites, which the compiler enumerates (ADR 0212 D3). That is what
  `ReferenceLinkRecord.attachmentFileName: String?` is — ADR 0167 phase 2 added it after 0181 had
  defined the format, in the non-optional-with-a-default shape, and 0212 D1 corrected it before the
  release that first puts an archive in a player's hands. Both halves are tested the same way: encode
  a **real** archive, rename the key out of the JSON, decode it — a hand-written fixture has to name
  every key the format requires and goes stale as the format grows.
  `SessionRecord` was already export-shaped and simply gained `Codable`. Every collection is sorted
  with `uid` as tie-breaker and the encoder uses `.sortedKeys`, so two exports of an unchanged library
  are byte-identical.
- **`ArchiveWriter` does the slow half, off the main actor.** Layout is
  `red-moon-practice-<date>/practice.json` plus `takes/<recording-uid>.m4a`, and `fileName` is the
  join between them. Zipping is `NSFileCoordinator(.forUploading)` — Foundation, not a dependency
  (ADR 0120 pins the one package the project has). Takes are staged with **`linkItem`, not
  `copyItem`**: a copy would double the recordings on disk before the zip is written, and both paths
  are in the app container so a hard link is free. The staging tree and the zip share one working
  directory, deleted when the screen closes, when another export is prepared, and on the **failure**
  path — which is the one that would otherwise leak, since the caller never gets a handle.
- **`ArchiveSource.everything(in:)`** (`Core/Export/ArchiveSource+Store.swift`) is the only SwiftData
  in the layer: ten one-shot fetches of the top-level types, deliberately not `@Query`, so an export
  does not keep the library resident for as long as Settings is open.
- **Storage figures come from `Core/Storage/StorageUsage.swift`** (see below). Export needs it to
  state a size before the tap.
- **`ArchiveCoding` owns the encoder, the decoder and the date format**, and `ArchiveBuilder`'s
  `dateStyle`/`encode`/`decode` are one-line delegations to it. Split out the moment a second root
  type arrived: an archive and a shared file must agree exactly about formatting because one reader
  parses both, and two copies of that configuration would be two chances to drift — as dates that
  move on the way back in, not as a compile error. Dates carry **fractional seconds**; Foundation's
  stock `.iso8601` truncates to the second.
- **A shared routine is the second file-out path** (ADR 0188 S1, `SharedPractice*.swift`). A routine
  travels as a `.redmoonpractice` file — plain JSON, the same `RoutineRecord` / `RoutineItemRecord` /
  `ExerciseRecord` shapes and the same `schemaVersion` as an archive, plus a `kind` discriminator
  (`routine`, and since ADR 0209 `exercise`). Sent with a `ShareLink` in the routine detail screen's
  toolbar, read-only mode only (`RoutineDetailView+Share.swift`): the editing sandbox's contents are
  provisional and a file is not.
  - **`SharedPracticeBuilder` reuses `ArchiveBuilder`'s mapping and then subtracts**, rather than
    mapping a second time. A field added to a record therefore reaches the share automatically, and
    the only way it can be wrong is by being *carried* — a visible line, not a silent omission.
  - **What it subtracts is the point.** The sender's practice (`lastPracticed`, `isFavorite`,
    `presetSlug`) and the sender's *measurements* (`mastery*`, `commandTempo`,
    `commandNotesPerBeat`, `linkedSongIDs`) both stay behind — a command tempo is a measured number
    (ADR 0045), and inheriting one you did not measure is ADR 0070 through a side door. **The tempo itself goes in
    `currentTempo`, unmeasured, as somewhere to start** (ADR 0398): that field used to carry the warm-up below it. No
    `Recording` ever crosses in a routine (ADR 0188 D4; a take exports on its own since ADR 0236 D2). References do not cross in S1.
    Since ADR 0210 the sender's **folders** stay behind too — those paths are positions in the
    sender's tree, and reproducing `Students/2026/Beginner/Warm-ups` on a stranger's phone hands over
    a filing cabinet with the drill. (An earlier cut added the folders' leaf
    names to `tags`; this one doesn't.) Sharing a whole
    folder is a different act with a different answer: 0210 D11 rebases the tree onto the shared root
    rather than dropping it, and is not built.
  - **The archive gained three optional folder fields** (ADR 0210 D8): `ExerciseRecord.folders`,
    `RoutineRecord.folders` and `PracticeArchive.folderMarkers`, all `[String]?`. **Optional is
    load-bearing, not stylistic**: Swift's synthesized `Decodable` calls `decode(_:forKey:)` and
    throws `keyNotFound` for a missing key — a declaration default does *not* save it — so a
    non-optional array would make every archive written before 0210 fail to decode outright rather
    than arrive without folders. And no `KeyedDecodingContainer` overload for `[String]` was written
    to paper over it: ADR 0205 D5 forbids the generic over `[T]`, and `[String]` is barely narrower,
    since it would silently cover `tags` and `collections` too. A test encodes a real archive, strips
    the keys from the JSON, and decodes it. `folderMarkers` carries only the **empty** folders —
    everything else is implied by its members' paths — and restored markers are deliberately absent
    from `RestoredLibrary.rowCount`, because the restore preview promises a number of library items
    and a folder is not one.
  - **And three optional skill fields** (ADR 0216 slice 2), Optional for the same reason:
    `ExerciseRecord.skillIDs`, `LoopRecord.skillIDs` and `PracticeArchive.customSkills`
    (`[CustomSkillRecord]?` — `uid`, `name`, `info`, `dateAdded`). Restore lands custom skills
    **before** anything that names them; one whose name folds onto an existing skill joins that row,
    and the resolver remaps every id that named it, while a uid already in the store maps onto
    itself. Like folder markers they are left out of `rowCount`. A **shared routine** carries a
    drill's taxonomy skills and drops its custom ones at **both** ends — the sender so a skill's uid
    never leaves the device, the receiver for a file another build wrote — because someone else's
    vocabulary shouldn't create skills in yours.
  - **And one optional progressions field** (ADR 0218 D10): `PracticeArchive.savedProgressions`
    (`[SavedProgressionRecord]?` — `uid`, `name`, `createdAt`, and the payload as a nested
    `JSONValue`, exactly as a saved chord's voicing travels). Restore follows the saved chords' rules:
    a uid already present is left alone, a row whose payload won't re-encode is skipped rather than
    landed empty, and — unlike folder markers and custom skills — a saved progression **is** a library
    item, so it counts in `rowCount` and has its own *Saved progressions* line in `RestorePlan`. It
    crosses the share doors on its own, as a saved chord does (ADR 0394).
  - **And one optional written-tabs field** (ADR 0235 D8): `PracticeArchive.writtenTabs`
    (`[WrittenTabRecord]?` — `uid`, `title`, `createdAt`, `changedAt`, and the payload as a `JSONValue`,
    so a newer build's label kinds survive), oldest first. Restore skips a uid already present, a
    repeated uid and a payload that won't read, and adds a *Written tabs* line to `RestorePlan`. On its own a
    written tab leaves as text or a PDF, or in a `.redmoonpractice` file that holds that tab alone (ADR 0394).
  - **And one optional presets field** (ADR 0346 D6): `PracticeArchive.metronomePresets`
    (`[MetronomePresetRecord]?` — `uid`, `name`, `createdAt`, the BPM, the meter's columns and the
    `MetronomeSetup` as a nested `JSONValue`, the band in it since ADR 0364), oldest first. Restore skips a uid already present or
    repeated, counts each in `rowCount`, and adds a *Metronome presets* line to `RestorePlan`. Not in a
    `.redmoonpractice` file.
  - **A loop or song block arrives named, not dropped.** A `loopUID` is meaningless without the song
    that owns it, so those ids are nulled and a `SharedBlockPlaceholder` carries the label instead —
    the block lands as the orphan the app already draws (`RoutineItem.isOrphaned`). Dropping it
    would hand over a routine quietly shorter than the one that was sent.
  - **The type and its handler are both declared** (S2). `UTExportedTypeDeclarations` defines the
    type — `UTType(exportedAs:)` traps at launch without it — and `CFBundleDocumentTypes` declares
    the app a *handler*, which is what puts Red Moon in the system's Open-with list. The handler key
    was deliberately withheld until S2 shipped the code that honours it.
    `LSSupportsOpeningDocumentsInPlace` is `false`: the system hands over a copy in
    `Documents/Inbox`, and the app writes a routine of its own rather than editing the file.
    `UIFileSharingEnabled` is still not added at all (ADR 0181 refused it; the container stays
    un-browsable).
- **A practice link is the same payload in an address** (ADR 0392, `PracticeLink*.swift`, `SharedPractice+Link.swift`):
  `…/r#1<letters>.<checksum>`. `readyForLink()` numbers the ids that only join one part to another and rounds times;
  `ArchiveCoding.encode(_:readable: false)` writes it; `PracticeLinkPacking` squeezes it with the system's zlib against
  `practice-link-1.txt`, base64url, a full stop every 100 letters. Reading is the reverse, capped at 256 KB unpacked, and ends in
  `ReceivedPracticeBuilder.evaluate(data:)`, so the door, its limits and its previews are the file's.
  - **`practice-link-1.txt` is frozen from the first release that sends links**: change a byte and every link sent stops
    opening. `PracticeLinkTests` pins its checksum, and `PracticeLinkFixture` is a link that has to open for ever.
  - **Never assert the exact address the app writes.** How DEFLATE packs isn't specified, and the system's zlib can change.
    Assert that what it wrote comes back.
  - `PracticeLinkMessage` is `nil` when the address would pass 1,800 characters: the send screens then say it goes as a file.
  - `PracticeReceiveHost.arrive(_:)` is where a tapped file and a tapped link part, and `present(_:)` is where they meet
    again. `-openPracticeLink <address>` opens one at launch in a Debug build.
  - **Two addresses open the app** (ADR 0411): `www.`, which every link is written with (`PracticeLink.site`), and `open.`, which
    only the page's *Open in Red Moon* button uses, because a phone won't open an app from a link to the site it's already on.
    Both are in the entitlement, declared in `project.yml`. Nothing reads which one a link came by.
- **Reading one back is the first file-in path** (ADR 0188 S2, `ReceivedRoutineBuilder.swift`,
  `SchemaVersionGate.swift`, `RoutineReceiveHost.swift`). Two doors, one path behind them.
  - **`SchemaVersionGate` is `schemaVersion`'s first reader.** Written into every file since ADR
    0181 and read by nothing until now, it branches three ways (D2): equal proceeds, lower migrates,
    higher is **refused** with a sentence the player can act on rather than a decode failure. There
    is nothing to migrate at v1 and the `.migrate` case exists anyway, so the first real migration
    has somewhere to land. A version ≤ 0 is refused, not migrated.
  - **`ReceivedRoutineBuilder` is pure over `Data` and returns uninserted models.** `evaluate`
    decodes, gates the version, checks the `kind` and unwraps the routine into a `ReceivedRoutine`
    whose `routine` is non-optional; `materialize` turns that into a `HydratedRoutine`
    (routine + exercises + blocks), which `insert(into:)` writes in the one order that works —
    drills, routine, then blocks. Nothing here touches a `ModelContext`, which is what makes the
    whole door unit-testable: inserting a full graph in the XCTest host traps
    (`docs/swiftdata-gotchas.md`).
  - **D1's trust asymmetry costs no code.** `Exercise.init` and `Routine.init` mint a fresh `uid`
    unconditionally, so a received row is a new thing rather than a claim on an existing one. The
    file's uids are used only as join keys *inside* the payload. Receiving is additive and never
    deduped: the same file twice is two routines, on purpose (D6 — there is no "replace").
  - **The four enum columns are assigned raw, never through their typed setters.** `ExerciseTemplate`,
    `Instrument`, `Subdivision` and `MetronomeIntervalUnit` resolve with a `?? default` in their
    getters, so a typed setter would normalise a value this build does not recognise and write the
    default back — a drill authored on a future template arriving as "Basic" with a payload nothing
    can read. Raw, it survives for the build that understands it: the forward compatibility
    `JSONValue` gives the way out, given on the way in.
  - **The sender's history is dropped again on the way in** (D5). `SharedPracticeBuilder` already
    clears it, and the receiving side does not depend on that — this is the untrusted door, and the
    file may have been written by a hand, an older build, or one that has not shipped.
  - **`RoutineReceiveHost` is the app's one inbound door**, applied at the root. It owns
    `.onOpenURL` — the app's first and only inbound-URL path — publishes `\.receivePracticeFile` for
    the in-app `.fileImporter` in `RoutineLibraryView+Receive.swift`, and presents the one preview
    sheet both doors go through. Only the tap-to-open copy is deleted after reading; a picked URL
    points at the player's own file. (It also held a Pro gate until ADR 0237.)
  - **Nothing is written before the player sees what is in the file** (D9):
    `ReceivedRoutinePreviewSheet` names the routine and lists its blocks, its songs and its notes, and
    the name the sender gave. The list is `ReceivedRoutineContents`, read off the landing the host makes
    for the preview (`ReceivedRoutineBuilder.landing`, uninserted) and not off the file; **Add** makes
    another the same way (ADR 0393 D2).
  - **Who sent it is kept** (ADR 0393 D4), in `Routine.receivedFrom`: a name, empty when there was none,
    `nil` on a routine that wasn't received. Three rules hold it. It's set from the checked sender name
    when a routine lands and never read from the file's own record; `SharedPracticeBuilder` clears it when
    the routine is sent on; and a restore puts it through the same check, so no file can make a routine say
    *From Red Moon*.
  - **It's also what opens the routine without the plan.** `RoutineDetailView` wraps itself in
    `SentRoutineGate`: with the plan off and a sender on record it shows `SentRoutineView`, a page that
    reads; otherwise `PlanGated` as before. `PracticeGate` does the same for Practice, with the sent
    routines above its wall. Both hang their sheets and pushes on a `ZStack` outside the `if`, because
    the plan can start while they're up and the view inside changes. `SentRoutineGateTests` hosts them and
    starts and lapses the plan underneath (`PlanStore.pretend`, Debug only).
  - **One exercise sent on its own is the same again** (ADR 0399): `Exercise.receivedFrom`, by the same three
    rules, and set by `ReceivedPracticeBuilder.materialize` alone, so the exercises a routine brings aren't
    marked. `ExerciseRunScreen` wraps itself in `SentExerciseGate` unless it's a block being played, and
    `SentToYou` is the one list Practice shows, routines and exercises together. The *Added* message's **Open**
    goes through `NotificationRouter`, which carries either (`Arrival`).
- **A chord, a progression or a tab** (ADR 0394) is one value on its way across, `ToolkitContent`, so all three share a send
  screen (`SendToolkitSheet`), a preview (`ReceivedToolkitPreviewSheet`) and a landing (`ReceivedToolkitBuilder`). The file
  carries the record a backup writes, in `savedChords`, `savedProgressions` or `writtenTabs`.
  - **Refused, never half-read.** These are their content, so there's no plain metronome to fall back to: a chord quality,
    a note or a rhythm this build can't read makes the whole file *made by a newer version*. Lists are counted in the raw
    JSON before anything is decoded. **A key added later that changes what's read or heard has to raise the payload's
    `version`**, or this build will drop it without a word.
  - **Held where it's decoded** (`DrillContentLimits+Toolkit`): `WrittenTabPayload.decoded`, `SavedProgressionPayload.decoded`,
    `SavedChord.voicing` and `TabMeter.init`. The meter's is in the `init` because that's where a huge one overflowed.
  - `ToolkitContent.refusal` is read at both ends: the button isn't offered for what the other phone would turn away.
  - **A metronome preset goes the same way** (ADR 0415 D3 to D5), in `metronomePresets`. It has no version number, so
    `ReceivedToolkitBuilder.preset` reads it, writes it again and refuses it if anything the file says doesn't come back out.
    **Whatever is added to a preset goes in its setup payload**, where an older build sees it; a new field on the record beside it
    would be dropped without a word. *Play it* reaches the Metronome through `RootNavigation.play`, as a widget's tap does.
- **A single drill is the file's second payload** (ADR 0209, `ReceivedPracticeBuilder.swift`,
  `ExerciseDetailSheet+Share.swift`, `ReceivedExercisePreviewSheet.swift`). Same file type, same
  records, **same `schemaVersion`** — the version describes record shapes, none of which changed, and
  bumping it would make routine files written by this build unreadable on every build already
  shipped. An older build meeting one says `.unsupportedKind`, which is the sentence 0188 wrote for
  exactly this case.
  - **Both directions reuse the routine door's drill functions rather than copying them.**
    `SharedPracticeBuilder.shareable(_ exercise:)` on the way out and
    `ReceivedRoutineBuilder.exercise(from:)` on the way in both stopped being private. Two copies
    would be two answers to "what does a received drill keep", and the day they disagreed the same
    file would land differently depending on how it was sent.
  - **`ReceivedPracticeBuilder.evaluate` is now the single reader** for both payloads: decode,
    version gate, then kind, returning a two-case `ReceivedPractice`. `RoutineReceiveHost` became
    `PracticeReceiveHost` and `\.receiveRoutineFile` became `\.receivePracticeFile`; both doors and
    both library pickers accept either kind, since the kind lives *inside* the file and the system
    filters on type.
  - **Then every value is held to the app's own ranges** (ADR 0356, `ReceivedPracticeLimits.swift`
    and `+Records`). `evaluate(_:)` passes the payload through `ReceivedPracticeLimits.applied(to:)`
    before it switches on the kind, so the preview, the builders and a `.redmoonpack`'s payload all
    read the held copy. Numbers are clamped to their editors' ranges (tempo `bpmRange`, speed
    `TempoMath`, holds `RunShape`'s ceilings), not refused; lists and text are cut; a beat map or a
    drill's opaque template content past its limits is dropped whole rather than cut. The host reads
    a JSON file through `ReceivedPracticeLimits.contents(of:)`, which never reads past 16 MB
    (`ReceiveFailure.tooLarge`). The preview's provenance line is `ReceivedProvenance.line`, which
    gives the sender's name as their own word.
  - **A drill's own content is held where it is read** (ADR 0356 D7, `DrillContentLimits.swift` and
    `+Rhythm`). The door's shape check (above) can't see inside a template's content, so each content
    type has a `held` value (`FretboardContent`, `StrumPattern`, `ChordProgression`, `StrumChordSheet`,
    `MetronomeSetup`) that clamps every number to its editor's range and cuts each list to a length
    no editor reaches; a drawn run's lengths and a beat row's grouping are dropped whole instead. The
    four template accessors in `Exercise+Template.swift` and `MetronomeSetup.decoding` apply it, and
    they are the only decodes of that content, so the receive door, the archive door and the store
    all read held content. Stored bytes are not rewritten.
  - **Nothing received waits behind the plan.** A song never has, and since ADRs 0393 and 0399 neither does a
    routine or an exercise: the wall is on practising them. A drill on a template this build cannot name is added like any other, its raw template
    kept for a build that can read it, and sends no `exercise_received` rather than a guessed one.
  - **The send control is ungated, and goes while the sheet has something *Done* would keep** (ADR 0400
    D2), as a routine's does while it's edited. The payload still takes the name and the words from the
    sheet, where they're `@State` until *Done* (ADR 0209 D3).
  - **No placeholders, unlike a routine.** `SharedBlockPlaceholder` exists because a routine would
    otherwise arrive quietly shorter; a drill's shape arrives whole, so the preview's footer states
    once what never crosses instead of the file enumerating it.
- **The same door takes audio shared from another app, as a song** (ADR 0273). `Info.plist` declares
  `public.audio` at `Alternate` rank, the one `CFBundleDocumentTypes` entry for a type the app doesn't
  own, so Red Moon is in a share sheet's app row for any audio file (Voice Memos, Files). In
  `PracticeReceiveHost.open`, after the pack check, `SharedAudio.isAudio` (pure) sends the file to
  `openAudio`: a copy into `tmp/RedMoonInbox/<uuid>/` under its own name (the title), then
  `SongImporter.prepareReceived` off the main actor and `persist`, behind the **+** progress overlay.
  No preview. Where it lands is Home's call through `SharedSongArrival`, an `@Observable` mailbox the
  host puts in the environment: Home writes `homeCanOpen` (on top, by `onAppear`/`onDisappear` on its
  stack root, and none of its own covers, imports or pushes in flight; `HomeView+SharedSong`), and the
  host either hands the song over for Home's `openingSong` destination or sets its *Added* alert, whose
  **Open** shows the song player in a root-level full-screen cover (`SharedSongCover`, held by `RootNavigation`
  so a tapped reminder can close it), over whatever
  screen is up, closed by the player's own back chevron. The
  share extension stays off for audio, which `ShareActivationRuleTests` pins.
- **Everything this host shows waits its turn** (`WaitsItsTurn`, ADR 0406 D5): its four alerts and its preview sheet come up once
  nothing stands over the page (`RootNavigation.isTaken`, looked at until it's been clear twice running, and before Home has been
  drawn; Home's first-run covers count from when they're asked for, by `isAskingFirst`) and one at a time. iOS
  closes a cover to show an alert of the root's, and drops both of two asked for together. `isWaiting` is up meanwhile, and holds
  nothing back but the Metronome that comes up for a click with no screen; `isReceiving` is up while one of them is on screen, and
  a widget's tap leaves that alone. **A new message or sheet on the root goes through it**, as a new `Kind`.
- **And the archive can be read back** (ADR 0188 S3), which closes the loop ADR 0181 named as
  half-open in its own Consequences. Five pieces, each pure until the last:
  - **`ZipArchiveReader`** is ours, and D8 argues why: `NSFileCoordinator` gives zipping out and has
    no read side, Foundation has no public unzip on iOS, and a package would spend the restraint
    ADR 0120 pins for the same trade 0181 already declined. Stored and deflate entries via
    `libcompression`'s `COMPRESSION_ZLIB` — Apple's name for raw RFC 1951, which is exactly what a
    zip entry holds — and encryption, spanning and ZIP64 refused **by name** rather than
    mis-parsed. Every field read is bounds-checked, because the door parses a file this run did not
    write and an out-of-range `Data` subscript is a crash the door cannot report. CRC is checked on
    every entry: a corrupt `practice.json` fails to decode and says so, while a corrupt `.m4a` lands
    silently and is discovered months later, and a take is the one thing in an archive that cannot
    be recreated (ADR 0151). Traversal paths are rejected at the reader, because a zip path is an
    instruction to create a file.
  - **The export's zip method is now part of the file format.** `ZipArchiveReaderTests` reads
    archives `ArchiveWriter.write` produced rather than a checked-in fixture, so the day
    `.forUploading` changes — or is replaced — is the day a test fails. That is D8's requirement
    stated as a test rather than as a comment.
  - **`ArchiveRestoreReader`** gates the version through the same `SchemaVersionGate` both doors
    share, and probes `schemaVersion` with a one-field `Decodable` **before** decoding the payload:
    an archive from the future decodes perfectly well, because the fields it shares with this build
    are the fields this build wrote, and decoding it anyway would drop whatever is new in it.
  - **`RestorePlan`** is the skip rule, pure over plain values (D1): keyed on `uid`, and on
    `sourceID` for `Song`, which has none. It counts what lands *and* what is already present, and
    it is the same value the writer consumes — so the preview is a promise rather than a second
    opinion. Skipping a key that already exists is what makes a restore idempotent (D6).
  - **`ArchiveRestoreWriter`** mirrors `ReceivedRoutineBuilder` and inverts it field by field, which
    is D1's asymmetry rather than an inconsistency: uids are **preserved**, because journal entries
    and takes point at a loop by uid and a minted one would restore a library in which nothing
    written about a loop still found it; mastery, `commandTempo`, `lastPracticed`, `isFavorite` and
    `presetSlug` all come back, because a receive drops a stranger's achievement (D5, ADR 0070) and
    a backup that reset the player's own would be worse than none; block `order` is kept rather than
    renumbered, because an archive that could not reproduce the library it was taken from is not a
    backup. Same raw-enum discipline as S2, plus **a fifth site hidden behind a struct**: `Song.init`
    writes `ref.source.rawValue` and `SongRef.Source` resolves an unknown to `.localFile`, so
    `sourceRaw` is assigned after the initialiser. Links resolve against both what is landing and
    what the library already held, so a routine points at an exercise you still have.
  - **The door reads its own copy.** `.fileImporter` hands back a URL behind a security scope that
    lasts only for the call, and `ZipArchiveReader` memory-maps what it opens — while the restore
    reads take audio out of that map *after* the player confirms. So `inspect` copies the zip into
    `tmp/` under the scope, everything downstream reads the copy, and it is deleted whichever way the
    sheet ends (a restore in flight discards its own, because the write is still reading it). Reading
    and the file write are both detached; only the plan and the insert are on the main actor, which is
    ADR 0181's export split run in the other direction.
  - **`RestoreCoordinator` is ordered by D7**: build the rows, insert, **save**, and only then put the
    files in the library. ADR 0182's `OrphanSweep` builds its referenced set from every row in the
    store, so a take written before its row exists is an orphan by the sweep's own definition, and
    *Reclaim space* is a button the player can press while a restore is running. The files come out of
    the zip before all of that, into the restore's own folder in `tmp/` (`ArchiveRestoreFiles.stage`),
    and move into place after the save. So a phone with no room for them adds nothing. Written after the
    rows, a recording that didn't fit was lost: the next restore skipped it as already here. `ArchiveRestoreFiles`
    never overwrites a file already on disk: a leaf is `<uid>.<ext>`, so a name already there is that
    row's own audio, and overwriting truncates the real file first.
  - **The door is the picker only**, in `RestoreSection` under Export on the same screen. A
    `.redmoonpractice` file is a type this app owns and declares (D3); an archive is a plain zip, and
    declaring the app a handler for every zip would put Red Moon in the Open-with list for a folder of
    holiday photos — the over-broad capability AGENTS.md forbids and D3 spends its length defending
    against. The section draws the row and the receipt. The picker, *Restore this copy?* and the two
    alerts hang on the page (`RestoreHost`), because SwiftUI gives a `.sheet` on a `Section` one
    presenter per row, and it closes itself. The page also hands the restore's outcome to Export and
    Storage, which measure their sizes again when it changes.
- **Two things S3 corrected in ADR 0188**, both written back into it. **D7's attachment leaf-name
  rewrite is the receive door's problem, not the restore door's**: it assumes a minted uid, and a
  preserved one cannot collide on name without colliding on uid, which the owner's skip has already
  handled. And **song audio was never in an archive** — an archive carries take audio and reference
  pictures, not song files (`SongRecord.audioFileName`) — so every restored song needs relinking
  (ADR 0152), and `RestorePlan.songsNeedingRelink` exists so the preview says so beforehand.

- **Single files go out through the share sheet** (ADR 0236). A take (S1) leaves as its own audio file
  under a name a person can read: `TakeExportName` (pure) writes *title, or owner caption, then the
  date*, and `ExportStaging.fileName(stem:fileExtension:)` makes it safe for any file system without
  hyphenating the words. `ExportedAudioFile` is the `Transferable`: it holds a source URL and a name,
  and **stages only in its `FileRepresentation`**, so a `ShareLink` rebuilt on every body pass costs
  nothing until a destination is picked. Staging hard-links the kept file into
  `tmp/RedMoonOutbox/<uuid>/<name>` (copy as the fallback) and sweeps folders a day old, since the
  system never says when a share has finished reading one. One representation each for MPEG-4 audio,
  MP3, WAV and AIFF, so a receiver that takes only one of them matches, then plain audio for the rest.
  `ExportTakeMenuItem` is the one view all three take menus use.
  A song's audio (S2) is the same `ExportedAudioFile`, from `Song.exportedAudioFile()`: **only the copy
  Red Moon keeps**, never a legacy bookmark, whose security scope nothing could hold open until the
  share sheet read the file. Its row is in Song details, and **a `ShareLink` in a row of that sheet's
  `Form` never presents**, the trap `ReferenceLinkEditing` records for its editors. So rows go through
  `SharePresenter` (`Pocket/UI/`): stage on the tap (a hard link, instant), then present
  `UIActivityViewController` from the top-most controller. Menus keep `ShareLink`.
  A tab (S3) leaves as text or a PDF. `TabDocument` (pure) lays either kind out as blocks of fixed-width
  lines, one block per row of tab, kept together on a PDF page: a written tab from
  `PieceStaff.systems`, a song's from `SongTab`, columns placed by `SongTabLayout.spread` (rounded down,
  which keeps its gaps) and one string-name gutter per song so bar numbers stay in their columns.
  A written tab with a time signature (ADR 0341) also carries a `TabDocument.Staff`; `TabPDF` then draws
  `PieceStaff.staff`'s marks, the ones `TabStaffView` draws on screen, in place of the lines, and the plain
  text keeps the notes in order with the lengths' bar lines and says it can't show a length.
  `TabPDF` (`Pocket/UI/`, UIKit) draws those lines on A4 or Letter by locale, chords in indigo (`#4B3F94`) and
  names in terracotta (`#B0391B`), fixed values, so a moon theme never reaches a printed page (0311 D2). `ExportedTabFile` carries a `TabDocument.Source`, not the
  laid-out document, and lays out and writes (`ExportStaging.write`) only in its `FileRepresentation`.
  `TabExportMenu` is the one menu both reading screens use.
  A song sent to another Red Moon (S4) travels **without its audio** (ADR 0355): Red Moon never carries
  a recording from one player to another. It is a plain `.redmoonpractice`, a `SharedPractice` of kind
  `song` whose optional `songs` carries one `SongRecord` and whose optional `senderName` carries the
  artist name, written by `ExportStaging.write` and named by `SharedPracticeFile.fileName`, as a
  routine's or a drill's file is. The receiver adds their own copy of the recording.
  - **What leaves.** `SharedSongBuilder` starts from `ArchiveBuilder.songRecord`, so a receiver reads
    the shape a backup writes, then strips what is the sender's: the audio file's name
    (`audioFileName` is `nil`), mastery, speeds reached, command tempo, the piece and kept versions
    (the song's tab), snags, span history, notes, collections, links, skills, favourites, dates.
    Metadata, the length, the tempo grid, every loop's settings and every marker go. The length goes
    because it is what the receiver's copy is checked against (0152's different-length warning).
  - **Landing.** `ReceivedSongBuilder` builds a song with a fresh `sourceID`, the sender's length, no
    amplitudes, no kept copy and no bookmark: the state a restored song is in (0181). It mints every
    uid fresh (0188 D1) and follows *same as* and *repeats through* to the new marker uids; it never
    reads mastery, a piece or an audio file name, whatever the file says. The title comes from
    `SongCopyName` (pure, 0236 D5). Opening it shows `AudioUnavailableNotice` with the
    `MissingAudioCause.noAudioYet` sentence, and *Find the file* relinks it (`SongRelinker`).
  - **Onto a song they have (ADR 0395).** `SongMatch` (pure) says which songs of the library a sent one could be, by title,
    artist and length, and never by sound. `LoopsOntoSong` (pure) lays the sent loops over the player's recording: by
    seconds, moved together by `tenths`, cut to the recording, each one ticked or not, and `landing()` is what's written.
    `ReceivedSongBuilder+Onto` reads the player's song into it once, and adds the landing **from the song's side**
    (`song.loops.append`), since on iOS 18 a loop told its song doesn't reach a list already on screen. It never calls
    `apply`, which writes the whole song. `LoopsAdded` holds the new ids, for **Undo**. `PendingReceive` works all of it out
    once as the preview opens. `ReceivedLoopsSheet` asks, and `LineUpView` plays: `LineUpSound` makes its player on the
    first **Play** and pauses whatever holds the lock screen, as the lock screen's own button would.
  - **The demo is known by its id.** The three players (`WaveformPracticeModel`, `LoopRunModel`,
    `SongPlayAlongModel`) used to play the generated arpeggio for any song with neither a copy nor a
    bookmark, which is what a received song is. They branch on `Song.playsGeneratedSample` now: no
    audio recorded **and** one of `Song.generatedSampleIDs` (the demo's `sample`, and the debug
    Name-the-notes seed). Every other song with no audio fails to load and shows the notice.
  - **Old packs.** Builds 1.4 to 1.6.1 sent a **`.redmoonpack`** (`PracticePack`, 0236 D8): a zip of
    `practice.json` and `songs/<audioFileName>`. Nothing writes one now. The type stays declared so one
    already sent still opens, and `PracticePack.read` returns its payload only, after a 16 MB cap and the
    `schemaVersion` gate; `songs/` is never unpacked, so no audio from a pack reaches the phone's
    storage. The host copies the pack into `tmp/RedMoonInbox/<uuid>/` while the file is still in scope
    (the zip is read memory-mapped), reads it off the main actor and removes the folder. The payload
    then goes through the same `ReceivedPracticeBuilder.evaluate(_:)` as a JSON file's.
    `PracticePackTests` builds packs the old way (`LegacyPack`, over `ArchiveWriter.zip`).
  A routine sent **with its songs** (S5, D6) is the same `.redmoonpractice` with a `routine` payload and
  the songs' records. `SendRoutineSheet` opens in front of the share sheet only when a block plays a song
  or a loop, and its *Include the songs* switch decides whether the records go.
  - **Sending.** `SharedPracticeBuilder.songsPlayed(by:)` lists the songs the blocks reach, each once, in
    sitting order, and with the switch on every one of them goes: none needs a kept copy. A block whose
    song travels keeps its `loopUID` or `songSourceID`, a join key inside this payload as `exerciseUID`
    always was; a block whose song doesn't is stripped and gets a `SharedBlockPlaceholder`, exactly as
    before 0236. With the switch off the file is the old shape plus `senderName`; a routine with no song
    blocks goes straight to the share sheet and carries no name, since no screen showed one (D7).
  - **Receiving.** Each `SongRecord` becomes a `ReceivedSong`; there is no audio to read, so the host
    builds them under the preview's names and lands the routine in one save.
    `ReceivedSongBuilder.landing` returns each new loop by the uid the file gave it (`LandedSong`), and
    `ReceivedRoutineBuilder.materialize(_:songs:)` binds a block to the first unit its ids reach among
    the drills and songs **in that file**, never the receiver's library. `HydratedRoutine.insert` writes
    songs first. `SongCopyName.titles` names several songs against the library and each other, so two
    songs sent under one title land as two. The blocks play once each song's audio is found.

## Storage (Core/Storage, ADR 0182)

What the app is holding, and the two leaks that ran behind ADR 0148 §8's unkept promise of honest
disk use. Surfaced as *Settings ▸ Your data ▸ Storage*, under Export on the same screen.

- **`StorageUsage`** — pure and `Sendable`; sums `Songs/`, `Recordings/` and `References/` through
  the three stores' existing `filesOnDisk`/`fileSize`, plus the SwiftData store and its
  `-wal`/`-shm` siblings. The
  store URL comes off the live `ModelContainer`'s configuration, never a guessed
  `Application Support/default.store`, which keeps the type free of SwiftData. `.file` count style so
  the figure is comparable with *iPhone Storage*. It is also the app's **one** `ByteCountFormatter`:
  `SongAudioScreen` (then `SongAudioSection`) and `TakeDetailView` both call `StorageUsage.formatted` now.
- **`SongDeletion`** — deletes a song's audio, then its row. Its own type rather than two lines in
  the view because the bug was an **absence** (the app's only song-delete path was a bare
  `context.delete`, leaking every deleted song's audio forever), and an absence survives every build
  and every existing test unless it can be neutralised and watched to fail. Safe without a reference
  check — `SongImporter` mints a fresh `sourceID` per import — and safe against Undo, since
  `RowDeletionCoordinator` defers `perform` until the window closes.
- **`OrphanSweep`** — composes the two stores' pure sweeps, measures **before** deleting, and reports
  what it freed. Reaps `.trimtmp.m4a` files stranded by a crash mid-trim, which `TakeTrimmer` keeps
  the `.m4a` suffix on for exactly this reason. "Nothing to reclaim" is worded as the good answer.
- **Backup exclusion** — `SongFileStore.setExcludedFromBackup` / `isExcludedFromBackup`, set on the
  **directory** so later imports are covered, and read back off the filesystem rather than assumed.
  Bound to `AppSettings.songsInBackupDefault` (**true** — today's behaviour; ADR 0148 stands, 0182
  only makes the trade a choice). **Takes are never excluded** — they have no source to regenerate
  from.

## Backend

- Single proxy endpoint for the Red Moon Oracle; key held server-side. See `docs/decisions/0002`
  and `docs/decisions/0187` (which supersedes 0002's Sign-in-with-Apple bullet: the Oracle
  authenticates with App Attest and meters quota against an opaque purchase token, so it brings no
  account).
- **Still not built, and nothing calls it.** `infrastructure/prod/` is a placeholder.
- **The base URL is now real config rather than a dead build setting** (ADR 0187 S0). It comes from
  `Configuration/Pocket-{Debug,Release}.xcconfig` — an `.xcconfig` because Xcode reads `//` in a
  build setting as a comment, so a URL needs the `$()` escape — is surfaced into `Info.plist` as
  `POCKET_API_BASE_URL`, and is read by `Pocket/Core/Oracle/OracleEndpoint.swift`.
  - **Debug** → `http://localhost:8787`, a proxy you run yourself.
  - **Release** → **deliberately empty.** The old `api.pocket.example.com` placeholder was a domain
    we do not own; an empty value is the stronger guard, because `OracleEndpoint.resolve` returns
    `nil` for it and a shipped build is therefore structurally incapable of an Oracle network call
    until ADR 0187 S4 fills it in alongside the privacy-policy and manifest changes.

## The Red Moon Oracle (Core/Oracle + Features/Oracle, ADR 0187)

⚠ **Built, and not reachable.** ADR 0211 closed the Oracle's door on Home while the reading's
register is unsettled — nothing in the app presents `OracleView` except `OracleUITests`, through a
launch argument. Everything below is still compiled, still tested and still accurate; read it as a
description of a shelf, not of a live surface.

Stages S0 and S1 are built. **Neither contains a network call**, and together they are a complete
feature: the reading is written on the device by `LocalOracle`, which ADR 0092 §A2 requires as a
deterministic fallback regardless. Building it first is the point — every safety mechanism is
exercised by real material before a token is spent, and D17's eval fixtures come out of it.

**No schema.** No `@Model`, no field, no migration. The Oracle reads the store and writes back
through paths that already exist (`PracticePlanner.materialise`, `NewExercisePlan.finalise`, from
S3); its own state is `UserDefaults` behind `OracleReadingLog`. ADR 0189's criteria never engage.

The pipeline, in the order `OracleCoordinator` runs it — one place, one order, no way around it:

1. **Read the store.** `OracleContextSource.forReading(in:)` is the only SwiftData in the module,
   split into its own file for the reason `ArchiveSource+Store.swift` gives and which binds harder
   here: the builder holds the privacy contract, and a builder handed a `ModelContext` stops being
   unit-testable over uninserted models. `Profile` is **not fetched** — D6 R3 keeps `artistName` on
   the device, and the way to keep a field from crossing is to not read it.
2. **Build the context.** `OracleContextBuilder` produces `OracleContext` — a purpose-built DTO,
   never `PracticeArchive` (ADR 0092 §B2 forbids a serialised SwiftData graph in terms; the archive
   is a backup format whose frozen `schemaVersion` must not move when a token budget changes). D6's
   seven rules each have a test: per-request handles rather than `uid`s, no song/artist/file names,
   no `artistName`, capped free text with a total budget that drops **whole notes oldest-first**,
   stored properties only, **no computed judgement** (effort is counts, minutes and dates —
   `TempoTrajectory.change` is deliberately left behind), and a tempo that never travels without its
   note rate (ADR 0121).

   **ADR 0204 adds an eighth rule and three fields on `Unit`.** A loop carries its `snags` — each one
   a **position measured from the loop's own start**, plus the date and the speed — because D6 R2
   keeps titles off the wire, so an absolute `128.2` would be an offset into something the model
   cannot name. Which marks belong to a loop is decided by **position, not `Snag.loopUID`** (ADR 0203
   D1), so the payload's set is the set lit on the player's own canvas. Over `maxSnagsPerUnit` the
   oldest go and **`droppedSnags` says so** — a snag set is a *map*, and a map trimmed in silence is
   read as the whole terrain (contrast `Tempo.points`, capped silently because a trajectory is read
   from its recent end). `spans` carries each edit as **two widths in seconds** and never a
   `SpanHistory.Kind`, which is derived — `80s → 20s` says what "narrowed" says, as a measurement
   rather than a characterisation. **R8**: a snag crosses as a position, never as a count or a rate,
   and the prompt derives neither. Both are exempt from R4's free-text budget (they carry no text),
   and a mark outside every loop does not travel at all — there is no song entity for it to hang from
   and inventing one would put a song into a payload that has never contained one.

   **ADR 0187 D22 adds the *shape* fields, derived in `OracleContextBuilder+Shape.swift`.** Two
   joins, no schema change, and nothing new persisted. `OracleContext.sittings` carries the order
   units were taken in within each sitting, as D6 R1 handles — worth sending precisely because
   `units` is ordered by minutes descending (that is the order the handles are minted from), so a
   sitting's sequence is genuinely new information rather than the array index restated.
   Consecutive repeats collapse and a **return** later in the same sitting does not, because the
   return is the shape; a step whose unit has no handle is dropped, and a sitting left with nothing
   nameable is dropped whole. On `Unit`, `runsInCurrentSpan` and `SpanEdit.runsInPreviousSpan` come
   from a second join: every `LoopSpanChange.changedAt` **closes a span epoch**, and the runs logged
   against that loop inside an epoch belong to the row that closed it. The count sits on the row for
   the reason both widths do — a row must survive its neighbour being dropped by the cap — and
   `droppedSpans` reports edits that did not make it, because a dropped row takes its epoch's runs
   with it and a list that looked complete would pour three epochs into two. Two honest edges: ADR
   0199 writes no row at loop creation, so the oldest epoch has no start marker; and **a run is not
   a lap** — one `PracticeRun` can hold fifty passes.

   **What D22 removed is the point of it.** The reading used to open on minutes, days and sittings.
   Volume is the weakest thing the app knows (Duke, Simmons & Cash: the best performers differed in
   how they handled what they got wrong, not in time spent) and the most shame-adjacent (D12 bans
   the adjective, but *"12 minutes over 2 days"* has a denominator the reader supplies). The test,
   which is D6 R6 re-inflected: **a structural fact names what and where; an evaluation names how
   much, relative to something else. If a value is meaningless without a second value, it is a
   comparison and it does not cross.** `Effort` still carries the totals and the Practice log still
   shows them — they simply stopped being the opening paragraph.
3. **D13, before anything is sent.** `OracleSafetySignal` scans for distress — which means the model
   is **not called at all** — and then for pain, which suppresses the proposal capabilities and
   leaves the reflection standing. Both fail towards the safe branch. The matcher is a floor, not a
   guarantee, and what actually bounds the harm is D7–D12.
4. **The reading**, through the `OracleReading` seam (`SupportSending`'s shape, and hired for the
   same job: replacing the implementation is a second conformance, and no view, test or ADR moves).
   Conformances today are `LocalOracle` and `RecordingOracle`; `ProxyOracle` lands at S2.
5. **D12 and D23, after.** **Two** guards, both reading the Oracle's own prose only and both
   **rejecting wholesale** — a partially scrubbed sentence is still a sentence somebody wrote in
   order to judge you, and the half that survives redaction is not reliably the harmless half. A
   trip in either falls back to the local reading. Both run over `LocalOracle`'s output too: a guard
   with an exemption is a guard with a hole in it, and the suite asserts neither ever trips.

   `OracleToneGuard` catches **verdicts** — sentences that grade how often you showed up (ADR 0070)
   or rank a tempo against a past one. `OracleFocusGuard` (ADR 0187 D23, shipped with S1a) catches
   the other thing prose can do to a player: **point their attention at their own body.** Wulf's
   external-focus findings are among the most replicated in motor learning — an instruction aimed at
   the *effect* ("let the note ring cleanly") produces better performance **and** better retention
   than the same instruction aimed at the body producing it ("curl your finger more"). It matches a
   body noun **inside an instruction sentence**, never a bare noun, and four obvious body words are
   deliberately absent from its table because the guitar owns them first: `neck`, `body`, `arm` and
   `back`. Its scope is every sentence the Oracle addresses to the player, which is why it could not
   wait for S3 — D9's one-line rationale on a drill is the sentence most likely to reach for a
   finger.

**The one asymmetry worth knowing.** A quoted note is marked `isQuotedFromPlayer` and the guard does
not read it. The player may judge themselves; the app may not judge them — and without that
distinction the app would refuse to show someone their own journal because of what they wrote in it.

**Cadence** is weekly (`OracleCadence`): the reading covers the last *complete* calendar week, and
`nextReading` returns `nil` exactly when one is available, so no screen can render "available now"
and a future date at once. The reading itself is persisted so it stays readable all week — the gate
limits drawing a **new** one, never re-reading the one you have.

**The only door is Home ▸ Learn** (D16). Not the Journal, whose ADR 0144 D2 trust argument a paid
door would undo; not the Toolkit, whose whole proposition is being gate-free.

## Outbound network (Core/Support, ADRs 0161 and 0350)

The app makes exactly one kind of outbound call, and only when the player types it and taps Send:
**a support message**, from Settings ▸ Help & About ▸ Contact Support. (Until ADR 0239 there was a
second, the Aptabase analytics of ADR 0120 / 0147.)

`SupportRequest` is the pure value type (message, reply address, `SupportDiagnostics`) carrying
validation and the payload; it has no SwiftUI and no `URLSession`, so both are unit-tested away from
the form and the network. `SupportSending` is the one-method seam; `SupportServerSender` posts JSON to
Red Moon's own server, and `RecordingSupportSender` backs tests and previews.

**The server** (`infrastructure/support/`, ADR 0350) is the only one Red Moon runs:

    app → API Gateway (rate limit) → Lambda in London (`handler.py`) → SES → support@decooperations.co.uk

It emails the message and stores nothing, and its logs hold a request ID, a status and a reason code. The
player's address is only ever the Reply-To, and the function's role can email that one inbox and nobody
else. Its address, `https://api.redmoonpracticestudio.co.uk/v1/support`, is built into every copy of the
app, so it can't change. It isn't `POCKET_API_BASE_URL`, which is the parked proxy's and empty in Release.
The app's tests and the server's share one sample message, `PocketTests/Fixtures/support-message.json`, so
neither side can change the fields alone.

**The diagnostics are shown on screen before sending**, and the sheet and the payload both read
`SupportDiagnostics.summary` so they cannot drift. Nothing from the library is ever attached.

ADR 0183 added a **fourth, optional** field, `diagnosticLine`, and kept that invariant: it is `nil`
unless the player turned *Include in support messages* on, and when it is not `nil` `summary` appends
it — so the extra line reaches the screen and the payload by the same route as the other three.

## Crash and freeze reports (Core/Diagnostics, ADR 0183)

MetricKit is the only reporter. No third-party SDK and no signal handler. (There is no analytics for
it to route into either, since ADR 0239.)

- **`DiagnosticSummary`** — pure, Foundation-only, and holds **every** decision: retention (five
  events, ~90 days), the noun a player would use ("freeze", not "hang"), the day-and-month format,
  the Mach-exception and signal names, and the single bounded line a support message may carry. Unit
  tested.
- **`DiagnosticsStore`** — the events as a small JSON file in `Application Support/Diagnostics/`,
  shaped like `SongFileStore`, with an injected `FileManager`. Held out of backup unconditionally
  (unlike songs, ADR 0182): a crash report restored onto a new phone would describe the old one. Every
  failure path returns an empty list — throwing from the diagnostics reader would be a crash in the
  crash reporter.
- **`DiagnosticsRecorder`** — `@MainActor @Observable`, owns the `MXMetricManagerSubscriber`, and
  holds no judgement. `usesSystemMetrics` is a **`Bool` flag, never a stored `MXMetricManager`** —
  the lesson the trial reminder paid for (ADR 0144 D6), now carried by `SystemReminderCentre`, about a
  non-`Sendable` OS singleton on a `@MainActor` type. An `MXDiagnosticPayload` is not `Sendable`, so the private `DiagnosticsSubscriber` reduces it
  to values **on the delivery queue** and hands the main actor an array of structs.

⚠ `MXMetricManager` holds subscribers **weakly**, so the recorder is a `@State` at the `PocketApp`
root beside `practiceReminder`, injected via `.environment`. Both readers take it as an
*optional* environment value — the non-optional form traps wherever that root is absent. Surfaced as
*Settings ▸ Help & About ▸ Diagnostics*, deliberately not a Settings hub destination.

## Asking for a review (Core/Review, ADR 0214)

StoreKit's other use besides `PlanStore` (ADR 0256), and it presents nothing of its own. Two types, the split ADR 0186 D4 established:

- **`ReviewPromptPlan`** — pure, Foundation-only, unit-tested. Holds every gate: **five completed
  sittings** (a sitting, not a run — `PracticeLog.sittings(_:gap:)` merges an evening's runs), at most
  one ask per marketing version, at most one per 180 days, and a `screenIsSettled` flag the caller
  computes. Returns `.ask` or `.hold(reason)` — a reason rather than a `Bool`, so a test asserts which
  rule fired. The sitting count is an `@autoclosure` evaluated **last**, so the SwiftData fetch behind
  it never runs on a normal launch.
- **`ReviewPrompt`** — `@MainActor enum`, one static seam. Owns a single `UserDefaults` key holding a
  JSON `Ask { askedAt, version }` and nothing else.

⚠ **The app can never learn whether the prompt appeared.** `requestReview()` returns `Void`,
synchronously, with no completion; iOS may draw the dialog or draw nothing and never says which. So
the only fact stored is *the app asked* — never *shown*, *dismissed* or a rating — it is written
**before** the call, and no rule may branch on an outcome, because there is no input from which such a
rule could be written. Apple's three-per-365 budget is deliberately **not** modelled: every gate above
is stricter, so theirs is never approached.

`RequestReviewAction` is read as `@Environment(\.requestReview)` in `HomeView` and handed **down** as a
closure. It is never stored — the SDK declares it `Sendable`, so the compiler permits exactly the
mistake ADR 0186 D4 records for `UNUserNotificationCenter`.

Raised as the **last rung** of the `HomeView+ProfileMoment` ladder, after the intake and the naming
invitation (the analytics disclosure sat between them until ADR 0239), and only on an appearance that
is not the launch one —
a cold launch is the player arriving to do something, so the ask waits for the walk back. The permanent door is a plain `Link` in *Settings ▸ Help & About*, never a second
`requestReview()` (Guideline 1.1.7, and it would silently do nothing once the budget is spent).

No analytics event: ADR 0214 D7's `review_requested` went with analytics (ADR 0239).

## Testing

- **Unit (PocketTests):** pure logic — tempo math, slider mapping, automator
  stepping, identity, planner weighting + candidate selection (ADR 0015). Must be covered.
- **UI (PocketUITests):** XCUITest for key flows. The user manual's screenshot classes are **not**
  here — they are their own target, `PocketShootUITests`, driven only by `scripts/shoot-manual.sh`
  against a device it has staged (ADR 0053, amended). Every test launches through `UITestCase`
  (`PocketUITests/UITestCase.swift`), whose `launchApp()` waits on `UITestHooks.homeSeedingComplete`
  — an accessibility identifier the app raises when first-launch seeding finishes, since Home paints
  *before* that `.task` completes. That one wait replaces the per-test guesses that used to flake
  (ADR 0146). `waitForExistence(timeout:)` in these tests is the target's own
  (`WaitForExistence.swift`), not XCTest's: XCTest's waits a second before its first look, and this
  one looks at once (ADR 0385). `Pocket/Core/Testing/` holds the two halves: `UITestHooks` (strings, compiled into
  **both** targets — a UI test cannot `@testable import` the app) and `UITestRuntime.isActive`, the
  single answer to "is XCUITest driving this process?".
- **Accessibility (ADR 0213):** the shoot doubles as the audit. With `POCKET_SHOOT_AX=1` every
  `capture` attaches the screen's accessibility tree as `<slug>.ax` beside the image, and
  `scripts/ax-audit.py` reads the filed set for four absences: a control with no label, a label that
  is an SF Symbol name, a target under 44pt, and two controls sharing a name. It rides the shoot
  rather than walking the app itself, because a second copy of that navigation is one nothing would
  notice breaking. Off by default and not reachable from CI — no plan but `PocketShoot` can see
  `PocketShootUITests` (C14), and the audit needs a device the script has staged. **It proves absence
  only:** XCUITest exposes no accessibility traits and nothing at all about VoiceOver's focus order,
  so a clean report is not evidence the app is usable, and the device pass stays a step.
  `POCKET_SHOOT_CONTENT_SIZE` drives the same states at an accessibility text size, and forces a
  partial run whatever it drove — those images are correct for the sweep and wrong for every figure
  in the manual.
- Audio behaviour is validated on device/simulator, not unit-tested. (No MusicKit
  behaviour exists to validate — see the audio-source note above.)