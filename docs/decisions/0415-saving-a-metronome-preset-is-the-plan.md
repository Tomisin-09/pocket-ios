# ADR 0415 — Saving a metronome preset, and sending one, are part of the plan

- **Status:** Accepted 2026-12-26, from Tomisin's calls that day, finishing 1.7: *"with the metronome, I'm thinking the ability to
  save presets or exercises come as part of the paid planned... Maybe even make metronome presets shareable once they're on the
  plan? I was considering making chords and grooves part of the paid plan, but I won't, let me give something back to the
  community."* Offered four ways to do it, they chose saving and sending on the plan, in 1.7. The calls marked **mine** were made
  while building, for Tomisin to confirm or overturn. **Four were put to them on 2026-12-29 and came back unmarked, so they stand
  as built.** Built on `pocket-618-presets-on-the-plan`.
- **Date:** 2026-12-26
- **Amends:** ADR 0346 — **D6**: saving a preset and updating one need the plan (D1 here), and one can go in a practice file (D3
  here). Loading, renaming, deleting, backups and no limit on how many stand.
- **Amends:** ADR 0256 — **D11**: 0346's exception for presets goes; saving one is the plan. D8's promise isn't touched, since nobody
  has been sold it yet.
- **Amends:** ADR 0263 — **D1**: keeping what somebody sent you is free, and a preset is the one thing sent that isn't (D5 here).
  **D2**: a preset keeps, and saving one is behind the plan, an exception recorded as one, as the themes' is (D1 here). **D4**: the
  plan's page, Settings and Help name presets.
- **Amends:** ADR 0364 — its Consequences: presets don't stay free (D1 here). What one keeps, and how it loads, stand.
- **Amends:** ADR 0392 — **D2**: a seventh address, `/m` (D3 here).
- **Amends:** ADR 0394 — **D1**, **D2**, **D4**, **D5**: a preset goes and arrives as those three do, needs the plan to send and to
  keep, is checked by writing it again, and keeps its own name (D3 to D5 here).
- **Amends:** ADR 0396 — **D4**: Home's tile opens the Metronome as it was last played, as the widget does, not at 90 (D2 here).
- **Relates to:** 0043 and 0046 (the free-play metronome), 0170 (a song's tempo carried here), 0260 (*Save as exercise*, on the plan
  since), 0312 (a wall behind a tap on an open screen), 0353 (the band, kept as it's left), 0356 (a file from a stranger), 0393 and 0399 (a routine or an exercise you're sent is free to keep), 0405 (a click with no screen)
- **Schema:** none. `SharedPractice` gains one optional list.

## Context

A preset was free when it was a tempo and a bar. On 2026-12-06 Tomisin agreed to that *"if it's just basic"*, and 0346 D6 made it
free, for good. A week later a preset kept the whole band (0364): the drone, the chords, the groove and every level. It's now a
backing track of your own, built once and come back to, which is nearer to what the plan is for than to a tool you pick up.

The band's own notes had said so from November: *"Drone, grooves and chords are free; saving settings stays the Pro limit it is
today"* (`docs/backlog.md`).

**It has to be now.** Whatever is free at the first sale stays free (0256 D8), and 1.7 is the first version on sale. Nobody has
bought Red Moon, so nothing anybody was promised changes.

## Decision

### D1 — Saving a preset needs the plan

*Save as a preset*, and *Update* under a loaded one, draw a lock while the plan is off. A tap opens the plan's page in a sheet,
titled *Presets*, as a moon theme's does. Buying from it goes on to what was tapped: the preset's name, or the update, with
everything as it stood at the tap. *Not now* changes nothing.

- **What you have is yours.** Loading a preset, renaming it, deleting it, the whole-library export and a restore ask for nothing. If
  the plan ends, every preset made on it still plays.
- **The Metronome stays free**, with its grooves, its chords and its drone, all of their settings, the ramp and takes. That's
  Tomisin's call, against an idea of their own to put grooves and chords on the plan.
- **The rows beside it say so too** (**mine**). *Save as exercise…* and *Make exercise…* have needed the plan since 0260, and only said
  so once tapped. Beside a row with a lock they looked free, so they draw theirs.

### D2 — The Metronome opens as you last played it

At the tempo, the bar, the beat row, the subdivision and the swing it last played, and stopped. For everyone, but it matters most
without the plan, where there's no preset to come back to: it always opened at 90 in 4/4, whatever you'd left it on. The widget and
the Control Center button already brought it back (0396 D4, 0405), and this is the same value. The band was already kept as you leave
it (0353 D7), so the whole Metronome is now.

A song's tempo carried here opens at that tempo, in 4/4, as it did. One that has never played opens at 90 in 4/4.

### D3 — A preset goes the way a chord does

*Send this preset…*, in a preset's ⋯, opens the send screen a chord, a progression and a tab have (0394 D4): a link or a file, and
your artist name if you've set one, all shown before it goes. It needs the plan, as making one does. What goes is the record a backup
writes, made again from what the preset plays, with a new id and date.

- **A link has its own address, `/m`**, and the page there says the preset's name, its tempo and bar, and what plays.
- **It keeps its own name when it lands** (**mine**), beside one of yours with the same name if need be. A preset's name has 24
  characters to fit in on the Metronome, and *Slow shuffle - Ade copy* is 23. One you already have isn't added twice.

### D4 — One this version can't read whole is refused

Red Moon forgives what it doesn't know in a preset of your own: a chord it can't name plays as major and an unknown groove rests, so
the rest of the preset is kept. From somebody else that would be playing what they didn't send (0394 D2), and a preset has no version
number to say it's newer. So one that arrives is read, written again and compared. If a word, a switch or a setting in it doesn't come
back out, or its meter or its groove isn't one this version has, it says *made by a newer version of Red Moon*. A number out of range
is held, as in anything else that's sent (0356 D2).

A click turned right down arrives switched off, at full level (**mine**). A metronome keeps its click's level between visits and
opens with its switch on (0353 D7), so left as it came it would silence the player's own from then on.

**That leaves a rule for later versions: whatever is added to a preset goes in its setup**, where an older version sees it and says so.
A new field on the record beside the setup would be dropped without a word.

### D5 — Without the plan you can play it, and keeping it is the plan

Tomisin's call, over keeping it free, as a routine is, and over a wall in front of it. The preview says the preset's name, who sent it,
its tempo and bar and what plays. **Play it** is free: whatever is open closes, as it does for a widget's tap, and the preset starts on
the Metronome, with all there is to change it by and stop it with. It isn't one of your presets, so no name goes under the meter. It
asks *Replace your chords?* first when it would go over bars that no preset holds (0364 D5). When closing what's open would lose
something it asks about that, and staying is staying: the link or the file opens the preset again.

It starts once its band is ready, a moment later, so its first bar has the chords, the drums and the drone it was sent with
(**mine**). On an iPad the Metronome can be open with a take armed, and *Play it* leaves that alone: it plays, and records nothing
(**mine**, as a button outside Red Moon does, 0405).

**Add** draws a lock while the plan is off and opens the plan's page. Buying from it adds the preset. *Not now* goes back to the preview.

What was played stays on the Metronome until you change it, as anything you set there does (D2).

## Rejected

- **Presets free, as they were**, or free to save and paid to send. Offered. The setup you come back to is the part worth paying for.
- **Grooves, chords or the drone on the plan.** Tomisin's idea, and their own no to it.
- **A few presets free, then the plan.** It's a number to explain and to run into, and the first save is when a lock is clearest.
- **Hearing a sent preset inside the preview**, as a chord is heard. A preset is a whole band, and the Metronome is where it can be
  slowed down, turned down and stopped.

## Verification

- `PlanAccessTests`: the plan's doors, listed exactly.
- `PlanWallTests`: the page keeps the Metronome free by name, a player who has stopped paying reads that their presets still load,
  and the plan's page, Settings and Help all name presets. Bought, it closes and what was tapped is done once it has gone, so the
  name it asks for comes up; *Not now* does nothing, then or later.
- `MetronomePresetLoadTests`: the band says when each part that's on has its sound, and a drone given another key when it has that. The
  wait a sent preset starts after lasts until then. That the Metronome makes that wait isn't tested: on a simulator the sounds load
  before the first beat either way.
- `LastPlayedClickTests`: it opens at what it last played, bar and feel included, with the band as it was; a song's tempo wins.
- `MetronomePresetUITests`: on the plan a preset saves, loads and updates. Without it the same preset loads, is renamed and is
  deleted, and every way to save or send says it needs the plan and meets the plan's page. A menu's row says it in its label: iOS
  drops a menu row's value (seen on iOS 26.5).
- `WidgetTapUITests`: Home's tile opens at the tempo last played.
- `PracticeLinkTests`: a preset's link kept from the day this was built still opens. The website's tests read the same one.
- `SharedPresetTests`: every choice the Metronome has, one at a time, arrives as it was sent, by file and by link. Every word in the
  file changed, and every part of it given a setting this version hasn't got, is refused. Numbers are held, and it lands beside your own.
- `PresetSendUITests`: on the plan one is added once and sent on. Without it **Add** meets the plan's page, **Play it** plays it and
  asks before it goes over your chords, and nothing is kept. With no chords to lose it doesn't ask, and starts as the Metronome opens.
  The first build loaded one and never started it: only the way through the question had been tried.
- **Tried by Tomisin, 2026-12-29, both working:** the Metronome as it was left, and a preset sent in a link and played on their other
  device.
