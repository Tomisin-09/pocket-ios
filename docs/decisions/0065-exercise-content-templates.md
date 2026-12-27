# 0065 — Exercise content templates ("what to play" over the tempo engine)

- **Status:** Accepted (2026-07-05)
- **Date:** 2026-07-05
- **Superseded in part by:** ADR 0077 — the **Watch** one-shot flips its gating (hidden when
  animation is on, shown when off / Reduce Motion, reversing the always-visible, motion-agnostic rule
  set here), and the disabled **"Sound soon"** `SoundPreviewButton` is removed. The
  `ExerciseAudioEngine` seam (protocol, environment key, `AccompanimentSettings`) is **retained**; a
  real pitch audition is deferred to a future ADR.
- **Amended by:** ADR 0251 (2026-10-04) — build 2's run families no longer all seed the chromatic
  warm-up. **Legato** opens on a hammer-on / pull-off figure (`FretboardRun.hammerOnPullOff`) and
  plays every drill with its joins worked out from the frets (`ExerciseTemplate.articulating`), so the
  `FretTechnique.hammerOn` / `.pullOff` cases this ADR added are finally set. The shared run editor,
  the generate-or-draw split, and Warm-up, Picking and Fingerstyle stand. · ADR 0293 (2026-11-11) —
  the warm-up / picking / legato editor no longer has the "Advanced" disclosure build 2 demoted the
  subdivision into: Rhythm is a plain row, and Up and back moved into Movement. The editor is laid out
  as several Form rows. The scale and arpeggio editors keep their Advanced.
- **Amended by:** ADR 0336 (One neck editor, 2026-12-04) — build 2's authoring editor (the slot strip in
  beat groups, the Bars stepper, re-gridding by beat position) gives way to the shared neck editor's
  row: the + grows the run with no cap, and a new subdivision keeps the notes. T4's evenly gridded drill
  stands; `FretNote` gains bends and vibrato in 0336's slice 2.
- **Amended by:** ADR 0341 (A length per note, and ties, 2026-12-05) — build 2's **grid narrowing**: a
  drawn drill can carry a length per slot, in twelfths of a beat, and its notes' beats are worked out from
  them; a note can be tied to the one before. An even run is still the grid and is stored as before; beats
  stored per note stay deferred. T4's value blob stands, at version 1.
- **Amended by:** ADR 0403 (The scale boxes are the published ones, 2026-12-25) — build 2's five boxes: the G shape's 7th is on
  the G string and the A shape has its top 4th, in every scale and arpeggio drawn from them. The generator stands.
- **Amended by:** ADR 0416 (An exercise can play its own notes, 2026-12-26) — build 2's walk still starts on the first beat after
  the count-in, and after a pause it starts again on the first beat, with the click. Under a swung click it swings.
- **Amended by:** ADR 0378 (Quizzes, 2026-12-18) — **T3**: the reserved `flashcard` kind is
  taken up as the quiz surface, with no metronome, for a saved quiz, and build item 4 is no longer
  deferred. The other kinds and rules stand.

## Context

Today an `Exercise` run (ADR 0046, `ExerciseRunView`) answers exactly one
question: **how fast.** It plays a metronome, counts in, and climbs the
working → command → back-off `CommandRamp` staircase (`RoutineStairs`). It
knows tempo, meter, subdivision, and accents — and **nothing about the notes,
fingers, or strums the player is actually meant to execute.** Every exercise,
from "Spider Walk" to "Chord Changes" to a strumming drill, renders identically:
beat dots over a tempo climb.

For many drills that is enough — a timing exercise wants a click and nothing
else. But the exercise inventory (`Exercise inventory` sheet, 2026-07-05) is
dominated by drills whose *content* is the point: strumming patterns (down/up
arrows on a beat grid), spider/warm-up finger sequences, scale and arpeggio
runs, chord progressions. For these, a bare metronome makes the app a
stopwatch; the practice value is in *seeing the pattern* in time.

The project's technique taxonomy (`docs/practice-techniques.md`) already carries
a **`Default mode`** column (`speed-ramp`, `loop-drill`, `metronome`,
`off-guitar`, `repertoire`) — a pedagogically-grounded map of *how each skill is
practised*. That column is, in effect, an unbuilt template map: it says which
drills want a richer surface than the click.

This ADR decides how a richer per-exercise surface is modelled and rendered,
**without** disturbing the existing tempo engine or any existing exercise.

## Decision

A **content template** is the "what to play" layer, rendered over — never
instead of — the existing metronome/ramp engine. Nine rules govern it.

- **T1 — A template is orthogonal to the tempo ramp; both ride one clock.**
  The metronome is the single time source. A template is a *visual/interactive
  layer* driven by the current beat; the `CommandRamp` speed climb is
  independent. A strumming drill can run at a fixed tempo *or* climb a ramp —
  the two compose, they don't replace each other. The metronome-only view stays
  the universal underlay and the fallback.

- **T2 — The template is selected by a new `Exercise.kind`.** A String-backed
  enum (the ADR 0036 enum-attribute rule — never a raw enum attribute), with a
  **declaration default of `.metronome`** so every existing exercise is
  untouched and the migration is additive (the CoreData 134110 rule). `kind`
  chooses the renderer; it does not change the tempo model.

- **T3 — The template families are a small, closed set**, each mapped to
  taxonomy modes:

  | `kind` | Renders | Serves (taxonomy) |
  |---|---|---|
  | `metronome` (default) | today's beat dots + ramp staircase | `rhythm.timing`; fallback for all |
  | `strumming` | animated down/up/rest arrow lane, current slot lit | `rhythm.strumming`, `rhythm.syncopation` |
  | `fretboard` | notes animating on a fretboard in time | `fret.*`, `pick.*`, `scale.*`, `know.notes/intervals`, chromatic |
  | `chords` | chord diagrams + a per-bar progression stepper | `rhythm.chord-changes`, `know.chord-construction` |
  | `flashcard` (reserved) | quiz surface, no metronome | `off-guitar`, `ear.*` |

  New kinds are a deliberate, ADR-worthy addition — not an open extension point
  filled ad hoc.

- **T4 — The payload is a versioned `Codable` value blob, not a child model.**
  A template's content (a strum pattern ≈ 8 slots of down/up/rest; a fretboard
  drill = a list of `{string, fret, beat, technique?}`; a progression = an
  ordered list of chord shapes) is a small, self-contained **recipe**. Store it
  as `Exercise.templatePayload: Data?` — a `Codable` struct per kind, carrying
  its own `version: Int`, encoded to `Data`.
  - **Why not a child `@Model` per kind:** it multiplies schema + CloudKit
    surface and buys nothing — the payload is *never relationally queried* (we
    never ask "all exercises whose third strum slot is an upstroke"). ADR 0058
    chose typed relationships for the journal precisely because entries *are*
    queried and need cascade/inverse; a template payload is the opposite case.
  - **Why versioned in-band:** a `version` field inside the Codable struct lets
    the pattern schema evolve with a decode-time upgrade, **no store migration**
    — the blob is opaque to SwiftData, which is acceptable *because* it is never
    queried. Optional field ⇒ additive migration.

- **T5 — The renderer switches in `ExerciseRunView`; unknown/absent ⇒
  metronome.** The run screen picks a template view by `kind`; a missing payload
  or an unrecognised kind falls back to the metronome view (forward-compatible:
  an older build opening a newer exercise still runs it as a click drill). Each
  template view is a **thin skin over pure timing math** — "which slot/beat/chord
  is active at time *t*" is pure, SwiftUI-free, and unit-tested (AGENTS.md); the
  view only draws it.

- **T6 — Templates are optional and independent of the ramp.** An exercise may
  have a template and no ramp (fixed-tempo pattern practice), a ramp and no
  template (today), both, or neither. Nothing about adding a template forces a
  speed climb, and nothing about a ramp requires a template.

- **T7 — Some techniques deliberately get *no* interactive template.** Vibrato,
  bends, and palm muting are expressive/feel techniques where a positional
  animation **misleads** (a bend is a pitch you hear, not a fret you land). These
  stay `metronome`-kind (or, better, are practised as `loop-drill` on the user's
  own audio) with a written description and an optional reference. Recorded so a
  misleading "bend animation" is never built.

- **T8 — Pattern content is generic pedagogy, authored in-house.** A D-DU-UDU
  strum, a 1-3-4-2 spider, a I–IV–V progression are common-practice vocabulary,
  not anyone's protected expression — safe to encode. But all copy, diagrams,
  and the specific curated set stay ours (the content strategy,
  `docs/research/guitargearfinder-catalog.md`). No third-party exercises, TAB, or
  prose enter the payloads.

- **T9 — The seeded presets adopt kinds over time.** `PracticePresets` (ADR
  0046) currently seeds six `metronome` drills. Once a template exists, the
  matching preset gains a `kind` + payload (e.g. "Chord Changes" ships a real
  G–C–D progression, the strumming preset ships the sheet's pattern), under a new
  `practicePresetsSeeded.v2` key so the upgrade seeds cleanly without disturbing
  existing users' edited/deleted v1 presets.

- **T10 — Renderers draw from semantic `PocketColor` tokens only; never literal
  hex.** Every colour in a template view resolves through a semantic role
  (`practice` = content, `metronome` = clock, the loop/accent tokens = note
  state, the surface/ink tokens for chrome) — the same discipline
  `DesignTokens.swift` already enforces app-wide ("do not hard-code hex values").
  This is what makes a template **theme-agnostic**: it inherits light/dark (ADR
  0062/0063) and any future **swappable `Theme`** (the seam `DesignTokens.swift`
  anticipates — "each role becomes a `Theme` property; the current values become
  the 'teal' theme") for free. A renderer that bakes in a literal colour silently
  opts out of theming and is a review-blocker. Two down-to-earth rules that follow:
  a strum down/up-stroke, a lit fret, a current-chord highlight all read via
  *roles* that already differ per appearance; and a template must clear contrast
  on **every** theme's ground, not just near-black (the ADR 0063 wash-token lesson
  — a low-opacity accent that reads on dark can vanish on cream).

## Build order

1. **`strumming`** — self-contained, the visual is already designed (the
   down/up arrow lane), and it validates the whole template mechanism (kind +
   payload + renderer switch + pure slot-timing) on the simplest case.
2. **`fretboard`** *(implemented 2026-07-05)* — the largest family, and the **same
   renderer** as the tab→fretboard feature
   (`docs/research/feasibility-tab-to-fretboard.md`, Phase R) and the future preset
   guides. Build the animated fretboard once, reuse it three ways. Landed as
   `FretboardDrill` (pure timing math) + `FretboardGrid`/`FretboardView` (the skin),
   with `.scales`/`.picking`/`.legato`/`.fingerstyle`/`.warmup` templates all pointing
   `renderer` at `.fretboard`, and a seeded "Chromatic Warm-up" preset (v3 batch). The **authoring editor** followed in the same body of work
   (`FretboardDrillEditor`): the "steps lane + tap-to-place" model — a subdivision
   segmented control (¼/⅛/triplet/1⁄16, re-gridding via `resized`), a slot strip, an
   interactive board that writes the selected slot via `replacingNote`, and a
   fret-position window so drills can sit anywhere on the neck. With an editor in hand,
   a fretboard-family template now seeds a `defaultFretboardDrill` (spider-walk canvas)
   at creation — the inverse of the renderer-only slice, where a payload-free family
   template deliberately fell back to the metronome. The host sheets pick the editor via
   `ExerciseTemplate.bespokeEditor`.

   - **Authoring by generation, not placement.** The tap-to-place grid above makes the
     player do the teacher's job — hand-place every note — and device testing found it
     fiddly with a confusing up-front subdivision control. The pivot: **you declare the
     *shape* and the app generates the notes.** A `FretboardRun` recipe is a *movable*
     finger pattern — finger numbers (`1-3-2-4`) anchored to a **base fret**, travelling a
     **string span**, optionally **up and back** — expanded (pure) into the same
     `FretboardDrill` the renderer plays; change the span and the whole run re-generates,
     nothing is dragged. `FretboardRunEditor` skins it, with a **live `FretboardDrillPreview`**
     (self-driving clock, no engine) so the run is visible before it's saved, and the
     subdivision demoted to an "Advanced" disclosure (default eighths). The payload is a
     discriminated `FretboardContent` (`.run` | `.custom`) so the generative editor and the
     grid coexist on one blob; `Exercise.fretboardContent` best-effort decodes a legacy
     bare-`FretboardDrill` blob into `.custom` for back-compat. **Editors are now
     template-specific, not merely renderer-derived** (`bespokeEditor`: `.strumming` /
     `.run` / `.scale` / `.fretboardGrid` / nil): Warm-up/Picking/Legato/Fingerstyle declare
     a run and seed a real chromatic warm-up at creation (`defaultFretboardContent`).

   - **Scale library (Slice 2, landed) — generated, not hand-drawn.** Scales are *picked*, not
     placed: a `GuitarScale` is just an **interval formula** (e.g. major `0 2 4 5 7 9 11`), and a
     `ScaleRun` recipe (scale + root + **position** + **octaves** + up-and-back + subdivision,
     `FretboardContent.scale`) **generates** the notes onto the neck — so every scale is correct
     by construction and a new scale costs one line. The generator is a **four-fret hand box**: it
     starts on the position's tonic and climbs scale tones, moving to the next string whenever the
     next tone would leave the box the current string opened on. Notes-per-string therefore *vary*
     the way a real CAGED shape does (the A-major E-shape is 2·3·3·3·2·2, not a flat count) — the fix
     for boxes with a fixed per-string count "falling apart" past the first octave (the blues, which
     is a pentatonic-plus-tritone, and the diatonic scales). **Positions** (1…`positionCount`, one per
     scale tone — 5 for a pentatonic, 7 diatonic) climb the neck by anchoring on successive scale
     tones; **octaves** (capped at 2) trim the run root-to-root. `ScaleRunEditor` is menus + a
     position stepper + an octave toggle over a live preview. Correctness is guaranteed by a test
     asserting every generated run (all scales × positions × octaves) is in-scale, strictly
     ascending, and spans exactly the requested octaves (count `= octaves × scaleSize + 1`) — the
     net that makes generation safe (T8: common-practice vocabulary, in-house). First set:
     minor/major pentatonic, major, natural minor, blues; a seeded "A Minor Pentatonic" ships (v4).
     The tap-to-place grid (`.fretboardGrid`) is **retained as the general custom escape hatch**,
     though no template selects it by default now.

   - **Arpeggio library (Slice 3, landed) — its own category, same boxes.** Arpeggios are a *separate*
     template (`.arpeggios`) so the option lists stay short, but they generate from the identical five
     `CAGEDShape` boxes: `ArpeggioQuality` (major, minor, maj7, min7, dominant 7) is an interval
     formula plus the *relative major* whose box it borrows, chosen so every chord tone is diatonic to
     that major (major/maj7 → 0; minor/min7 → +3; dominant 7 → +5, its V7 parent), and `ArpeggioRun`
     places the box and filters it to the chord tones — the box+filter generator (`CAGEDShape`) is now
     shared by scales and arpeggios. `FretboardContent.arpeggio`, an `ArpeggioRunEditor`, and a seeded
     "A Minor 7 Arpeggio" (v5).

   - **Chords (Slice 4, landed) — its own renderer, and triads fold in.** Chords are their own
     category (`.chords` → a new `.chords` renderer). The unit is a shared **`ChordVoicing`** — a
     per-string fret geometry (`nil` muted, `0` open, `n` fretted), pure and SwiftUI-free — drawn by a
     standard **vertical** `ChordDiagramView`. This is a **deliberate divergence** from the original
     plan below (§2's "a chord diagram rides on the fretboard board"): a chord *diagram* is oriented
     and read differently from the horizontal walking board, and changing chords is a slow per-bar
     event, not a walking highlight — so it earns its own surface rather than reusing `FretboardView`.
     The payload is a **`ChordProgression`** (an ordered list of `ChordChange`s, each a voicing held for
     a number of beats) with the same pure `activeIndex(atBeat:)` wrap/count-in math as `StrumPattern`.
     `ChordChangeView` shows the current chord large with the next previewed, swapping on the beat; it
     is **not** gated by the animate preference because a per-bar change is content, not flashing
     decoration. It **anchors the progression to the first musical downbeat** (the beat the surface
     first mounts, once `automatorCountdown` clears) rather than the engine's absolute `currentBeat`,
     because `currentBeat` counts *through* the count-in — otherwise a 4-beat count-in would eat the
     first chord's bar. (Strumming/fretboard hide this by luck, their cycle == one bar == the count-in;
     a multi-bar progression doesn't align, so it must anchor explicitly.) Each diagram carries a
     **Roman-numeral badge** from a pure `RomanNumeral` table against a `keyRoot`/`keyIsMinor` on the
     progression (player-set or inferred from the first chord); chord case comes from the voicing's own
     quality. Finger numbers are **not** drawn on diagrams (noise at that scale). An in-house
     `ChordVoicing.library` (open shapes, sevenths, two barre forms, two triads), a
     `ChordProgressionEditor` (a thin skin over the pure append/replace/re-beat/remove helpers + a key
     picker), and a seeded "Pop Changes — G · D · Em · C" (v6). **A triad is just a three-note voicing**
     (`isTriad == pitchClasses.count == 3`), so the earlier **CAGED + triads** category is retired into
     Chords rather than built as a parallel axis.

   - **Fretboard polish (Slice 5, landed) — inlay dots, CAGED-shape labels, a one-shot preview.**
     `FretboardGrid` draws the standard position-marker dots (single at 3·5·7·9·15·17·19·21, double at
     12/24) for whichever fall inside the visible fret window — a pure orientation cue, no new model
     state. `CAGEDShape.shapeLetter` (E/D/C/A/G) is surfaced on `ScaleRun`/`ArpeggioRun` and read in
     their editors' caption ("E shape · 1 of 5 · fret 5") instead of a bare "Position 1" — this is the
     fix for the numbering mismatch noted earlier (our fixed E-shape-first index vs. the classic
     minor-pentatonic box order a player already knows). A **`FretboardPlayOnceButton`** sets a
     `playOnceToken: Date?` that `FretboardDrillPreview` measures one cycle from (via `.task(id:)`,
     duration = `drill.lengthInBeats` at the preview tempo) independent of the `exerciseAnimates`
     toggle — and, deliberately, **not gated by Reduce Motion either**: a single pass the player just
     asked for is a different thing from sustained flashing, so "watch it before you save" survives the
     animate-off default. Wired into the Scales and Arpeggios editors (the two that already carry the
     Display-menu control row); the generative-run editor (warm-up/picking/legato/fingerstyle) and the
     custom-grid editor have no Display row of any kind yet, so they were left as a **noted gap**
     instead of open-coding one in passing.

   - **The noted gap closed.** `FretboardRunEditor` (warm-up/picking/legato/fingerstyle) gains the same
     `displayOptionsControl` row as Scales/Arpeggios — `FretboardPlayOnceButton` + `SoundPreviewButton`
     + the Labels/Animate menu — unchanged otherwise. `FretboardDrillEditor` (the tap-to-place custom
     grid) gains the row too, plus a `FretboardDrillPreview` above its placement board: the board itself
     already shows *where* a hand-placed note sits, but had no way to show *when* it sounds relative to
     the others, so "watch it before you save" reaches the one editor that never had it. Deliberately
     not layered onto the interactive board's own cells (note captions there would fight the
     selection/placement affordances already living in that space).

   - **Watch supersedes the per-editor Animate toggle.** Every fretboard-family Display menu (Scales,
     Arpeggios, the run editor, the custom-grid editor) carried an **Animate** toggle bound to the same
     `exerciseAnimates` `@AppStorage` key surfaced in Settings → Motion — a duplicate control point once
     `FretboardPlayOnceButton`/Watch existed, since Watch already answers "let me see it move once"
     without touching the persistent, off-by-default-for-photosensitivity preference. The toggle is
     removed from all four Display menus; the preference itself, and every surface that reads it
     (`FretboardView`, `FretboardDrillPreview`, `StrummingLaneView`, the strum half of
     `StrumChordsView`), is unchanged — Settings remains the one place to turn on continuous animation.

   - **Fretboard walks now always start on the lowest note, and the board no longer pops in (fix).**
     Two related problems on the live run board, both playback-phase (the generated *data* was always
     correct — `CAGEDShape`'s filter-then-sort puts the lowest-pitched surviving tone at index 0):
     - *Wrong start note.* `FretboardView` measured the walk straight off the engine's absolute
       `currentBeat`. A strum pattern is always re-gridded to exactly one bar so it happens to align
       with a one-bar count-in, but a scale/arpeggio run's length is explicitly **not** meter-bound
       (its own phrase length), so it rarely divides evenly into the count-in and the walk could enter
       mid-shape (sometimes on the high e). Fixed by pinning the origin to the beat the count-in
       *clears* (the first musical downbeat), so note 0 always lands there.
     - *Board pop-in.* The board was **replaced by the count-in beat dots** and then remounted when
       the music started, so the walk and the entire board arrived together as an abrupt pop. A first
       attempt only cross-faded that remount (`Group` → `ZStack` + `.transition(.opacity)`), which the
       user confirmed still read as a pop — because the real problem is the board *leaving and
       returning at all*, not the fade. The fix instead keeps the fretboard surface **present through
       the whole count-in** (`ExerciseTemplateSurface` no longer gates the fretboard branch on the
       count-in being over), sitting fully plotted but static; only the walk begins, one bar in. This
       is why the walk anchor moved from `onAppear` (which would now fire during the count-in) to an
       `onChange(automatorCountdown)` that fires the instant it clears — the view is mounted early but
       stays static until then. The strum/chord surfaces still remount after the count-in and keep the
       `ZStack` cross-fade; giving them the same always-present treatment is a follow-up (each needs
       the same count-in-clearing walk anchor). Extracting the renderer switch into its own
       `ExerciseTemplateSurface` (`ExerciseTemplatePreview.swift`) also relieved `ExerciseRunView.swift`'s
       file-length budget.
     - *Preview.* `FretboardDrillPreview`'s free-running (non-Watch) branch had the wrong-note bug too,
       against `Date.timeIntervalSinceReferenceDate` — same fix, anchored to the view's own `onAppear`;
       split into its own file (`FretboardView.swift` was over the 400-line budget).
     - *Root cause — the count-in was itself off by one (the deeper fix, ADR 0052).* Even anchored to
       "the beat the count-in clears," the walk still started a beat early, because *that beat wasn't
       the downbeat*. `run(ramp:)`/`startAutomatorRun()` captured `countInStartBeat = currentBeat`,
       but `start()` leaves `currentBeat` at the pre-first-beat `-1`, so a whole-bar count-in
       (`beats * countInBars`) elapsed one beat short — in 4/4 it counted `3·2·1` and engaged on the
       last beat of the bar, not the downbeat (and the same off-by-one in every meter, so 3/4 was
       broken too). Fixed by capturing the count-in's *first heard* beat (`currentBeat + 1`), and the
       boundary math is now a pure `countInCountdown`/`countInHasElapsed` pair with a unit test
       asserting the engage beat is `0 mod beats` for meters 2–7 — the "which beat does the first note
       land on" logic that silently mis-aligned everything downstream. With the count-in landing on the
       downbeat, the fretboard anchor above (and the chord/strum anchors) all resolve correctly.

   - **Strumming accents and mutes (Slice, landed).** The strumming template's `StrumSlot` grows from a
     bare down/up/rest enum into a **direction + accent** pair: `StrumDirection` adds a fourth case,
     `.mute` (a percussive, muted "chuck"), and `StrumSlot.accented` is an independent modifier — an
     accent marks *emphasis*, not a new direction, so it composes with down/up/mute the way a ">" mark
     floats over a stroke in real notation. Two gestures follow from that split: the editor's existing
     tap-to-cycle now steps **down → up → mute → rest**, and a **long-press** flips the accent on
     whichever direction is showing (composed via `LongPressGesture(...).exclusively(before:
     TapGesture())` rather than a `Button` + simultaneous gesture, which would double-fire). Landing on
     `.rest` always clears the accent (nothing to emphasize on silence) — enforced in `StrumSlot.init`
     so every construction path stays consistent. Both the live lane and the editor originally depicted
     an accent by weight/scale alone (`.heavy`, 1.15×); **on-device testing showed the haptic fired but
     the visual change didn't read at a glance**, so both now also draw the literal `>` mark above the
     stroke (opacity-toggled in a reserved row, so accenting never reflows the grid) — weight/scale
     stay as secondary reinforcement, not the only signal. `StrumPattern.currentVersion` bumps
     to **2**; `StrumSlot`'s custom `init(from:)` tries the current `{direction, accented}` object first
     and falls back to a bare direction string, so a pre-existing v1 blob (which could only ever contain
     `"down"`/`"up"`/`"rest"`) decodes straight through with **no store migration** — the decode-time
     upgrade T4 anticipated. Ships a seeded **"Strumming — Syncopated Mute"** preset exercising both
     (`practicePresetsSeeded.v7`).

   - **Strum & Chords — composing two existing templates, not a third timing model (Slice, landed).**
     A new `.strumChords` template/renderer plays a `StrumPattern` groove over a `ChordProgression`,
     both stored in one new `StrumChordSheet` wrapper (its own `version`, so the wrapper's own shape
     can evolve independently of the two payloads nested inside it). The live `StrumChordsView` stacks
     `ChordChangeView`'s chord layout over `StrummingLaneView`'s strum lane, and — the one new idea —
     both read off **a single shared beat origin**, captured once via the same "first post-count-in
     downbeat" `onAppear` anchor `ChordChangeView` already used, so a chord's hold and the strum
     pattern's wrap both measure from the same zero rather than the engine's absolute `currentBeat`
     (which counts through the count-in). Past that shared anchor the two surfaces stay **independent**:
     each wraps on its own `lengthInBeats`, and a chord change never resets the strum pattern's cycle.
     A coupling that *did* reset it was considered and rejected — it would need impure, stateful
     bookkeeping (tracking the beat of the last chord change) that neither sibling pure-timing model
     needs today, breaking the "pure timing math, thin-skin view" discipline (T5) for an effect the
     shipped seed gets for free: the **"Groove — Pop Changes"** preset pairs the folk D-DU-UDU pattern
     (one 4/4 bar) with the G·D·Em·C turnaround (one bar per chord), so the groove completes exactly
     once per chord *by construction* — a sheet whose lengths don't divide evenly simply drifts, which
     is an honest reflection of what the two models actually do, not a bug. The create sheet and the
     exercise detail sheet both author a sheet with the existing `StrumPatternEditor` and
     `ChordProgressionEditor` stacked in one section — no new editor UI, only new wiring.

   - **Exercise-audio seam (scaffold).** `ExerciseAudioEngine` (a `Sendable` protocol), an
     `AccompanimentSettings`/`AccompanimentStyle` shape, and a SwiftUI `\.exerciseAudio` environment
     value default to a `SilentExerciseAudio` no-op; a `SoundPreviewButton` reads `isAvailable` and
     reads "Sound soon" until a real backend is injected at the app root. The audio itself is deferred;
     only the boundary, settings shape and injection point are factored in now, so it slots in with no
     call-site churn.

   - **Grid narrowing.** The fretboard drills this serves are *even runs* (one note
     per subdivision), so `FretboardDrill` narrows T4's `{string, fret, beat}` event
     list to an evenly-gridded `[FretNote?]` with `notesPerBeat` (`beat = index /
     notesPerBeat`), `nil` = rest — reusing the exact wrap/active-index math proven for
     `StrumPattern` rather than a second timing model. Arbitrary-beat events are
     deferred until a drill needs an uneven rhythm; the in-band `version` lets that
     arrive as a decode-time upgrade with no store migration (T4). The display fret
     window is *derived* from the notes (min fretted → span, min width 4), so the
     payload stays lean.
3. **`chords`** — *(landed, Slice 4)* originally planned to ride on (2) as a fretboard subset;
   built instead as its own `.chords` renderer with a vertical `ChordDiagramView` over a shared
   `ChordVoicing`, because a chord diagram reads differently from the walking board (see the Chords
   slice note above). Triads fold in as three-note voicings.
4. **`flashcard`** — a different interaction (no metronome); deferred until an
   off-guitar practice surface is wanted.

## Consequences

- Additive schema only (`kind` with a `.metronome` default + optional
  `templatePayload`); every existing exercise runs exactly as today. Device-verify
  the migration before merge (the SwiftData migration rule).
- The `fretboard` renderer becomes a shared asset across three features
  (exercise templates, tab→fretboard, first-party preset guides) — build it as a
  reusable, pure-model-driven view, not an exercise-only one.
- Because every template obeys T10, **swappable themes and templates are the same
  bet** — each new template reskins under any theme automatically, and shipping
  themes never has to revisit the templates (see the backlog "swappable themes"
  note and the template-gallery preview, which reskins all five from one control).
- Exercise **creation** grows a per-kind payload editor (a strum-pattern editor,
  a fretboard-sequence editor). Deferred and sliced per template; the run-side
  renderer can land and be exercised by seeded presets before an authoring UI
  exists.
- Composes with routines (ADR 0066): a routine is a sequence of *typed*
  exercises, so each richer template makes routines richer for free.

## Alternatives considered

- **A `kind` enum with associated-value payloads in Swift, persisted by
  flattening each case's fields onto `Exercise`.** Rejected — every new template
  adds columns to the shared `Exercise` table, most null for most rows; the blob
  keeps template data self-contained and the core model lean.
- **A child `@Model` per template kind (relationship from `Exercise`).**
  Rejected per T4 — relational machinery for data that is never queried
  relationally.
- **A single generic key-value payload the renderers interpret.** Rejected —
  loses compile-time typing of each pattern; a typed `Codable` struct per kind
  keeps the pure timing math checkable.
- **Rendering templates on the waveform/loop screen instead of the exercise run
  screen.** Rejected — exercises are audio-free click drills (ADR 0043/0046); a
  template is their content surface, and the run screen is where they're played.
