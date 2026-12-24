# ADR 0339 — An exercise can be renamed from its details

- **Status:** Accepted. Built on `pocket-513-exercise-rename`.
- **Date:** 2026-12-05
- **Amends:** ADR 0077 — the ⓘ sheet's editable fields were the description and mastery. The **name**
  joins them, committed on Done the same way (D2). The sheet still edits neither tempo nor content.
  ADR 0258 D4 — the Exercise ⓘ's **About** gains the name as its first row, as Edit loop's already
  has. The five categories, their order and the rows behind them are unchanged. ADR 0209 D3 — the rule
  that a drill shared mid-edit carries what the screen says now covers its name as well as its
  description (D3). Sending stays ungated.
- **Relates to:** 0038 (a journal entry keeps the name it was written under) · 0334 (a new drill's
  suggested name, and the trimming Create already does) · 0057 (the one write path, which a rename
  doesn't touch: it isn't tempo).
- **Amended by:** ADR 0400 (2026-12-24) — **D1**: while something in it isn't kept yet, *Cancel* has the share control's place,
  and it asks. **D3**: so a drill can't be shared mid-rename any more, and what goes is what's kept.
- **Schema:** none. `Exercise.name` is the same `String`; only where it can be changed is new.

## Context

Tomisin's 12-05 phone notes: *"we don't have the option to rename exercises, we should tweak that as
well. And maybe centralise the title in the edit sheet."* A drill's name was set once, on the New
exercise form, and nothing could change it afterwards. The manual already said otherwise: the seeded
drills are *"ordinary drills: rename them, retune them…"*, and *"the name, description and song links
live on the ⓘ detail sheet"*. The sheet only showed the name, in its bar.

The two notes were one problem. The bar put the name in the title, with Share and Done both trailing,
and an inline title can't centre beside two trailing items: a long name like *Pivoting Exercise 1b*
slid to the left. Asked whether to centre the name or a generic title with the name in the sheet,
Tomisin answered "whatever's easiest". The mockup's version is easiest, and it is also the one the
other details sheets already use.

## Decision

### D1. The bar says *Exercise details*, between Share and Done

The title is *Exercise details*, as Song details says *Song details*. Share moves to the leading side
and Done stays trailing, so the title centres. The drill's name is on the sheet, not in the bar.

### D2. The name is About's first row, kept on Done

A clearable field holding the name (*Exercise name*), as Edit loop's About starts with the loop's
name. Like the description, it is held on the sheet and written on **Done**, so opening and closing
the sheet never writes. `ExerciseRename` holds the rules, which are unit-tested:

- **Trimmed**, as Create trims a new name.
- **Never empty.** An emptied field keeps the old name: a drill is always called something, since the
  library sorts by it, a routine block reads it and the share sheet titles the file with it. The
  footer says so while the field is empty (*A drill needs a name: Done keeps "Spider Walk".*). While a
  rename is in hand it says *The new name is saved when you tap Done. Routines that use this drill
  show it too.* Otherwise About keeps its own footer.
- **Not unique.** Duplicate already makes two drills with one name, and a rename adds no rule a new
  drill doesn't have.

A freeform drill's Instructions and click stand where About would (0258 D4), so its name gets an
About of its own above them, holding only the name.

**What follows the new name:** everything that reads the drill: the library, the run screen, a
routine's blocks (a block holds the drill itself; `orphanLabel` is only for a block that arrived
without its drill). **What keeps the old one:** a journal entry's `SessionUnitRef.title`, written when
the practice happened (0038). That is what the drill was called that day.

### D3. A drill shared mid-rename carries the name on screen

ADR 0209 D3 passes the description on screen to the share, because the file would otherwise hold the
text the sender just replaced. The name has the same shape now, so the same rule:
`SharedPracticeBuilder.exercise(_:appVersion:name:notes:)` takes the name on screen
(`ExerciseRename.onScreen`: the field, or the stored name while it's empty), and the share preview
and the file name use it too.

## Consequences

- The manual's claim that a drill can be renamed on its ⓘ sheet is now true. The reference page for
  the run screen gains the name in About.
- Two UI tests found the sheet by the drill's name in its bar. They now look for *Exercise details*
  and read the name from the field. A third, `ExerciseRenameUITests`, makes its own drill and renames
  it, rather than a seeded one other classes find their rows by.
- Nothing is stored differently, so an older build reads a renamed drill as a drill with that name.
