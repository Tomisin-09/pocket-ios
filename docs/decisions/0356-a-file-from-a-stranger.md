# ADR 0356 — A file from a stranger

- **Status:** Accepted — decided by Tomisin on 2026-12-10, in conversation: *"if this becomes as
  widespread as I hope, I could see people sharing practice routine files on the internet for people
  to use."* Built on `pocket-530-a-file-from-a-stranger`, and shipped with ADR 0355 in PR #514.
  **Slice 2 (D7), 2026-12-11:** a drill's own content is held too, decided by Tomisin (*"let's close
  the drill templates gap"*), built on `pocket-531-drill-template-ceilings`.
- **Date:** 2026-12-10
- **Amended by:** ADR 0394 (2026-12-24, Proposed) — **D7**: a kept chord, progression and tab are held to their editors'
  ranges as they're read, as a drill's content is.
- **Amended by:** ADR 0393 (2026-12-24) — **D4**: a routine's preview gives the name without the build and the date when there
  is a name, and a routine you keep says *From Ade*, which is where it's from and not who wrote it. A name claiming to be Red
  Moon is still never shown.
- **Amended by:** ADR 0392 (2026-12-24) — **D3**: a link has a cap of its own, 256 KB unpacked, and the same limits on every
  value past it. D6 stands, and is why a link holds its practice and nothing is stored.
- **Amends:** ADR 0188 — **D1**: the receive door's distrust covers a file's **values** as well as its
  ids. Every number is held to its editor's range, and every list and piece of text to a length,
  before the preview reads it (D1, D2 here), and no file is read past 16 MB (D3). D2 to D9 stand.
  ADR 0236 — **D7**: the preview gives the sender's name as the sender's own word, not as a fact, and
  a name that claims to be Red Moon is not shown (D4 here). The rest of D7 stands.
- **Relates to:** 0064 (no hosting, and the moderation a social layer would cost) · 0355 (no audio
  travels, which is what makes a routine file safe to post in public) · 0273 (audio shared in from
  another app, which Apple's decoders read) · 0209 (the drill kind) · 0221 and 0226 (the hold ceilings
  reused here)
- **Schema:** none. No `@Model` changes and no change to `SharedPractice`'s fields.

## Context

ADR 0188 built the receive door for a file from someone you know: a teacher's routine, a friend's
drill. Once routines are posted on forums and in group chats, the file is from a stranger, posted
once and opened by many people. One bad file reaches all of them.

**Malware is not the risk.** A `.redmoonpractice` is JSON: names, tempos, loop positions. Red Moon
reads it as data and never runs anything in it, and iOS runs only signed code, each app in its own
sandbox. The risks are smaller and real:

- **A file that crashes or freezes the app.** Every number a received file carried was copied into
  the library as written. `Exercise.runShape` multiplies a hold by the bars in an interval with no
  ceiling, so `Int.max` in a file is an overflow, which Swift traps on. A beat map of a million
  beats, or a song ten to the three hundred seconds long, reaches code that sizes arrays and frames
  from it. Some screens guard what they read; nothing guarded the door.
- **A file read whole, whatever its size.** The pack capped its `practice.json` at 16 MB; the plain
  file had no cap, and `Data(contentsOf:)` reads every byte.
- **A file that pretends to be someone.** The preview said *Sent by Tomisin from Red Moon 1.3*, and
  both the name and the version are whatever the file says.

What 0188 already did stands, and this builds on it: every uid is minted fresh, the sender's history
is dropped even if the file carries it, the version is checked before anything is believed, and
nothing lands until the player taps **Add** on a preview. The pack's zip reader is bounds-checked,
refuses paths that climb out of their folder, and never unpacks audio (0355 D5).

## Decisions

### D1 — Every number is held to the range its own editor allows

At the door, in `ReceivedPracticeBuilder.evaluate(_:)` where both files meet, after the version gate
and before the preview or **Add** reads anything (`ReceivedPracticeLimits`). The rule is the one the
app's file naming already follows, an allowlist rather than a blocklist: **if Red Moon's own editors
can't make it, a file can't bring it in.**

| Value | Held to | From |
|---|---|---|
| Every tempo: current, target, reach, back-off, click, a song's BPM | 30–300 BPM | the tempo stepper (`bpmRange`) |
| Every loop speed | 25%–150% | the speed stepper (`TempoMath`) |
| A loop's start and end | inside the song, start before end | fractions of the song |
| A drill's holds | 1–1,000 bars | `RunShape.exerciseHoldCeiling` (0221 D3) |
| A loop's holds and reps a step | 1–32 passes | `RunShape.loopHoldCeiling` (0226 D3) |
| Rungs between two tempos | 0–6 | `CommandRamp.maxRungs`, which already plays more as that many |
| Beats in a bar · note value | 1–16 · 1, 2, 4, 8, 16 or 32 | the meters offered top out at 12/8 |
| Notes a beat | 1–8 | the subdivisions are 1–4 |
| A block's reps · minutes | 1–9 · 1–240 | the block's stepper · a ceiling |
| A loop automator's steps · loops a step | 1–20 · 1–16 | the automator sheet |
| A song's length · its times | up to 24 hours · inside its length | a ceiling |

A field the door never reads (the sender's mastery, their references, a loop's piece) is left alone,
since nothing past the door looks at it.

### D2 — Held, not refused; lists and text have lengths

A file that is not JSON, is too large (D3) or comes from a later build is refused whole, as before. A
value outside its range is pulled back inside it: a tempo of 400 lands as 300, a loop that ends before
it starts lands the right way round. So a file a later build wrote with a wider range, or one
somebody edited by hand, still opens, and what lands is always something the app could have made.

- **Lists stop at a length no real file reaches**: 100 songs, 200 drills, 200 blocks, 500 loops and
  500 markers a song, 50 tags.
- **Text is cut**: 200 characters for a name, title or label, 10,000 for notes, 60 for the sender's
  name. Control characters go, and so do the characters that reorder the text around them, which can
  make a name read as something other than what it holds.
- **What can't be cut is dropped whole.** A beat map with a beat outside the song, or more beats than
  the grid can draw (`BeatGrid.maxBeats`), is dropped: half a beat map would put every bar line after
  it wrong, and with none the song falls back to its tempo. A drill's template content or beat row
  nested deeper, longer or wordier than any template writes is dropped too, and the drill falls back to
  the plain metronome, as a drill with no content does.

### D3 — No file is read past 16 MB

A routine with every song it plays is kilobytes. A `.redmoonpractice` is read at most one byte past
16 MB, and one that goes past is refused with *This file is too large to be a Red Moon practice file.*
The size is learned from the file, not from metadata that may be missing. The pack's cap on its
`practice.json` is the same number.

### D4 — The sender's name is their word, not a fact

Nothing proves who wrote a file. The preview now reads *Sent from Red Moon 1.6.1 (15) on 10 Dec 2026 at
14:00. The sender gave their name as Tomisin.* *Sent by Tomisin* was the app vouching for a name it
can't check.

- **A name that claims to be Red Moon is not shown**, whatever its case, accents, spacing or
  punctuation. It's the one sender a stranger's file must never get to be. The file lands as if it
  carried no name.
- **The version must be a version.** It is printed after *Red Moon*, in the app's voice, so anything
  but *1.6.1 (15)*'s shape is dropped and the preview says *Sent from Red Moon on …*.

### D5 — Received text stays plain

No name, note or label from a received file is ever a link you can tap, and none is read as Markdown.
That is already true; this makes it a rule. A link you can tap in a stranger's routine is how phishing
would get in. Somebody can still type an address into a note; it reads as text.

### D6 — Red Moon reads files; it doesn't host them

Where people post routines (a forum, a Discord server, a group chat) is the host, and moderates what it
hosts (0064, 0236 D1). An in-app place to browse or search other people's routines would make Red Moon
the host of user-generated content: Apple's guideline 1.2 then asks for a way to filter objectionable
material, report it and block its author, and the UK's Online Safety Act puts duties on services where
users see each other's content. That is its own decision, not made here.

### D7 — A drill's own content is held where it is read (slice 2)

D1 held every field of a record, but a drill's **content**, its template's run, chords or strum
pattern and its beat row, was held by its shape only (D2). Each content type decodes its own, with
floors and no ceilings, and the drawn run and the strum and chord types with no floors either. What
that let through, read from the code (the endless loop also seen, in the fuzz test below):

- a generated run with a pass count of a trillion looped a trillion times when the drill was opened;
- a finger, anchor or climb near `Int.max` overflowed the addition before the fret was clamped, and a
  drawn note's fret overflowed working out its note name: both traps, so a crash;
- a chord held for `Int.max` beats overflowed the progression's length, and a beat grouping of
  `[Int.max, 1]` overflowed the sum that checks whether it fits the bar.

**So every content type is held to its editor's ranges** (`DrillContentLimits`), by D1's rule: frets
on a real neck, strings on the board, a run's passes to the editor's eight, a chord's beats to the
progression editor's sixteen, a Triads step's bars to the progression builder's eight, a note rate to
D1's one to eight, and each list to a length no editor reaches.

- **Where it is read, not where it arrives.** Every decode of a drill's content goes through two
  places, `Exercise`'s template accessors and `MetronomeSetup.decoding`, and both apply `held`. So a
  received file, a restored archive and anything already in a store are held alike. This is wider
  than D1, which holds only what comes through the receive door, and it is why the archive door's
  content no longer needs trusting (below). The bytes stored are left as they are; an editor that
  saves writes the held value back.
- **Never narrower than an editor.** Every range is an editor's own or wider, so a drill anyone made
  in Red Moon passes through unchanged: a test holds every starter and preset to that.
- **Kept whole or not at all, where a clamp would change the meaning.** A drawn run's note lengths
  and a beat row's grouping are each a list the app already ignores when it doesn't fit (the run plays
  the even grid; the meter plays its own grouping). One with a value outside its range is dropped,
  not clamped: a grouping of `[0, 7]` clamped to `[1, 7]` would fit a meter of eight it was never
  written for.

## Not decided here

- **Signed files for Red Moon's own routines.** A signature proves who wrote a file, not that it is
  safe, and needs keys this app doesn't hold. Worth it only if Red Moon publishes routines as files.
- **An in-app gallery** (D6).
- **The archive door.** *Restore your archive* stays trusted, as 0188 D1 decided: it is your own
  backup, and the app offers no way to restore someone else's. A drill's content from it is held
  since D7, as everything read is; the rest of an archive's records are not held by D1.
- **Audio shared in from another app** (0273) is decoded by Apple's own code. A malformed media file is
  the one route to an iPhone that malware has used, and the defence is keeping iOS up to date. The same
  file would reach the same code in Messages or Files.

## Consequences

- **A file a later build writes with a wider range lands held** to this build's. That is the trade:
  the app never holds a value its own screens can't show.
- **The manual changes** (0165): the receive preview's first sentence.
- **Tests:** `ReceivedPracticeLimitsTests` holds every range, the text rules, the name and version
  rules and the size cap. A file the app wrote passes through unchanged, and a hostile drill's run shape
  can be worked out without trapping.
- **Tests for D7:** `DrillContentLimitsTests` holds each case above through the real decoders and
  every starter and preset unchanged. `DrillContentFuzzTests` reads a seeded few thousand drills no
  editor makes through the same accessors and plays each the way its screen does. With `held` taken
  out of the accessors, the fuzz test's fretboard round looped without end and every hostile test
  failed: each now stops at its first failure, so a regression is a red, not a hang.
