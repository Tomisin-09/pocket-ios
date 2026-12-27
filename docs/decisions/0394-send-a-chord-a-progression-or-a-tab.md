# ADR 0394 — Send a chord, a progression or a tab

- **Status:** Accepted 2026-12-24. Tomisin approved the mock-up these were drawn on (*"I like these ideas"*, 2026-12-23).
  The calls below are the builder's, and Tomisin marked the ones put to them *Fine*. Built on
  `pocket-591-send-a-chord-a-progression-or-a-tab`.
- **Date:** 2026-12-24
- **Amends:** ADR 0209 — **D1**: a practice file can hold three more kinds. Its rule, that a new kind doesn't change the
  format's version, is why older builds still open everything else.
- **Amends:** ADR 0235 — **D8**: a tab written on the neck can be sent to another Red Moon, as well as exported. A song's tab
  still can't.
- **Amends:** ADR 0356 — **D7**: what a kept chord, progression or tab holds is held to its editor's range as it's read, as a
  drill's content is.
- **Amends:** ADR 0392 — **D2**: three more addresses, `/c`, `/p` and `/t`, and the words both ends know are remade with one of
  each in them. No release has sent a link, so nothing that was sent stops opening.
- **Amended by:** ADR 0415 (2026-12-26) — a metronome preset goes and arrives the same way. **D1**: a fourth kind in the file. **D2**: it
  has no version number, so it's checked by writing it again. **D4**: sending one and keeping one need the plan, and playing one is
  free. **D5**: it keeps its own name, as a chord does.
- **Relates to:** 0095 (the same chord twice), 0188 (what lands is a copy), 0205 (the records a backup writes), 0218 (a
  progression is written in a key), 0236 (naming a copy, and the artist name), 0263 (the Toolkit is free), 0391 (older files
  still open)
- **Schema:** none. `SharedPractice` gains three optional lists.

## Context

You can send a routine, an exercise and a song's loops. You couldn't send the three smallest things you make: a chord shape,
a progression, a tab. A tab goes as text or a PDF, which nobody can change or play from in Red Moon. *"Try this voicing"* is
the message a teacher sends most, and it was a screenshot.

## Decision

**D1. A chord, a progression or a tab goes in the file everything else goes in**, `.redmoonpractice`, as the record a backup
already writes. The sender's id and dates stay with them. Who it's from is shown before it goes, as it is for a song.

**D2. Red Moon never half-reads one.** A drill it can't read falls back to the plain metronome. A chord, a progression or a
tab has nothing to fall back to: it *is* its content. So one with a chord quality, a note, a rhythm or a neck this version
doesn't know is turned away with *"made by a newer version of Red Moon"*, and never drawn as something else.

That needs a rule from today, because this version will be the older one: **anything added later that changes what is read or
heard raises that content's own version number**, and a version above this build's isn't opened. A chord has no version
number, so a change to one would be a new kind.

**D3. Each is held to its own editor's range where it's read**: in the Toolkit, in a restored backup and in a file from
somebody else. Two of these stopped the app before: a tab with an enormous time signature as it was opened, and one with an
enormous fret whenever My tabs drew it. Nothing the editors make is changed. The longest tab taken is 5,000 notes and the
longest progression 500 chords.

**D4. One way to send, one preview, one way in**, for all three. You send a chord from its own screen, a progression from its
row or its screen, and a tab from its share menu, above **Plain text** and **PDF**. What arrives is drawn before it's added,
and a chord or a progression can be heard. All of it is free.

**D5. If you have it already, there's nothing to add**, and the preview says so. The same means the same content under the
same name, or under the name of a copy of it. Change anything and it lands beside yours:

- a progression or a tab as *Chorus idea - Ade copy*, the way a song does;
- a chord under its own name, because *Cadd9 - Ade copy* isn't a chord. My chords already holds two shapes under one name.

## Not chosen

- **Three file types**, one for each. One type with a kind inside it is what made this small.
- **Landing a routine's or a song's way, as a second copy every time.** A chord is small enough to be sent twice by mistake,
  and My chords has always refused the same shape twice.
- **Sending a song's tab.** It's worked out from a recording (ADR 0150), and stays with whoever has the recording.

## Consequences

- An older version says it can't open the file yet, and still opens routines, exercises and songs.
- A tab with no strings saved can't be sent, and the menu leaves **Send this tab…** out. No release has written one, so
  only an edited or damaged backup holds one. Changing something in it and saving puts the strings back.
- The preview can come up over a song that's playing, or a run, or the metronome. **Hear** pauses it first.
- The site needs three more pages before links are switched on: `/c`, `/p` and `/t` (`docs/backlog.md`). Its privacy page has to
  name the three as things you can send by the release that has them, links or no links.
- Somebody else can send 5,000 notes, so a tab's rows are made as they scroll into view, in the preview and on the tab's own
  page (`TabRows`). All at once they held the simulator still for sixteen seconds. Elsewhere a drawing is one part of a card
  or a list, which has to know its height, and is made whole as before.
- Backing up is unchanged: the same records, and the check in ADR 0391 holds them.
