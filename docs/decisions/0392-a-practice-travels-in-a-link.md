# ADR 0392 — A practice travels in a link

- **Status:** Accepted 2026-12-24. Tomisin asked for *"making routines and exercises more shareable through links"* and approved
  the mock-up (*"I like these ideas"*). **The long link is theirs too**: *"Long, nothing stored"*, over a short one with the
  practice kept on a server. They marked the calls put to them *Fine*. Built on `pocket-589-a-practice-in-a-link`, **on in Debug
  builds only** (D8): whether links go on in 1.7 isn't decided.
- **Date:** 2026-12-24
- **Amended by:** ADR 0415 (2026-12-26) — **D2**: a seventh address, `/m`, for a metronome preset.
- **Amended by:** ADR 0411 (2026-12-25) — *Not decided here* and *Consequences*: the app answers at `open.` too, so the page has a
  button that opens it.
- **Amended by:** ADR 0408 (2026-12-25, Proposed) — **D8**: sending is on in every build, and the switch is gone.
- **Amended by:** ADR 0398 (2026-12-24, Proposed) — **D3**: a drill arrives at the tempo the sender practises it at, so that no
  longer makes the minutes differ. A warm-up they moved by hand does, and a block whose song stayed behind.
- **Amended by:** ADR 0394 (2026-12-24, Proposed) — **D2**: the addresses `/c`, `/p` and `/t`, and the words both ends know
  remade with one of each, before any release had sent a link.
- **Amends:** ADR 0188 — **D3**: a file is no longer the only way a practice goes from one phone to another. Its trust rules
  (D1, D2), what is subtracted (D4), D5 and D9 hold for a link too.
- **Amends:** ADR 0209 — **D3**: while links are on, the share control in *Exercise details* is a menu.
- **Amends:** ADR 0236 — **D1**: *"No import from a link"* is about media, and a practice link carries none. **D6**: a routine
  with no songs opens the send screen while links are on. **D7**: so its artist name can travel, since a screen shows it first.
- **Amends:** ADR 0355 — **D2**, **D3**: a second carrier beside `.redmoonpractice`. D1 stands: no audio, ever.
- **Amends:** ADR 0356 — **D3**: a link has a cap of its own. D6 stands (*"Red Moon reads files; it doesn't host them"*), and is
  why nothing is stored here.
- **Relates to:** 0064 (Red Moon hosts nothing people make), 0205 (the archive's format), 0263 (what waits for the plan), 0306
  (the website's own branch), 0382 D7 and D9 (the precedent for *Debug until Tomisin says so*), 0387 (what a link does to
  what's open)
- **Schema:** none. `SharedPractice` gains one optional field, `minutes` (D3).

## Context

Handing someone a routine takes a file: they get an attachment, and a phone that knows what to do with it if Red Moon is on it.
In a chat app a file is a grey box with a strange name. A link is a line of words anyone can tap, and it can say what it is
to somebody who hasn't got the app.

Two ways to make one were put to Tomisin. **A short link** needs the practice kept on a server of ours, which makes Red Moon
the host of whatever people send: someone has to keep it, delete it, take it down, and answer for it. ADR 0064, 0236 and 0356
each refused that. **A long link** carries the whole practice inside its own address. It's ugly to look at, and nobody has to
be trusted with anything.

## Decision

**D1. A routine, an exercise or a song's loops can go as a link, packed after the `#`.** A browser never sends that part to a
website. So nothing is uploaded, nothing is stored, and Red Moon keeps no copy.

**D2. The address.** `https://www.redmoonpracticestudio.co.uk/r#1<letters>.<checksum>`, with `/e` for an exercise and `/s` for a
song:

- `1` is the format. Another digit is a later one, and says to update the app.
- The letters are the same JSON a file holds, squeezed (raw DEFLATE) against a text both ends already have, an example of
  everything a practice is made of: `practice-link-1.txt`. That's worth more than any shortening of names: *Open mic, Friday*,
  five blocks with a song, goes from 2,550 characters to 767. **From the first release that sends links, that file can never
  change**, or every link ever sent stops opening. A test pins it.
- A full stop every 100 letters. Apple's link finder gives up on a run of more than 300 and ends the link at the `#`: 1 of 13
  real addresses was cut that way before.
- The checksum is there because most damaged links still unpack to something. One changed character is refused, wherever it is.

**D3. It carries what the file carries.** The ids that only join one part to another are numbered, to save length. **The
routine's own id and its songs' stay whole**, because a link that's been sent can't be given one later, and it's the only way
a version sent back could be recognised. One thing is new, in links and files: `minutes`, about how long the routine takes,
which neither the words around a link nor a web page can work out for themselves. It's the receiver's figure and not the
sender's, so the words agree with the routine's own screen on the phone it lands on: a drill arrives without the tempo the
sender measured (0188 D5) and can take longer there, and a block whose song stayed behind takes no time.

**D4. A link is at most 1,800 characters.** With its words, that keeps the whole message under 2,000. Twelve drills fit, or a
song with thirty loops; three songs and ten drills don't. **What doesn't fit goes as a file, and the screen says so**, and says
when it would fit without its songs. The app reads links longer than it writes, so a later version can write longer ones.

**D5. *Send this routine* and *Send this song* start with **Link | File**,** Link lit each time they open. The choice isn't
remembered: the reason to pick File is this routine or this person, and a remembered File would quietly hide the new way. A
routine with no songs comes to the screen too, for that choice. An exercise gets a menu, *Send a link* and *Send a file*, since
nothing about it can be left out and no name goes with it.

**D6. One door.** A link ends in the same reading, limits and preview as a file, and says no in its own words: *Part of this link
is missing. Ask them to send it again.*

**D7. What a link can't promise.** Anyone who has it can read what's in it: whoever it's forwarded to, and the chat service that
carried it. It can't be taken back. It holds what a file holds, descriptions and artist name included. So the page it opens on
must load nothing from anyone else, because any script there could read it.

**D8. Sending is on in Debug builds only.** A link needs the page it opens on to be live, and Red Moon needs Apple's leave to open
it from Messages. Until both are so, a link somebody sent would open a missing page. Reading one works in every build, and can't
be reached until then. The steps are in `docs/backlog.md`, *Links: switch on*. Switching it on amends this record.

**D9. *Send this routine* now says that descriptions go.** This reaches everyone, link or no link. The screen listed *Your notes*
under **Stays with you**, but the routine's own description and each exercise's have gone with it since ADR 0188 D4. It now says
so under **Goes with it**.

## Not chosen

- **A scheme of our own, `redmoon://`.** Any app can claim the same one, Safari asks before opening it and shows an error where
  the app isn't, and once links use it, it can't be taken back.
- **Short names for the 130 fields.** They'd save 8 to 21 % and cost a second name for each, in the app and on the page, for ever.
- **Apple's Compression framework.** It can't be given a text to start from, and it reports a clean end whatever follows the data.
- **Remembering Link or File** (D5).

## Not decided here

- **A link that arrives with a sheet or a cover already open.** Its preview is a sheet of the app's root, as a tapped file's is.
  Decided since, in 0406 D5: it waits until what's open has been closed.
- **A second address, such as `open.`**, so a button on the page can open the app. Safari keeps a link to the site it's already on.
  Decided since, in 0411: there is one, and only the button uses it.

## Consequences

- **Nothing on a Mac can say how a chat app treats an address this long.** Real phones have to, before this is switched on.
- Someone who gets the app from the page has to tap the link again: nothing carries it through the App Store. (Since 0411 they can
  go back to the page and tap its button instead.)
- A new kind of thing to send has to choose a page before it compiles (`SharedPracticeKind.linkPath`).
