# ADR 0391 — A check that older files still open

- **Status:** Proposed 2026-12-24. One of the backlog picks Tomisin put in this round of work. Built on
  `pocket-588-older-files-still-open`.
- **Date:** 2026-12-24
- **Amends:** ADR 0205 — D5's rule, that a field added to the archive must be absent-tolerant, is now held by a script
  as well as a comment. The rule itself and its named overloads are unchanged.
- **Amends:** ADR 0212 — its Consequences say *"Nothing mechanical catches an additive field declared the wrong way"* and
  that a check *"is not built here"*. It's built here. D3's two shapes, `Optional` for a scalar and a named overload for a
  collection, stand, and are what the check asks for.
- **Relates to:** ADR 0165 (the manual's check, whose wiring this copies), ADR 0133 (why a check goes inside the required
  job), ADR 0236 and ADR 0356 (the file one player sends another, which this also covers)
- **Schema:** none.

## Context

Swift's own decoder ignores a property's default. Add `var things: [Thing] = []` to a record today and every file written
yesterday throws `keyNotFound`, which fails the whole backup and not one row. The rule against it was a doc comment in
`ArchiveCoding.swift`. No test of ours could show a field that broke it, because a file written and read in the same run
always has the key.

It has happened once: `ReferenceLinkRecord.attachmentFileName` arrived as a plain `String` on 2026-09-01 and stopped being
required on 2026-09-10. A backup from before the first of those couldn't be opened by any build between them.

The check ADR 0212 imagined, *fail on a non-optional with a declaration default*, turned out to be too narrow. It misses
`var thing: String` with no default, which is the likelier mistake: the compiler asks for a value and says nothing about
older files. It looks only in the archive's own files, while records live in others too. And it would fail on fifteen
properties that are right, since they were there in their type's first version.

## Decision

**D1. `scripts/check-archive.py` walks every type the app decodes and holds each property to one of three shapes:**
`Optional`; a collection with its own decoding overload; or a key the type has needed since the first build that wrote
one. It finds the types by looking for what is decoded, so there's no list of files to keep and a new record is found by
itself. Today that's 121 types and 324 keys.

**D2. The first version of each type is written down, in `FIRST_VERSION`, and a line in it never grows once its type has
shipped.** This is the only judgement in the script. It turns *has this got a default?* into the question the rule is
really asking: *was this key there from the start?* Adding a key to a shipped type's line would make the check pass and the
fault ship, so the table's comment and the failure's own words both say not to. A new type gets a new line, in the commit
that adds it, and the script prints the line to paste. Every key in it today was checked against its type's first version
in git, across the 434 commits on `main` that touched app Swift.

**D3. It fails on what it can't read.** It tests itself on 34 small samples before it looks at the app. Finding nothing to
check is a failure, and so is a type it can't find, a property whose type it can't tell, or a line for a type nothing
decodes. So are four ways of writing a type that it would otherwise read past: two properties on one line, an enum that
carries values and leaves its decoder to the compiler, a type that doesn't say it's `Codable` where it's declared, and a key
a hand-written decoder names other than as `.key`. The app has none of the four today. It counts each type's properties a
second time, by a method that knows nothing about braces or comments, and fails if the two disagree.

**D4. It runs always: in the pre-push hook above the tiers, and in CI as a step with no `if:` inside the required job**,
beside the manual's check and for its reasons. The hook's default tier runs no tests, so a unit test would first speak in
CI, after a build. It takes about a second and needs nothing but Python.

## Alternatives not taken

- **A test that decodes a file with each key taken out.** It needs somebody to write a full sample of every new type, which
  is the step that gets forgotten. The six tests that do it for the fields added so far stay: they prove the tolerance
  works, and this proves it was asked for.
- **A generic overload for every array.** ADR 0205 D5 refused it, and still would: it turns a damaged file into one that
  half opens.

## Consequences

- A field added the wrong way fails on the Mac that adds it, naming the file, the line, the type and the key.
- **It can't see** a key that keeps its name and changes its type, a stored word that's retired, an enum read strictly by
  Swift's own decoder, which fails on a case from a newer build (ADR 0242's lesson), or a key that a hand-written decoder
  hands to a helper to read. Those are still for a reader to catch.
- Two keys are younger than their type and are still right, because each is read only under a `kind` an older file can't have:
  `FretboardContent.triads` and `PieceLabel.notes`.
