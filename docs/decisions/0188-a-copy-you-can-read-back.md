# ADR 0188 — a copy you can read back, and a routine you can hand over

- **Status:** Accepted — **all three slices built** (S1 and S2 2026-09-03, S3 2026-09-03
  `pocket-295-restore-an-archive`). Three slices (S1–S3), each independently shippable. **S1 and S2
  are additive-only and touch no existing row**; the archive door in S3 is the one that reads a file
  the app did not write in this installation, and it was deliberately last. **S3 corrected two things
  in the text below — D7's attachment rewrite and an unstated fact about song audio — and both
  corrections are recorded in its slice note rather than edited silently into the decisions.**
- **Date:** 2026-09-03 (`pocket-293-import-both-doors`)
- **Amended by:** ADR 0398 (A drill you send carries your tempo, 2026-12-24) — **D5**: the tempo a drill is practised at
  crosses, as a number to start from and not as a measured one. No rating, history or take crosses, as before.
- **Amended by:** ADR 0395 (Loops you're sent can go on the song you already have, 2026-12-24) — **D1**: an id in a file
  may be compared with the library's, to choose what to ask. It's still never written, and what lands still has ids of its
  own. **D6** stands.
- **Amended by:** ADR 0393 (A routine you were sent is yours to read, 2026-12-24) — **D9**: a routine's preview lists its
  blocks, where it counted them. It's still shown before anything lands, and still says what won't play here.
- **Amended by:** ADR 0392 (A practice travels in a link, 2026-12-24) — **D3**: a file is no longer the only way a practice
  goes from one phone to another. D1, D2, D4, D5 and D9 hold for a link too. Debug builds only until Tomisin says so.
- **Amended by:** ADR 0236 — **D3**: a second file type, `.redmoonpack`, a zip for practice that
  carries audio (0236 D8). `.redmoonpractice` is unchanged and stays JSON, and its `kind` gains
  `song`. **D4**: with *Include the songs* on, song and loop blocks travel with their songs and bind
  to them on arrival (0236 D6); with it off they arrive as the placeholders below. The reason given
  below, that audio never leaves the device, no longer holds. D4's last paragraph, that no take
  crosses in a routine, stands. **D8**: the reader reads a second file we wrote, so the pack's zip
  method is part of its format too. D1, D2, D5, D6, D7 and D9 stand, and the received song's uids are
  minted fresh under D1.
- **Amended by:** ADR 0355 (2026-12-10) — **D3**: nothing writes a `.redmoonpack` any more. The type
  stays declared so one already sent still opens, for its practice and not its audio, and kind `song`
  now travels in a `.redmoonpractice`. **D4**: with *Include the songs* on, a routine's songs travel as
  records without audio and its blocks bind to them, so the reason given below, that audio never
  leaves the device, holds for this door again.
- **Amended by:** ADR 0356 (A file from a stranger, 2026-12-10) — **D1**: the receive door's distrust
  covers a file's values as well as its ids. Every number is held to the range its editor allows, and
  every list and piece of text to a length, before the preview reads it, and no file is read past
  16 MB. A value out of range is pulled back inside it, not refused. D2 to D9 stand.
- **Amended by:** ADR 0273 (2026-10-22) — **D3**: the door opens a third type, and the first the app
  doesn't own: `public.audio`, at `Alternate` rank, which lands as a song. The zip stays out of the
  Open-with list for the reason given below; audio passes the same test because every audio file is
  something the app practises with. **D9**: a shared audio file has no preview, because the player
  chose Red Moon in the share sheet. The rest stands.
- **Amended by:** ADR 0205 — restore hydrates snags onto the song and span changes onto the loop
  (0205 D3). D1's trust asymmetry, `SchemaVersionGate` and the raw-enum-column rule are untouched,
  and the receive door is unchanged: `SharedPractice` carries no loops, so there was no hole there.
- **Amended by:** ADR 0209 — the `.redmoonpractice` file gains its **second payload kind**, an
  exercise on its own (0209 D1), and the receive door branches on it (0209 D4). `RoutineReceiveHost`
  is now `PracticeReceiveHost` and `\.receiveRoutineFile` is now `\.receivePracticeFile`.
  **One decision here is reversed:** the Pro gate below runs *before* the file is read, and 0209 D5
  moves it *after* — an exercise's gate is asked per **template**, which is a fact inside the file,
  so the file must be read to know which question to ask. (Every template is Pro today, so the
  verdict is unchanged on every file that exists; the template-shaped question is kept for the
  free-tier seam.) A valid file walls exactly as it did; a corrupt or future-version file now
  reports itself rather than presenting a paywall for a file that was never going to open.
  **Everything else stands:** D1's trust asymmetry, D2's version gate (the number is deliberately
  *not* bumped for a new kind), D3's file type and its `Info.plist` declaration, D4's placeholders,
  D5's list of what a drill loses, and D9's preview-before-landing. The routine door behaves exactly
  as it did. This ADR's own note that a second kind would cost "a field now and nothing later" was
  checked by 0209 and held.
- **Amended by:** ADR 0210 — the archive gains three **optional** fields (`ExerciseRecord.folders`,
  `RoutineRecord.folders`, `PracticeArchive.folderMarkers`) and the restore mints `PracticeFolder`
  marker rows for the empty folders (0210 D8). Optional is load-bearing: a non-optional array would
  make every archive written before 0210 fail to decode outright. **Nothing here is reversed** — the
  version gate, the trust asymmetry, the skip-don't-merge restore rule and every existing record
  shape are untouched, and restored markers are deliberately *not* counted as rows so the plan this
  ADR shows the player still promises the same number. 0210's S2 will add the file's **third**
  payload kind, a whole folder; that is not built.
- **Relates to:** ADR 0181 (the export this closes the loop on — **amends its
  `CFBundleDocumentTypes` alternative, see D3**), ADR 0182 (the orphan sweep this must not trip,
  D7), ADR 0150 (take sharing, still parked — **D4 stays on 0181 §7's side of the line**),
  ADR 0090 (stable `uid`s, which become the join key here), ADR 0070 and ADR 0117 (a record, never
  a grade — the reason D5 drops mastery), ADR 0120 (one third-party dependency, pinned — the
  restraint D8 spends nothing of), ADR 0148 (Red Moon owns its song copies, which is why no audio
  crosses in a share), ADR 0151 (a take outlives its loop), ADR 0127 / 0177 / 0178 (the routine
  this hands over), ADR 0162 (the Settings hub), ADR 0165 (the manual quotes the app)
- **Schema:** **one additive optional attribute**, `RoutineItem.orphanLabel: String?`, added in an
  S2 follow-up (see S2's slice note). Everything else is unchanged: no relationship changes, no
  renames, nothing removed, and both doors write rows through the ordinary initialisers. It is the
  migration-exempt shape (optional, no declaration default — CoreData 134110, ADR 0012), so every
  existing block reads `nil`, which is the truth.

  **This line said "none" until 2026-09-03, and the change is deliberate rather than a drift.** The
  original was written to make the ADR safe to build under the schema freeze (2026-08-07), and it
  did — S2 shipped without it. What S2 then demonstrated is that "no schema change" bought its
  safety by *losing information the file already carried*: D4's placeholder label was shown in the
  preview and discarded on landing. The freeze forbids **destructive** model changes; an additive
  optional is what it explicitly permits, so paying one field is the smaller cost. See the
  Consequences on ending the freeze, which this does not do.

## Context

ADR 0181 shipped `Settings ▸ Your data ▸ Export` and said, in its own Consequences, that **export
without import is half a loop**. `docs/manual/privacy.md:36-38` says the same thing to the player in
as many words: *"The app cannot read an archive back in — it is a copy for you, not a restore."*

That sentence is the whole of this ADR's context. The machinery to read one is almost entirely
present and unused:

- `ArchiveBuilder.decode(_:)` already exists (`Pocket/Core/Export/ArchiveBuilder.swift:121-129`),
  carrying the fractional-seconds date strategy that Foundation's stock `.iso8601` would silently
  truncate. It is called only by tests, and its own comment says an importer was out of 0181's scope.
- `PracticeArchive.schemaVersion` is written into every archive and **read by nothing**
  (`Pocket/Core/Export/PracticeArchive.swift:31-33`). Its doc comment says it exists so that "an
  importer, whenever it is built, can tell what it is looking at instead of guessing from which keys
  happen to be present."

**But "import" is two jobs wearing one word, and conflating them is the mistake this ADR exists to
avoid.**

*Restore your own archive* is whole-library, and the file is trusted because you made it. *Receive
someone else's routine* is one unit, and the file is not trusted at all: it carries ids that mean
nothing here, blocks naming exercises you do not have, and references to audio that does not exist on
this phone. They share a decoder and almost nothing else.

The second one is also the one the product positioning actually asks for.
`docs/positioning.md` §5 argues the routine is what a teacher hands over, and §1's multiplier thesis
says a teacher handing over a session is the purest form of the product working. Today `Routine` has
no export, no import and no share, and `docs/backlog.md` has carried *"a routine cannot be given
away"* as thesis-critical since 2026-08-16.

## Decision

**Two doors, one decoder, and an asymmetry of trust that is the organising principle rather than an
implementation detail.**

### D1 — the trust asymmetry, stated once

Everything below follows from this table, and where a rule looks inconsistent between the two doors
it is this table being obeyed.

| | Restore your archive | Receive a routine |
|---|---|---|
| Who wrote the file | you | someone else |
| Scope | the whole library | one unit and what it needs to run |
| `uid`s in the file | **yours**, and meaningful here | meaningless here |
| On a `uid` that already exists | **skip it** — you already have this row | **mint a new one** — it is a different thing that happens to collide |
| Repeating the import | idempotent by construction | produces a second copy, on purpose |
| Destructive? | **no** | **no** |

The last row is the one that removes most of the risk in this ADR, and D6 argues it.

### D2 — `schemaVersion` becomes load-bearing, and this is its first reader

Both doors read `schemaVersion` before anything else and branch three ways: **equal** proceeds,
**lower** migrates (there is nothing to migrate at v1, and the branch exists so that the first time
there is, the door already has somewhere to put it), **higher** refuses.

A refusal names the cause in a sentence the player can act on — *this archive was made by a newer
version of Red Moon; update the app and try again* — rather than reporting a decode failure. A file
from the future is the one error case here that is entirely predictable and entirely the app's fault
to explain well.

### D3 — one file type for handing practice over, and it is declared

A shared routine travels as **`.redmoonpractice`**: plain JSON, the same record shapes as
`practice.json`, the same `schemaVersion`, plus a `kind` discriminator whose only value today is
`routine`.

**Why a `kind` rather than a `.redmoonroutine` extension.** `docs/backlog.md` describes the receiving
job as *"a teacher's routine, a friend's exercise"*. An extension that names the payload forces a
second file type, a second `Info.plist` entry and a second door the first time an exercise share
ships. A discriminator inside one type costs one field now and nothing later.

**This amends ADR 0181's last "Alternatives considered" entry, and should be read against it.**
0181 rejected `CFBundleDocumentTypes` on AGENTS.md's rule against capabilities the app does not
exercise. That rejection was right for what it was deciding and does not reach this case:

- 0181 was weighing **`UIFileSharingEnabled` plus `CFBundleDocumentTypes`** in order to write an
  archive into a browsable Documents directory. The objection was to *exposing the whole container
  to Files for the sake of one outbound file the share sheet could already deliver*.
- This ADR adds **`UTExportedTypeDeclarations` and `CFBundleDocumentTypes` only**, and **not**
  `UIFileSharingEnabled`. The container stays un-browsable. What is declared is one file type the app
  genuinely opens, which is precisely the capability AGENTS.md's rule protects: the app exercises it
  on every receive.

Without the declaration, a teacher's file cannot be opened by tapping it in Messages, Mail, Files or
AirDrop — and "the player must first know to go looking for it inside the app" is not a teacher
handing a session over. The in-app `.fileImporter` ships too, following
`Pocket/UI/ReferenceAttachmentPresentation.swift:111`, but it is the second door, not the only one.

`Pocket/Resources/Info.plist` is hand-maintained and XcodeGen is deliberately kept away from it
(`project.yml:61-65`); these keys are added there by hand, with the same care as the usage strings
already in it.

### D4 — what a shared routine carries, and what it must not

Reuses `RoutineRecord` / `RoutineItemRecord` (`Pocket/Core/Export/PracticeArchive+Session.swift`)
unchanged. On top of them:

| Carried | Not carried | Why |
|---|---|---|
| the routine: name, notes, blocks, order, reps, planned minutes, kind | `lastPracticed`, `isFavorite`, `presetSlug` | they are facts about the sender's practice, not about the routine |
| every **exercise** a block names, **inline** | `mastery`, `commandTempo`, `commandNotesPerBeat`, journal, takes | D5 |
| the block's `loopRunMode`, `recordsTake` | `canRecordTake`, `isOrphaned` | derived — ADR 0181 D3, and the reason is already written into `PracticeArchive+Session.swift:39-41` |
| a **named** placeholder for loop and song blocks | the loop, the song, any audio | below |

**Loop and song blocks cannot cross, and the file says so rather than dropping them.** A `loopUID` is
meaningless without the song that owns it — `LoopRecord` nests inside `SongRecord` and carries no song
key, and a loop's bounds are fractions of a song whose audio never leaves the device (ADR 0148, ADR
0181 D3). So such a block arrives as exactly what the app already knows how to draw: a block whose
unit did not resolve, `RoutineItem.isOrphaned` (`Pocket/Core/Models/Routine.swift:302-304`), which
the player is shown and can fill in with their own material. Silently dropping them would hand over a
routine that is quietly shorter than the one that was sent.

**No `Recording` crosses, ever.** ADR 0181 §7 keeps per-take sharing parked behind ADR 0150's
unresolved legal questions, and this ADR does not reopen them: a routine share carries no take audio
and no take rows.

### D5 — a received exercise arrives the way a duplicated one does

`Exercise.duplicated(named:)` (`Pocket/Core/Models/UnitDuplication.swift:68-94`) already drops
mastery, `lastPracticed`, `isFavorite`, `presetSlug`, journal entries and recordings. **A received
exercise takes exactly that path.** Inheriting the sender's measured command tempo would hand the
receiver a number ADR 0045 defines as *measured*, that they did not measure — a grade arriving with
someone else's name on it, which ADR 0070 rules out on the app's own side and should not permit
through a side door.

The teacher's *shape* crosses: the drill, the rhythm, the planned minutes, the notes. The teacher's
*achievement* does not.

### D6 — neither door destroys anything, and there is no "replace"

The obvious design for restore is merge-vs-replace. **This ADR ships only merge**, and the reasoning
is worth stating because it is what makes the rest cheap:

- The real restore — a lost phone, a new device — happens into an **empty library**, where merge and
  replace are the same operation.
- A restore into a populated library is the only case where they differ, and there "replace" means
  deleting rows the player did not ask to delete, from a file whose contents they cannot see first.
  That is the unrecoverable operation the schema freeze exists to prevent, arriving through a new
  door.
- Skipping a row whose `uid` already exists (D1) makes restore **idempotent**: running it twice
  produces the same library, which is the property that actually makes a restore trustworthy.

A player who genuinely wants to replace their library can delete it and restore into the empty one.
That path is two deliberate steps, both visible, and neither of them is this ADR inventing a
destructive button.

### D7 — the row is written before the file, and the sweep is why

ADR 0182's `OrphanSweep.run` builds its referenced set from **every row in the store**
(`Pocket/Core/Storage/OrphanSweep.swift:29-41`). A file written into `Recordings/` or `References/`
before its row exists is, for that window, an orphan by the sweep's own definition — and *Reclaim
space* is a button the player can press at any moment.

So: **write the row first, or write row and file in one transaction.** Never the file alone. This
applies to reference attachments on a restore and is the reason the leaf name has to be rewritten:
attachment files are `<uid>.<ext>` in one flat directory, so a preserved uid collides with an
existing attachment and a new uid means `attachmentFileName` is rewritten as the row is made.

*Since 2026-12-23 a restore writes the files out first, into its own folder in `tmp/`, and moves them in
after the rows are saved, so a phone with no room for them adds nothing (S3, below). A file still never
reaches `Recordings/` alone.*

### D8 — the zip reader is ours, and it only ever reads archives we wrote

`NSFileCoordinator` gives zip-**out** and has no read side; Foundation has no public unzip on iOS.
Two ways forward, and the third-party one is refused for the reason ADR 0120 already gives — Aptabase
is this project's one pinned dependency, and spending that restraint here would be the same bad trade
0181 declined for zipping.

So the archive door carries a **minimal reader scoped to archives this app produced**: stored and
deflated entries, no encryption, no spanning, no ZIP64. `libcompression` provides raw inflate.

This has a consequence that must be written down or it will be discovered the hard way: **the
export's zip method is now part of the file format.** ADR 0181 D5 chose `.forUploading`; changing it
is no longer an implementation detail, and the reader must be tested against a real archive the
current exporter wrote, not against a fixture.

### D9 — what lands is shown before it lands

Both doors present what they found before writing anything: how many of each kind, what will be
skipped as already present (restore), what did not resolve and will arrive as an orphan (receive).

A receive is one unit and its summary is small enough to read; a restore's is a count per kind. The
alternative — importing and then reporting — is the same information delivered after the point where
the player could have said no.

## Slices

**S1 — hand it over. Built 2026-09-03.** `Routine` → `.redmoonpractice`, `ShareLink` in the routine
detail screen's toolbar, the UTType declaration. Closes the *sending* half of `docs/backlog.md`
Routines item 4. No import yet, which means it is shippable and testable on its own: the file it
writes is the fixture S2 is built against.

**Two corrections this slice made to the text above, both worth reading:**

- **The document-type declaration is not part of S1.** `CFBundleDocumentTypes` declares the app a
  *handler* — it is what puts Red Moon in the system's Open-with list — and until S2 there is nothing
  behind that door. Shipping it here would advertise a capability the app does not exercise, which is
  exactly what AGENTS.md forbids and what D3 spends its length defending against. **S1 declares
  `UTExportedTypeDeclarations` only**; the handler declaration lands with S2, the code that honours
  it. This narrows D3's Info.plist change rather than reversing it.
- **D5's "exactly that path" is loose, and the tables are right.** `Exercise.duplicated(named:)`
  *keeps* `commandTempo` and `commandNotesPerBeat` — correctly, since a duplicate stays in the
  library that measured them. A share does not, so the built path is duplication's drops **plus**
  those two and `linkedSongIDs`, which is what D4's table and D5's own argument already say.

**One thing S1 deliberately does not carry, which this ADR did not decide:** references. Half of them
are attachments (ADR 0167 phase 2) whose bytes stay on the sender's device, and carrying only the
URL-backed half is a call D4's table does not make. `SharedPracticeBuilder` clears them in one line
that is easy to reverse once the call is made.

**S2 — receive one. Built 2026-09-03** (`pocket-294-receive-a-routine`). Both doors (tap-to-open and
`.fileImporter`), D5's duplication path, D9's preview. Closes practice-support item 2.
`SchemaVersionGate` is `schemaVersion`'s first reader and is shared with S3;
`ReceivedRoutineBuilder` is pure over `Data` and returns an uninserted `HydratedRoutine`, which is
the only reason the whole door is unit-testable (inserting a graph in the XCTest host traps).
`CFBundleDocumentTypes` lands here, as S1's first correction said it would.

**Five things this slice settled that the text above did not:**

- **D1's "mint a new one" costs no code at all.** `Exercise.init` and `Routine.init` assign
  `self.uid = UUID()` unconditionally, so the trust asymmetry is what the existing initialisers
  already do. There was nothing to write, and nothing that could be forgotten.
- **Enum columns are written raw, and the typed setters are the trap.** D5's "arrives the way a
  duplicated one does" reads as *call the same initialiser*, and doing that would have been a quiet
  data loss: only `RoutineItemKind`, `LoopRunMode` and `EntryKind` have an `init(raw:)`, while
  `ExerciseTemplate`, `Instrument`, `Subdivision` and `MetronomeIntervalUnit` resolve with a
  `?? default` **inside their getters**. A drill authored on a future template would have arrived as
  "Basic" carrying a `templatePayload` nothing can read — the exact loss `JSONValue` exists to
  prevent on the way out. Hydration assigns `templateRaw` / `instrumentRaw` / `subdivisionRaw` /
  `rampIntervalUnitRaw` / `kindRaw` verbatim instead.
- **The receiving side drops the sender's history again**, rather than trusting that
  `SharedPracticeBuilder` cleared it. D5 is written as a rule about what a share carries, and on
  this door the file may have been written by a hand, an older build, or one that has not shipped.
- **A fourth refusal exists that D2 and D9 did not name.** D2 covers the version and D9 covers an
  unknown `kind`, but a file can decode, agree about the version, name `routine` and carry none.
  That is `.incomplete`, with its own sentence — reporting it as corrupt would be a lie about a file
  that parsed. `ReceivedRoutine` holds a **non-optional** `RoutineRecord` so nothing downstream can
  re-ask the question.
- **A landed placeholder lost its label, and fixing it cost the ADR its "Schema: none".** D4's
  placeholder crosses in the file and is shown in the preview (D9), but a `RoutineItem` had nowhere
  to keep it: the block landed as `isOrphaned` reading *Unit removed*, so the player was told what
  it **was** only in the seconds before they added the routine. Shipped that way, parked as an
  additive field, and **taken off the park the same day** on the owner's call — the header's schema
  line and its reasoning are amended above.

  `RoutineItem.orphanLabel: String?` is written only by the receiving door and only onto a block
  that resolved nothing; `RoutineItemRow` reads it only while `isOrphaned`, so it cannot appear on a
  block that resolves. Nothing can go stale: an orphan block is inert everywhere in the editor and
  is never re-pointed at a unit, so it either keeps the label or is deleted. The caption splits with
  it — *Skipped — not on this device* for a block that arrived named, *Skipped — the unit was
  deleted* for one orphaned here. **Two facts that had been sharing one row.**

  It reaches two more places for reasons worth stating. `RoutineItemRecord` carries it, because a
  stored field absent from the DTO silently stops being backed up (ADR 0181's own Consequence) —
  and it is the only label source an archive restore will have, so S3 gets it free.
  `SharedPracticeBuilder.placeholder(for:)` falls back to it, so **forwarding** a routine somebody
  sent you keeps the labels instead of degrading them one hop at a time; a block orphaned by a
  deletion still has nothing to name and still gets no placeholder. The version was **not** bumped:
  `PracticeArchive.currentSchemaVersion` moves when a field changes meaning, not when one is added.

**And one thing S2 leaves for S3:** the "can't read an archive back in" claim turns out to live in
three places rather than the one this ADR's Consequences named. All three are still true after S2 —
they are about the archive — and all three are now listed there so S3 cannot fix one of three.

**S3 — restore an archive. Built 2026-09-03** (`pocket-295-restore-an-archive`). The zip reader, the
uid-skip merge, `Settings ▸ Your data ▸ Restore`. Closes *An importer to close the export loop*.
Largest, last, and the only slice that reads a zip.

**Two corrections this slice made to the decisions above, both worth reading:**

- **D7's attachment leaf-name rewrite belongs to the receive door, and does not happen here.** D7
  reasons that "a new uid means `attachmentFileName` is rewritten as the row is made" — and that is
  right *given a new uid*, which is what the **receive** door mints (D1). A restore preserves uids.
  So the leaf stays `<uid>.<ext>`, and a name that collided would mean a uid that collided, which the
  owner's skip has already handled by not building the row at all. Nothing was written to perform a
  rewrite, because performing one would have been the bug. **D7's other half applies in full and is
  what `RestoreCoordinator` is ordered around**: build, insert, save, *then* write files, because
  ADR 0182's sweep defines an orphan as a file with no row and *Reclaim space* is a button the player
  can press while a restore is running. Saving between the two closes that window rather than
  narrowing it. Note that the rewrite becomes real the day a *share* carries references — which D4
  leaves undecided — so D7 is not wrong, it is early.
- **Song audio was never in an archive, and this ADR never said so.** `SongRecord.audioFileName`
  names a file the export deliberately does not carry: the player's own imported media, which they
  still have, and which would multiply the size of a file whose point is the writing. The
  consequence for a restore is concrete and had to be surfaced rather than discovered — **every**
  restored song arrives with its loops, markers, tempo grid and notes and **no audio**, needing a
  relink (ADR 0152). `RestorePlan.songsNeedingRelink` exists so the preview says it beforehand.

**Four more things this slice settled that the text above did not:**

- **The archive door is the picker only, and that is D3's rule applied rather than an omission.** A
  `.redmoonpractice` file is a type this app owns and declares; an archive is a plain `.zip`.
  Declaring the app a handler for every zip on the phone would put Red Moon in the Open-with list for
  a folder of holiday photos — exactly the over-broad capability AGENTS.md forbids and that D3 spends
  its length arguing this ADR does *not* do. So restoring is something the player comes to
  `Settings ▸ Your data` to do, which is also the right weight for an operation that touches the whole
  library.
- **The raw-enum trap has a fifth site, and it is hidden behind a struct.** S2 named four columns
  whose typed getters resolve with `?? default`. `Song` has no such setter — it has something worse:
  `Song.init` takes a `SongRef` and writes `ref.source.rawValue`, and `SongRef.Source` resolves an
  unknown raw value to `.localFile`. So a source this build does not recognise is normalised *by the
  initialiser*, not by a setter, and `sourceRaw` has to be assigned afterwards like every other raw
  column.
- **The version is probed before the payload is decoded**, with a one-field `Decodable`. Decoding
  the whole archive and checking `schemaVersion` afterwards reads naturally and is wrong: an archive
  from the future decodes perfectly well — the fields it shares with this build are the fields this
  build wrote — so by the time the check ran, everything new in the file would already have been
  dropped.
- **The keys are read twice: once for the preview, once at the write.** The player can add or delete
  rows between seeing the summary and confirming it, and a key set carried over from the preview
  would duplicate a row that now exists or skip one that no longer does. The plan governs what the
  player was *told*; the store governs what is *written*, and D1's skip is what makes the two safe to
  differ.

**The door reads its own copy of the archive, not the file the player chose.** `.fileImporter` hands
back a URL behind a security scope that lasts for the call, and `ZipArchiveReader` memory-maps what it
opens — while a restore reads take audio out of that map *after* the player has confirmed, by which
time the scope is closed. So `inspect` copies the zip into `tmp/` under the scope and everything
downstream reads the copy, which is deleted whichever way the sheet ends. S2 does the equivalent by
reading a whole `.redmoonpractice` into memory inside the scope; an archive is as large as the library
it came from, so here it is a file rather than a `Data`. This also settles a question the sheet would
otherwise have had: **a restore writes the archive the player was shown**, not whatever is at that
path by the time they say yes.

**And the split is the same one ADR 0181 made, in the other direction.** Export reads the store on the
main actor and does the encoding, staging and zipping off it. A restore inverts that: the copy and the
inflate are detached, the plan and the insert are on the actor because they touch the store, and the
file write is detached again *after* the save — which keeps D7's ordering while stopping a library of
recordings from hanging the UI.

**Corrected 2026-12-23** (`pocket-582-restore-closes-itself`). As built, this door never worked: the
preview was a `.sheet` on the *Restore* section, SwiftUI gives that one presenter per row, and it closed
itself about a second after it opened, before anyone could confirm. No test opened it. The page presents
it now (`RestoreHost`), and `RestoreUITests` restores a copy from the tap to the receipt. The receipt also
counted reference pictures as recordings, because one pass writes both.

**And D7's order lost a recording that didn't fit.** The rows were saved, then the files were written, and
nothing said when one failed. Its take was in the library by then, so the next restore of the same copy
skipped it: the recording couldn't be brought back. An app closed while the files were being written left the
same thing. The files now come out of the zip first, into the restore's own folder in `tmp/`, and move into
the library after the save. If they don't fit, nothing is added, which is what *Couldn’t restore* already
said. D7 stands: no file is in the library before its row.

**Restore is deliberately not Pro-gated, and S2's receive door deliberately is.** That looks
inconsistent and is not:

- **Export is not gated** (`ExportSection` touches neither `isPro` nor `presentPaywall`), and gating
  the way back in when the way out is free would mean a lapsed subscriber could take their library
  out and not put it back — at the one moment a backup exists for.
- **Every entitlement gate in this app is at *read*, computed live from `isPro`** (ADR 0112, kept by
  ADR 0144 D3, enforced through `AccessPolicy`). A restored exercise is locked or unlocked by exactly
  the rule that governs one the player made, so a restore grants no access it did not already grant.
  There is nothing here to bypass.
- **Receiving is authoring; restoring is recovery.** S2 gated `receive` because it mints a new
  routine out of somebody else's file — new material, which is what Pro buys. A restore adds nothing
  the player did not already have; it puts back what they exported.

**And no analytics event.** ADR 0181's export emits none, and a restore emitting one would make the
inbound half of the loop measured and the outbound half not, for a pair of operations a player thinks
of as one thing. If the question *"do people ever restore?"* becomes worth answering, both ends
should be instrumented in the same change (ADR 0120's rule: no free `String` in an event).

**And one thing S3 could not settle: the schema freeze — now ADR 0189.** The Consequences below argue
this ADR makes ending it possible. Writing 0189 found that argument **stronger than the code
supports**, and the correction belongs here as much as there: a failed migration traps in
`.modelContainer(for:)`, so the app does not launch and this door is unreachable at precisely the
moment it exists for. The recovery is delete-and-reinstall, then restore into the empty library — D6's
two deliberate steps, arrived at from the other direction. That is a real improvement on "the library
is gone", and it is not "recoverable". 0189 replaces the freeze with criteria rather than lifting it.

## Alternatives considered

**Two ADRs, one per door.** Rejected in planning by the owner. They share a decoder, a
`schemaVersion` seam and one trust question that is only legible when both are on the page — D1 is a
table that cannot be written in either document alone.

**Ship replace alongside merge.** Rejected — D6. It is the only destructive operation either door
could perform, its real use case is indistinguishable from merge, and it would put an unrecoverable
button behind a file the player cannot inspect.

**Make the shared routine an archive-shaped zip.** Rejected: it would make S2 depend on the zip
reader that S3 exists to build, inverting the slice order for no gain. A shared routine carries no
audio (D4), so it has nothing a zip is for.

**Match a received exercise to an existing one by name and reuse it.** Rejected. Two exercises called
"Spider Walk" are not necessarily the same drill, and merging them silently rewrites the receiver's
own material — the exact non-additive behaviour D1 forbids on the untrusted door.
`RoutinePresets.makeRoutine` resolves seeded blocks by name (`RoutinePresets.swift:83-104`), but it is
resolving against exercises *it seeded itself* in the same pass, which is a different situation.

**A `.redmoonroutine` extension instead of a `kind` field.** Rejected — D3.

**Add a zip library.** Rejected — D8, on ADR 0120's grounds.

## Consequences

- **The schema freeze can end, and this ADR is the argument.** The freeze (2026-08-07) rests on "a
  bad migration is unrecoverable". 0181 made that false for anyone holding an archive; this makes it
  false for anyone who can *read one back*. The freeze is recorded only in memory and
  `docs/backlog.md:835` and has never been an ADR — **ending it is a separate decision and should be
  written as one**, not assumed to have happened here.
- **The "can't read an archive back in" claim lives in THREE places, not one**, and all three become
  wrong on the day S3 ships. This entry named only the first; S2 found the other two while checking
  whether it had falsified any of them (it had not — all three are about the *archive*, and S2 only
  reads a shared routine):
  - `docs/manual/privacy.md:37`
  - `docs/manual/reference/settings.md:134`
  - **in-app copy**, `Pocket/Features/Settings/ExportSection.swift:100` — the one a player actually
    reads, and the one no docs checklist covers.

  Fixing one of three is the likely failure, so S3 must change all three in the same PR. Nothing
  enforces this: `scripts/check-manual.py` has no rule naming these sentences.

  **Done 2026-09-03, all three in S3's PR.** The manual pages now point at
  `Settings ▸ Your data ▸ Restore`; `reference/settings.md` gained a *Restore* subsection describing
  the control, what it adds, and the two things it cannot bring back. The in-app footer says *"Restore,
  below, reads one back in"*. Still nothing enforces it — a fourth copy of the claim written tomorrow
  would go unnoticed the same way, and the honest guard would be a `check-manual.py` rule that names
  these sentences rather than a note in an ADR.
- **Every future `@Model` field is now an import decision as well as an export one.** 0181's
  Consequences noted a field added without a DTO field silently stops being exported; it will now
  also silently fail to restore. The mapping tests remain the only guard.
- **The app declares a file type for the first time.** `CFBundleDocumentTypes` is a submission-visible
  change and appears in App Store Connect. `UIFileSharingEnabled` is **not** added and the container
  stays un-browsable — nothing here should be read as a precedent for opening it up.
- **The export's zip method is part of the file format** (D8).
- **A shared routine is a new user-facing artefact with the brand rule attached.** The type
  description the system shows is *Red Moon practice*, never *Pocket*; the UTType identifier is
  derived from the bundle id and needs a line-scoped lint suppression where it is declared.
