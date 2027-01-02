# App Store listing copy — Red Moon Practice Studio 1.4

> ## 1.4 is the release (2026-10-26): what's current
>
> One plan (ADR 0256): **£0.99 a month** (a free week first) **or £4.99 once**, the founding price
> (ADR 0274) for the first 30 days on sale, then £2.99 or £14.99 (ADR 0280; 30 days, not 90, since
> ADR 0319 on 2026-11-24; £14.99, not £9.99, since ADR 0410 on 2026-12-25). The Song library, the song player with saved loops, the Metronome, the
> Journal and Practice log, and the Toolkit are free (ADR 0263). Practising is the plan.
>
> **The promise changed on 2026-11-25 (ADR 0320):** *"That's your price for as long as you keep the
> plan."* replaces *"That's the founding price, and it's yours…"*, word for word on the wall and here.
> The site keeps the founding line until day 31 (ADR 0320 D3). 1.6 was approved with the old line, so
> paste the description's *One plan* block into **1.6.1's** record.
>
> **Current, so paste from these:** Name, Subtitle, Promotional text, Keywords, Description (with
> its *One plan* block and the EULA line), *What's New — 1.6.1*, Price / availability, App Review
> notes, *Screenshots — 1.7* (for the 1.7 version; 1.6.1's has 1.6's), and the **1.4 pre-submission
> checklist**. Every other *What's New* draft, screenshot set and checklist below is history. Don't
> paste from it.
>
> **Don't copy from this file into App Store Connect.** Its blockquotes are wrapped and marked up for
> reading here, and App Store Connect's fields are plain text that keep every line break. Run
> `./scripts/export-listing.py --copy <field>` and paste. The fields are `subtitle`,
> `promotional-text`, `keywords`, `description`, `whats-new` and `review-notes`. The script checks each
> field's limit and the description's EULA link first, and copies nothing if one fails.

> ## ⚠ 1.0 is RELEASED, not held (discovered 2026-08-07)
>
> App Store Connect shows **"1.0 Ready for Distribution"** — approved *and released*.
> The long-standing note in this project that v1 was "approved, release held on
> purpose, therefore no users" is **no longer true**, and everything that rested on
> it needs re-reading. Most importantly: **a shipped schema now exists in the field,
> so every future `@Model` change owes a real migration.** Per
> `docs/swiftdata-gotchas.md` that is precisely the class of failure that never
> reproduces in in-memory tests and only bites on device.
>
> A released version is **locked** — its description, keywords, screenshots and build
> can never be edited. Only promotional text stays editable. This submission therefore
> goes out as a **new version, 1.1**, created with the **+** beside "iOS App".
>
> Note also what the live 1.0 build contains: it predates the subscription, the
> paywall, Help & FAQs, ADR 0148's import rework, and the permission fix — so anyone
> downloading today gets a build that still asks for Apple Music access, stores
> imports as bookmarks (a restore-from-backup gives them a silent library — the very
> bug ADR 0148 exists to fix), and has **no paywall at all**: the whole app free.
>
> ### 🔴 DECIDED 2026-08-07: 1.0 is REMOVED FROM SALE while 1.1 is prepared
>
> Taken deliberately, to stop anyone else landing on that build and to avoid a cohort
> who had the full app free and then meet a hard paywall on update.
>
> **⚠️ THE APP IS THEREFORE INVISIBLE ON THE STORE RIGHT NOW.** Availability must be
> turned back on when 1.1 is approved, or 1.1 clears review and nobody can download
> it — a silent failure with no error anywhere to tell you. This is the single easiest
> thing in this whole document to forget. It is repeated as the **last item** of the
> pre-submission checklist on purpose.

Draft copy for the App Store Connect submission. Tweak freely; character limits
are Apple's hard caps. Honesty guardrail: Red Moon practises against **your own
local / iCloud audio files** — never imply Apple Music / Spotify streaming (see
[ADR 0001](decisions/0001-audio-source-local-first.md)).

---

## Name (reserved)
**Red Moon Practice Studio** — renamed in App Store Connect for 1.4, after ADR 0276's *practice
studio* (24 of 30 characters). It was **Red Moon Practice**, the qualifier that cleared the
"Red Moon Fitness" name collision. The subscription group *Red Moon* shows this name beside it in
Settings ▸ Subscriptions (ADR 0277).

## Subtitle — 30 char max
> **Loop, slow down, learn songs**  *(28)*

*Kept for 1.4 (Tomisin, 2026-10-27, ADR 0279 D5). "Loop & slow down guitar songs" was considered
and turned down, so "guitar" stays the first keyword.*

Alternates:
- `Slow down and loop any song` *(27)*
- `The guitar woodshed in your pocket` — too long (34); trim if you love it.

## Promotional text — 170 char max (editable anytime, no review)
> A guitar practice studio built from the music that inspires you. Loop the hard bar, slow it down
> without dropping the pitch, and pick up tomorrow where you left off. *(165)*

*Live in App Store Connect from 2026-11-16, written by Tomisin for 1.4.1. The opening is new: the
music that inspires you, which Red Moon runs on, since it works on your own recordings. The rest keeps
the two concrete halves of the text it replaced: the slow-down that keeps the pitch, and practice
that carries over to the next day. Together they hold both ends, the audio engine on your own music
and the practice that adds up, which is the job this field has had since 2026-08-16 (history below).*

*Replaced 2026-11-16: ADR 0276's candidate, which was the text actually live, not the 0279 one below.*

*Chosen for 1.4 (2026-10-27) and never pasted into App Store Connect: the four verbs and the line
(ADR 0279), "Work out the hard bar, build it up against a click, run it in a routine, and keep what you
learn. A practice studio for guitar players who learn from everywhere." (161)*

*Considered for 1.4 the day before, from ADR 0276's candidate (trimmed from 171 to fit): "Loop the
hard bar in your own tracks and slow it down without dropping the pitch. Then line your loops up with
drills into a session that picks up where you left off." (166)*

*History. The text from 2026-08-16 was: "Loop the hard bar in your own tracks and slow it down without
dropping the pitch — then line those loops up with your drills into a session you press play on."
Reframed 2026-08-16 (`docs/positioning.md` §6). The promotional field is the **only**
listing layer editable while 1.1 is live — subtitle, keywords, description and
screenshots are locked until 1.2 — so it carries the intersection claim on its own for
now. It states both halves in one sentence: the audio engine on your own files, and the
session those loops feed. Deliberately **not** "we have routines" — nine other apps have
routines; the claim is holding both ends.*

**Locked until 1.2, then reframe (`docs/positioning.md` §7):**

- **Subtitle** stays *"Loop, slow down, learn songs"* even in 1.2. That is the
  acquisition layer working correctly — *"slow downer"* is a real search query and
  *"practice routine app"* is not. Do not trade a working keyword for a positioning
  statement.
- **Description**: ~~*"Build a session"* is currently the 4th block and routines are one
  bullet inside it. In 1.2 it moves up beside *"Loop and slow down"*, and the opening
  paragraph names both halves rather than only the waveform.~~ **Done in the free-release
  rewrite below (2026-10-02).**

## Keywords — 100 char max, comma-separated, NO spaces after commas
Don't spend keyword space on words already in the name ("practice") or subtitle.
> `guitar,looper,slow downer,metronome,tempo,scales,chords,arpeggio,riff,solo,transcribe,transpose,bass`

*"guitar" must stay here: neither the name nor the subtitle carries it, so this field is the only
place search can find it.*

*(100 chars, the limit — verify in the field; ASC counts live.)*

*1.5 (2026-11-22, Tomisin): `transpose` replaced `woodshed`. Another key and a song's Pitch (ADR 0305)
made transposing a real feature, and it's a common search for apps like this one.*

## Description
> **Red Moon is a practice studio for guitar players who learn from everywhere.**
>
> A video lesson, a teacher, a tab, a record you love. Red Moon doesn't hand you another method. It
> gives you the tools to build your own from what you already learn from, and it keeps everything you
> do, so your practice adds up instead of starting over. Nobody is marking you.
>
> *(Owed with the release that ships the quizzes, ADR 0378 and 0279 D1 as amended: "Nobody is
> marking you" stops being true, because a quiz shows which answer is right. The new wording is
> Tomisin's to choose; proposed: "Red Moon checks what you know, never how you play.")*
>
> Built for guitar, with drills, chords and the fretboard at its heart. Bass gets its own four-string
> neck, tunings and shapes. Play something else? The song player, the metronome, routines and the
> journal work for any instrument.
>
> **Work it out**
> • Bring in songs you own from Files or iCloud Drive, or share audio in from another app
> • Loop the bar you can't play yet, as short as half a second, and let it go round
> • Slow it down while the pitch stays true
> • Move a loop into another key, or raise a whole song to meet your tuning
> • Count the notes, name them on the neck, and keep what you find as tab
> • A song is waiting the first time you open the app, with a three-step guide
>
> **Build it up**
> • Every drill runs against a click: scales, arpeggios, picking, legato, strumming, chord changes
> • A tempo ramp raises the speed a step at a time, holds it, and can back off
> • Click withdrawal thins the click, so you carry the pulse yourself
> • Scales and chords drawn on the fretboard, labelled by where your hand goes
>
> **Run it**
> • Chain loops, songs, drills and rests into a routine, and press play
> • Build one around the parts you find hard, for a gig, a lesson or just this week
> • Today's session builds one for you from three questions and your goals
> • A routine remembers when you last ran it, and never sets you a target
>
> **Keep it**
> • Record takes, and pin a note to a moment in one
> • Write down what you noticed, on a loop, a drill or a whole session
> • The practice log shows the days and minutes you played, and never scores them
> • Export a take or a song's audio to work on in your DAW
>
> **Your sources, your method**
> • Keep the lesson beside the part it's for: a link or a file on any song, loop or drill
> • Save to Red Moon from any app's share sheet
> • Send a routine to a teacher or bandmate, with its songs inside
> • A tuner for guitar and bass, a metronome, chord shapes, a placer that names any voicing, and a
>   glossary
>
> **Make it yours**
> • Pick your moon: eight themes, each in light and dark, and an app icon to match. Blood Moon is
>   free; the other seven come with the plan
>
> **One plan**
> Your songs and loops, the Metronome, the Journal and everything in the Toolkit are free. The plan
> is for practising: drills, routines, Today's session and the loop trainer. And the other seven moons.
>
> **£0.99 a month, or £4.99 once.**
> That's your price for as long as you keep the plan. Nothing you can do today will ever move behind
> a higher one.
>
> The founding price is for Red Moon's first 30 days on sale. After that, it's £2.99 a month, or
> £14.99 once.
>
> Red Moon plays audio files you own. It can't play Apple Music or Spotify streams.
>
> Nothing you play leaves your phone unless you send it yourself. There's no account.
> Your audio, recordings, notes and song names stay on your
> device, Red Moon doesn't count what you do in it, and it never uses the
> advertising identifier.
>
> Named after the Tom Misch track that started it all.
>
> The monthly plan is an auto-renewable subscription. Terms of Use (EULA):
> https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

*1.5 (2026-11-22, Tomisin): *Work it out* gained "Move a loop into another key, or raise a whole song
to meet your tuning", for Another key and a song's Pitch (ADR 0305). Recorded after "Slow it down",
where it reads as the next step; App Store Connect holds the order actually pasted.*

*Restructured 2026-10-27 and approved by Tomisin the same day (ADR 0279), around four verbs, *work it out · build it up · run it · keep it*, under one roof, *your sources, your method*. The opening names the audience: the self-taught player who learns from everywhere. The 2026-10-24 version (seven feature groups, opening *"a practice studio, not a jukebox"*) is in git history. Before that: rewritten for the free release, 2026-10-02; re-voiced 2026-10-24 as a practice studio that adds up (ADR 0256):*

- *The opening names both halves, the loop on your own song and the session it feeds,
  and ends on "Nobody is marking you". The headline and the start of that paragraph
  are what show before "more".*
- *"Build a session" moves up beside "Loop and slow down" (the 1.2 reframe, landed now),
  and working a part out by ear gets one block. It never implies the app hears the notes
  for you.*
- *Sending follows ADR 0236 D1: it's about taking your work somewhere to work on it, never
  "share". A routine sent with its songs plays only for someone who also has Red Moon.*
- *The streaming line sets expectations before install, so nobody downloads it for Apple
  Music.*
- *"No ads" is gone (ADR 0240: it stays only in disclosures, the privacy policy and the
  review notes), the usage-counts sentence went with ADR 0239, and "free" is not a
  headline.*
- *1.4 (2026-10-26): the **One plan** block and the promise go in word for word (ADR 0256 D8, 0274
  D1), with the UK prices (ADR 0277). ADR 0145 D6's rule against hardcoded prices is about in-app
  help copy, not this field. Still name no trial length: the storefront shows it, and App Store
  Connect sets it.*
- *1.6 (2026-11-24): **Make it yours** and the plan's "And the other seven moons." are new. The themes
  are shown in frame 10, and seven of the eight are on the plan, so the description says so (Guideline
  2.3.2: what a screenshot features that needs a purchase is disclosed). The site says the same thing
  in the same words.*
- *The prices are in pounds because this is the English (U.K.) text. If the app has no other English
  localization, every storefront reads £. An English (U.S.) description would use the US prices App
  Store Connect generated, so read them off the products first.*
- *The EULA line is back (Guideline 3.1.2), because the monthly is an auto-renewable subscription
  again. Paste the URL as bare text, at the very end. Its absence is what rejected 1.1 (3).*
- *Check the line-wrap in the field, and the length (4,000 characters at most).*

### History: the EULA line — REJECTED 2026-08-08 for its absence, retired by ADR 0237

> **Back for 1.4.** ADR 0256's monthly is an auto-renewable subscription, so the EULA line is in the
> description again (above). What follows was written for the free release, and still explains why.

**No longer applies.** Guideline 3.1.2 binds an app that offers auto-renewable
subscriptions, and since ADR 0237 Red Moon offers none, so the two closing lines
(*"Red Moon Pro is an auto-renewable subscription. Terms of Use (EULA): …"*) come out of
the description. Settings ▸ Help & About still links Apple's standard EULA, because the
licence applies to every App Store app. If the Oracle ever ships a subscription, the rule
below comes straight back. Kept for that day:

App Review returned 1.1 (3) automatically, before a human looked at it: *"The
submission offers auto-renewable subscriptions but does not include a functional
link to the Terms of Use (EULA) in the app's metadata."* (Guideline 3.1.2.)

The in-app half was already right — `PaywallView` and Settings ▸ About both link
Apple's standard EULA — but 3.1.2 asks for the link in **two** places, and the
App Store **description** is the one that was missing. It is a metadata-only
defect: paste the two lines above at the end of the Description field, resubmit
the same build. No archive, no upload, no version bump.

Paste the URL as bare text, not markdown — ASC's Description field is plain text
and renders no link syntax, and Apple checks the URL literally. Keep it on the
end of the description, after the sign-off, where it reads as boilerplate rather
than as a sales line.

We ship **no custom EULA**, so App Information ▸ License Agreement stays on
Apple's standard terms. Only if that ever changes does the link move into ASC's
own custom-EULA field instead of the description — and then all three surfaces
(description, paywall, Settings) must point at the custom one, not Apple's.

## What's New in This Version — 1.6.1 (paste this)

> Pick your moon. Settings ▸ Appearance ▸ Theme has eight: Blood Moon, Blue, Jade, Corn, Silver, Pink,
> Harvest and Cold, each in light and dark, and Red Moon wears the one you pick, Settings and every
> sheet included. The app icon can follow it, or keep the moon you like best. Blood Moon is free, and
> the other seven come with the plan.
>
> Also new:
> • Triads on three strings in the Arpeggios exercise: the key's chord, its seven chords or a
>   progression, kept between two frets you choose or climbing the neck
> • Play triads broken, a note at a time, or together, with rings where your fingers just were
> • Practice as triads opens any of your progressions as a triads drill
> • Diminished and augmented chords, in the chord picker and in your progressions
> • The Toolkit is pink, so it no longer looks like the Metronome
> • A loop that repeats to the end of the song keeps time with it to the last pass
> • Long runs on the fretboard no longer make the screen stutter
> • The Practice log counts the time you played, not the time a screen was open, and time in the
>   song player now counts too
> • New Triads runs open on triplets, three notes to a beat, so each chord starts on the beat
> • A call, Siri or another app's audio pauses what was playing, or stops a loop, and nothing starts
>   again until you press play. Headphones coming out does the same
> • When something you've asked to keep can't be saved, Red Moon says so and lets you try again

*1.6's What's New, whole, with 1.6.1's changes added as its last four bullets (Tomisin, 2026-11-26).
1.6 was approved and never released, so nobody has read its notes, and little changed after it. The
four are `[1.6.1]` CHANGELOG entries: the Practice log counting the time you played (ADRs 0321, 0322,
0324), triplets (ADR 0317), a call (ADR 0323) and a save that fails (ADR 0318). Left out: the price
lines (ADRs 0319, 0320), because it names no price, and the My tabs row fix, as too small. The call
line rests on ADR 0323's device pass, which Tomisin did with a real call on 2026-11-26. An earlier
draft, which led with the Practice log and dropped 1.6's text, was replaced before it was pasted.*

## What's New in This Version — 1.6 — history, do not paste

> Pick your moon. Settings ▸ Appearance ▸ Theme has eight: Blood Moon, Blue, Jade, Corn, Silver, Pink,
> Harvest and Cold, each in light and dark, and Red Moon wears the one you pick, Settings and every
> sheet included. The app icon can follow it, or keep the moon you like best. Blood Moon is free, and
> the other seven come with the plan.
>
> Also new:
> • Triads on three strings in the Arpeggios exercise: the key's chord, its seven chords or a
>   progression, kept between two frets you choose or climbing the neck
> • Play triads broken, a note at a time, or together, with rings where your fingers just were
> • Practice as triads opens any of your progressions as a triads drill
> • Diminished and augmented chords, in the chord picker and in your progressions
> • The Toolkit is pink, so it no longer looks like the Metronome
> • A loop that repeats to the end of the song keeps time with it to the last pass
> • Long runs on the fretboard no longer make the screen stutter

*Drafted 2026-11-24 for 1.6 (14), **pasted into App Store Connect by Tomisin on 2026-11-24**. Each line is a `[1.6]` CHANGELOG entry: the moon
themes and Settings (ADRs 0311, 0312, 0316) with the App Icon (ADR 0314) in the opening; then triads
(ADR 0313 D2 to D6, D10), Play as (D7, D8), Practice as triads (D9), dim and aug (D1), the pink Toolkit
(0312 D5), repeats that keep to the bar (ADR 0315) and the fretboard stutter fix. Left out as too
small: an exercise made in a newer version being left alone (0313 D4). Like 1.5's, it names no price
and nothing held back.*

## What's New in This Version — 1.5 — history, do not paste

> Play it in any key. In Active listening, move a loop up or down a semitone at a time and take a lick
> through all twelve keys at the same speed. In Edit song, raise or lower a whole song to meet your
> tuning, so a record tuned a half step down plays along with you in Standard.
>
> Also new:
> • Watch what you pick on the neck: pick pieces on the song map and every note lights in the colour of
>   the chord under it, with the chord and its numeral over the neck
> • Watch a section in one tap from the song map, and start picking from Pick in its toolbar
> • Copies on the song map keep their place in the bar, and can be shifted a beat or removed
> • Takes you haven't named are numbered where you recorded them: Take 1, Take 2, Take 3
> • A small arrow between notes shows which way your hand moves, in the drill editors and on the run
>   screen
> • Say what a Basic or Your own practice drill works on as you make it
> • A song's exercises sit behind one row in Song details
> • Home stays quick however much you've practised
> • Bass tenths show their whole shape, and a bend's start is no longer hidden under its fret number
> • The exercise editors sit closer together, and Scales and Arpeggios no longer stutter when Advanced
>   opens

*Live in App Store Connect from 2026-11-22 (pasted by Tomisin), and submitted for review with 1.5 (13).
Each line is a `[1.5]` CHANGELOG entry. Another key and a song's Pitch lead (ADR 0305, both slices). Then
Watch what you pick, with notes in their chord's colour (ADRs 0289 and 0308); the map's eye and Pick (ADR
0310 D1, D2); copies that keep their place in the bar, and Shift a beat and Remove copy (0310 D3 to D5);
take numbers (ADR 0307); arrows between notes, the Exercises row and Works on at create (ADR 0309); Home's
This week strip (1.5 item 2a); and the fixes to bass tenths, bend numbers and the editors (items 2b to 2d,
0309 D2). Left out as too small: the privacy link, the key picker's D♯ and G♯ chips, the string names of
tunings with sharps, and a linked row's dead middle. Like 1.4.1's, it names no price and nothing held
back.*

## What's New in This Version — 1.4.1 — history, do not paste

> Red Moon is red now: a new icon, and Practice and the song player wear the blood moon's terracotta.
>
> Also new:
> • Prepare a set: a long-term goal that holds the songs you're getting ready to play for people
> • The Practice log shows where your time went by song and by goal, and what no goal covered
> • Name the notes: say whether a note went higher, the same or lower, and the neck dims where it
>   can't be
> • Hear every note of a pass up to the one you're naming
> • Bends that release onto a note of their own, in Name the notes and Write a tab
> • Train your ear is now Active listening
> • Swapping a chord in a drill starts from the chord you have, with a Root row to change it
> • The Warm-up, Picking and Legato editors are easier to set
> • Help & FAQs explains how to name bends, slides and hammer-ons, and the Glossary has nine new terms
> • Pause anything Red Moon is playing from the lock screen, and a take keeps recording when the
>   screen sleeps

*The last line was added on 2026-11-17, before 1.4.1 (11) was submitted, for ADRs 0303 and 0304
(`pocket-437`, #428), which went into build 11 after the rest was pasted.*

*Live in App Store Connect from 2026-11-16 (pasted by Tomisin). Each line is a `[1.4.1]` CHANGELOG
entry: the red brand (ADR 0292), Prepare a set (ADR 0299), By song and By goal (ADRs 0295, 0298),
Higher, same or lower (ADR 0301), Up to the note (ADR 0300), bend releases (ADR 0296), Active listening
(ADR 0302), the chord swap (ADR 0297), the editors (ADR 0293) and the Help & FAQs and Glossary entries.
Left out as too small: song goals named for their song, and Futura on segmented controls. Nothing held
back is named (the Oracle, ADR 0211; Watch the section, ADR 0291), and, like 1.4's, it names no price.*

## What's New in This Version — 1.4 — history, do not paste

> Red Moon is now a practice studio with one plan. Your songs and loops, the Metronome, the Journal
> and the Toolkit are free, and practising is the plan, at the founding price.
>
> Also new:
> • Find the tempo gets a steady song's tempo exact, and you can hear the click and count the bar
>   while you set it
> • Record yourself at the metronome
> • The Journal shows everything on one exercise or loop together, and a swipe deletes a note or take
> • Pre-bends, and bends that release, in Name the notes and Write a tab
> • Pick several songs to import at once, and see how each one went
> • The Practice hub is shelves: today's session, your routines, and your drills by kind
> • References: keep every lesson, video and file you learn from, and attach them where they belong
> • Save to Red Moon from any app's share sheet, and audio shared from Voice Memos or Files lands
>   as a song
> • The Practice log's month reads as a calendar, and tapping a day shows what you played

*Short on purpose. Hardly anyone has 1.1 installed, so this reads mostly as the product page's version
history. It names no price and no trial length. Each line is a CHANGELOG entry: the hub (ADR 0257),
References and Save to Red Moon (ADR 0264), audio shared in (ADR 0273), the month grid (ADRs 0268,
0269).*

*The first five lines were added on 2026-11-04 (approved by Tomisin) for the work built after 1.4 (8)
was pulled: the tempo (ADRs 0282–0284, *Find the tempo* and *Beats in a bar* as the Set tempo sheet
says them), metronome takes (ADR 0287), the Journal thread and swipe (ADRs 0286, 0285), pre-bends
(ADR 0288) and the import sheet (ADR 0290). Watch the section is held back (ADR 0291), so it isn't
named.*

## What's New — the free release (draft) — HISTORY, do not paste (ADR 0256)

The next version's notes carry everything built since 1.3; this is the part about
price, to merge in near the top. Paste-ready:

> Red Moon is now free. Everything in it is open to everyone, with nothing to buy:
> practise your songs and loops, build your own exercises and routines, and let
> Today's session plan one for you. Nothing you made has moved — your songs, loops,
> routines, notes and takes are where you left them.

Don't call it "free forever", and don't explain the change: the product page reads it
as *what the app is now*, which is the whole point.

## What's New in This Version — 4,000 char max (1.1) — history, do not paste

*Shipped with 1.1. Its subscription lines describe a tier that ADR 0237 removed.*

**Who actually reads this:** nobody is upgrading. 1.0 had zero downloads and is
off sale, so there is no installed base to write a diff for. This field is read
by (a) App Review and (b) new visitors on the product page, where Apple shows it
alongside the description. So it should read as *what the app is now*, not as a
changelog against a build nobody has. Keep the first two lines strong — Apple
truncates the rest behind "more".

Paste-ready:

> Red Moon Practice 1.1 makes the practice room sturdier.
>
> • Songs you import are now kept inside the app on your phone, so they ride along
> in your phone's own backup. Restore to a new phone and your library comes back
> playing, with its loops, markers, takes and notes intact. Your original file stays
> where it is, untouched.
> • If a song ever does come up silent, you can point it at the file again and keep
> everything attached to it — no re-importing, no lost work.
> • Help & FAQs now lives in the Toolkit: sixteen answers, searchable, free whether
> or not you subscribe. You can email us from inside the app.
> • The Toolkit and the Journal are free forever — tuner, metronome, chord and
> theory tools, and your own notes, takes and progress. Everything else is Red Moon
> Pro, free for a month before you pay anything, and what you wrote and recorded
> stays yours either way.
> • The app no longer asks for access to your music library. It never used it.
>
> Something missing or broken? support@decooperations.co.uk — we read every one.

Shorter alternative, if the list feels heavy for a first impression:

> Songs you import are now kept inside the app on your phone, so they ride along in
> your phone's own backup: restore to a new phone and your library comes back
> playing, with its loops, markers, takes and notes intact. A song that can't find
> its audio can be pointed at the file again without losing any of that.
>
> New: Help & FAQs in the Toolkit, searchable and free, with a way to email us from
> inside the app. The Toolkit and the Journal are free forever; everything else is
> Red Moon Pro, free for a month first.
>
> The app no longer asks for access to your music library — it never used it.
>
> support@decooperations.co.uk

**Never write that imported songs "belong to Red Moon"** or any other ownership
phrasing, however true it is of the storage location. On a product page, with no
surrounding context, it reads as *uploaded to our cloud* — and there is no cloud.
Anchor both halves on the device instead: kept *inside the app on your phone*,
riding along in *your phone's own* backup. Every claim above is about local
storage and the user's own device backup; nothing here should imply a server.

**Don't** write "bug fixes and performance improvements" — Apple's own guidance
calls it out, and with no installed base it says nothing to the only people
reading. **Don't** mention 1.0 being pulled, ADR numbers, or CI/test work.

## Support URL — REQUIRED
`https://decooperations.co.uk/redmoon/support`, live since 1.0 (the `uk-site` route
`app/redmoon/support/page.tsx`). It's already set in App Information. Open it once before
submitting.

## Marketing URL — optional
Leave blank for v1, or point at the same host's landing page.

## Privacy Policy URL — REQUIRED
`https://www.redmoonpracticestudio.co.uk/privacy`, Red Moon's own policy, set in App Information
since 2026-11-16. Its text lives on the `site` branch, in `app/privacy/page.tsx` and
`RedMoonPrivacyBody.tsx` (ADR 0306). From 1.5, Settings ▸ Help & About and the paywall link to it.
1.4 and 1.4.1 link to the Red Moon section of Deco Operations' page,
`decooperations.co.uk/privacy#red-moon-practice`, which now only points on to Red Moon's policy. Keep
that section, and its anchor id, while those builds are in use (ADR 0278).
`docs/privacy-policy.md` is a draft, not the live text.

## App Privacy (nutrition label) — set by ADRs 0161 and 0183; analytics removed by ADR 0239
Not "Data Not Collected" — the contact form sends what the player writes. Declare
**three** types, matching `Pocket/Resources/PrivacyInfo.xcprivacy`:

- **Product Interaction is no longer declared.** It covered the Aptabase analytics
  (ADR 0120), and ADR 0239 removed them. If it was ever submitted, take it off.
- **Email Address**, **Other User Content** and **Other Diagnostic Data** → all used
  for **App Functionality** → all **linked**, and none used for tracking. These are
  the in-app contact form (ADR 0161 D6): the reply address the player types, their
  message, and the installation details shown to them in the sheet before they send.
  Linked is deliberate — they arrive attached to an address the player chose to give
  us, and declaring them unlinked would be the convenient answer rather than the
  right one.
- **Other Diagnostic Data also covers ADR 0183**: one bounded line summarising the
  crashes and freezes iOS reported, attached **only** when the player turns
  *Settings ▸ Help & About ▸ Diagnostics ▸ Include in support messages* on (off by
  default) and shown to them in full first. No call stacks, no logs. MetricKit needs
  no `NSPrivacyAccessedAPITypes` entry — it is not a required-reason API.
- **Purchases (1.4).** The plan is bought through StoreKit, and the app sends nothing about a
  purchase anywhere: `PlanStore` reads entitlements on the device. So *Purchases* stays not
  collected. Check that against Apple's current definitions when you answer.
- Everything else stays *not collected*. No identifiers, no location, no contacts.
- **"Do you or your third-party partners use data for tracking?" → No.** There is
  no IDFA and no ATT prompt, permanently (ADR 0120 §1), and no ad SDK in the app
  (one would need its own ADR first: ADR 0240), so no ATT purpose string is needed
  and `NSPrivacyTracking` stays `false`.

Note for App Review, if asked: the app contains **no analytics and no third-party
SDK**, and sends nothing on its own. The only data it sends is a support message the
player writes and taps Send on, with every attached detail shown first. Usage figures
come from App Store Connect (ADR 0239). The region-split usage counts ADRs 0120 and
0147 described no longer exist — don't mention them anywhere.

## Category
- **Primary:** Music
- **Secondary:** Education

## Age rating
Questionnaire answers are all "None" → **4+**.

## Price / availability
- **App price:** Free to download; one plan inside it (ADR 0256): **Monthly** (£0.99, with a free
  week as an introductory offer; product `click.decooperations.pocket.plan.monthly2` in the group
  **Red Moon**) or **Pay once** (£4.99, non-consumable; `…plan.payonce`). UK is the base storefront;
  the rest are App Store Connect's generated prices. `…plan.monthly` is spent (ADR 0277 D3). Family Sharing off (ADR 0259). These are the
  founding prices, for the first 30 days on sale; on day 31 they become £2.99 and £14.99, keeping
  existing subscribers' price (ADR 0280 D7, with the days from ADR 0319 and the price from ADR 0410). The founding price is held for as long as a player keeps
  the plan (ADR 0274).
- **In-app purchases:** the two products above. *History, kept for the record:* the two auto-renewable subscriptions that ADR 0144
  set up (`click.decooperations.pocket.pro.annual` and `…pro.monthly`, group
  **"Red Moon Pro"**) were never sold and are **removed from sale** in App Store
  Connect. The app links StoreKit again for the plan above (ADR 0256), and only for it. If the Oracle
  is ever priced, it is strictly additive (0237 D3) and gets new products.
- **Paid Applications Agreement:** needed again, because the app sells a plan (ADR 0256). Without it
  the products cannot be sold.
- **Availability:** All territories, unless you want a phased rollout.

## App Review notes (paste-ready)

Paste into **App Review Information → Notes**. Everything here is checked against the
shipping code, not aspiration.

> Red Moon Practice Studio is a guitar and bass practice tool. No account or sign-in is required —
> nothing is created on a server and there is no login to give you.
>
> **One plan, no advertising.** The Song library, the song player (saved loops and markers), the
> Metronome, the Journal and Practice log, and the Toolkit are free. Practising (exercises, routines,
> Today's session, the loop trainer) is the plan: a monthly auto-renewable subscription with a
> one-week free introductory offer, or *Pay once*, a non-consumable. Both can be bought with a
> sandbox account. To reach the plan screen, tap **Practice** on the home screen. Every practising
> screen leads to it until the plan is bought, and **Restore purchases** is on the same screen.
>
> **Themes and app icons:** Settings ▸ Appearance has a **Theme** row and an **App Icon** row. Blood
> Moon is free; the other seven moon themes and their icons are part of the plan, and tapping one
> while the plan is off opens the same plan screen. Changing the app icon shows iOS's own alert.
>
> **To try the song player, open the Song library and tap "Try the demo".** That adds a playable practice track so you can try the waveform, loop
> capture and speed control immediately. You can also import your own audio from the
> Files app; the app plays DRM-free local and iCloud Drive files only, and never
> Apple Music streaming audio. The app requests **no** access to your music library —
> it uses no MusicKit and no media-library API.
>
> **Microphone:** used for the tuner (detecting the pitch of a played string) and for
> optional practice recordings the player starts themselves. Audio is analysed and
> stored on the device and is never uploaded — the app has no audio upload path.
>
> **Background audio:** practice playback, and a recording the player started, keep going when the
> screen locks. Both can be paused from the lock screen, and iOS shows its recording indicator while
> the microphone is on.
>
> **Notifications:** asked for only when the player switches on a practice reminder for
> one of their routines.
>
> **Privacy:** all practice data is stored locally on the device. There is no
> cross-device sync and no user account. The app collects no usage data and contains
> no analytics. No advertising identifier is collected and no third-party SDK of any
> kind is present.

*Live in App Store Connect from 2026-11-17 for 1.4.1 (11). Tomisin added the Background audio paragraph
there, for ADR 0304: a take now keeps recording with the screen locked. The live copy spells it the US way,
"Practicing" and "practicing", in the plan paragraph. This file keeps "practising". Otherwise the export
matches the live text exactly.*

*The Themes and app icons paragraph is new for 1.6, drafted and pasted 2026-11-24: seven of the
eight themes and their icons are the plan (ADR 0312 D1, ADR 0314 D3), so a reviewer on a free install
meets the plan screen in Settings as well as in Practice.*

**Before pasting, re-check each claim still holds** — a stale one is worse than no
note at all. For 1.4, confirm the plan sentence on the TestFlight build during the sandbox pass:
**Practice** on the home screen opens the plan screen, and *Restore purchases* is on it. In particular the free/plan line (ADR 0256, 0263), "no analytics"
(ADR 0239), and "Try the demo" ([`LibraryView.swift`](../Pocket/Features/Library/LibraryView.swift),
`LibraryEmptyState.onTryDemo` → `Song.sample()` — the *generated* tone song, which is
why it survives ADR 0148 §7 deleting the bundled demo track).

## Export compliance
Auto-skipped — `ITSAppUsesNonExemptEncryption = false` is already set.

---

## Hosting (support + privacy pages)

**Privacy Policy — reuse the existing company policy.** Add a "Red Moon Practice
(iOS app)" section to the existing per-service policy at
`decooperations.co.uk/privacy` (Vercel), matching the Docket/website section style
— see the paste-ready section text in chat / commit. It must match
`docs/privacy-policy.md` as revised by **ADR 0239**: no accounts, data stored **on
the device** (there is no cross-device sync — `Pocket.entitlements` holds no iCloud
entitlement, only the App Group the share extension uses on the same phone (ADR 0264), and no
CloudKit database is configured, ADR 0145), your playing never transmitted, and **no
usage data collected** — no analytics, with usage figures coming from App Store
Connect. The region-split usage counts of ADRs 0120 and 0147, and Aptabase as a
processor, must come out of the live section. Give
Apple the anchored URL so the reviewer lands on the relevant section:
- **Privacy Policy URL** → `https://decooperations.co.uk/privacy#red-moon-practice`
  (verify the heading slugifies to that anchor). **Superseded 2026-11-16:** the URL is
  `https://www.redmoonpracticestudio.co.uk/privacy`, Red Moon's own policy; see *Privacy Policy URL*
  above.

### ⚠ Live-site check, 2026-08-07 — one correction still owed

Fetched `decooperations.co.uk/privacy` and read §3 "Red Moon Practice (iOS app)" in
full. **The ADR 0147 region split is live and correct** — "in the EEA and Switzerland
the counting is off until you turn it on, and everywhere else — including the UK — it
starts on" — and the lawful-basis paragraph correctly scopes the consent wording to
the EEA/CH rather than claiming opt-in everywhere. Subscriptions, Aptabase-in-the-EU
and the no-IDFA line are all accurate. Nothing there needs undoing.

**What is wrong: the microphone paragraph is incomplete.** It reads only —

> **Your recordings:** Practice takes you record with the microphone are saved
> locally on your device. They are never uploaded or shared.

— which never mentions the **tuner**, the app's other (and for most players *first*)
microphone use. A privacy policy linked from the App Store listing that omits a
disclosed permission's actual purpose is a real gap, and it's the same omission the
`NSMicrophoneUsageDescription` string carried until it was fixed here. Replace with:

> **Microphone:** The microphone is used for two things: the tuner, which listens to
> a played string to work out its pitch, and the practice takes you choose to record,
> which are saved locally on your device. Neither is ever uploaded or shared — the app
> has no audio upload path. The microphone is the only system permission the app
> requests; it does not ask for access to your music library.

⚠ `uk-site` **auto-deploys to prod on every push — there is no staging gate**, so make
this edit deliberately. Also confirm in a browser that the §3 heading actually carries
an `id` of `red-moon-practice`; the fetch could not see one, and the Privacy Policy URL
above depends on it.
- `docs/site/privacy.html` is now **redundant** — delete once the section is live.

**Support URL — DECIDED 2026-08-07: `decooperations.co.uk`, not `.click`.**
`https://decooperations.co.uk/redmoon/support`, served from the same Vercel site as
the marketing page and the privacy policy. This supersedes the earlier plan to put
it on AWS under `.click` (which had only ever been chosen to echo the
`click.decooperations.pocket` bundle namespace — a bundle id is not a hosting
decision, and it isn't visible to anyone).

Everything now lives on **one host, one repo, one deploy**: support, marketing and
privacy. That removes the split-brain that already produced one real bug — the
support *mailbox* is `@decooperations.co.uk` while the page was to be hosted on
`.click`, and this file previously printed the address as `support@decooperations.click`,
which would have shipped a dead support address. With a single domain that class of
typo has nowhere to live.

- Source file: `docs/site/support.html` → route `/redmoon/support`
- Marketing page's Support links are now **same-host relative** (`/redmoon/support`)
  rather than absolute `.click` URLs
- Zero-deploy fallback if the route slips: point Support URL at the existing
  `decooperations.co.uk/contact` form (loses the iOS-17 / your-files expectations
  the dedicated page sets)

Contact email: `support@decooperations.co.uk` (Google Workspace — see
`docs/site/DEPLOY.md`). It is what `support.html`, `redmoon-privacy.html`,
`docs/privacy-policy.md` and — since ADR 0145 — the app itself all use. Confirm it
exists / receives before submission. Marketing URL: leave blank for v1 (full
marketing site is a post-launch project; point the Marketing URL at it later — no
new build needed).

## Header and search art — iOS 27 (2026-11-16)

Two images the App Store shows from iOS 27 on: the **product page header** and the **search result
artwork** (ADR 0279 D3: they follow the screenshots). Both are the designer's Nov 2026 lockup, *Red
Moon / PRACTICE STUDIO*, centred on the frames' near-black with the same terracotta glow, so the
header, the search art and the ten frames read as one set. Upload them in App Store Connect's
**Asset Library**, which takes them without a build or a version. The finished pair is in
`~/Documents/Red Moon Screenshots 2/appstore-2026-11-16/headers/` (the lockup with its crescent),
with a wordmark-only pair beside it in `wordmark-only/`.

| Placement | Size | Safe area (Apple's) | File |
|---|---|---|---|
| Product page header | 3840×1646 (21:9) | 1646×661 at (1097, 493) | `header.png` |
| Search result | 3840×2560 (3:2, the largest; 1920×1280 is the smallest) | 2168×1030 at (836, 765) | `search.png` |

The sizes and safe areas are from *Creative assets specifications* in App Store Connect Help, read on
2026-11-16. Apple's rules: no alpha channel, JPEG or PNG, critical art inside the safe area with the
background running to the edges, and a **4+** age rating whatever the app's own. Apple also offers a
single 16:9 *universal* asset (5244×2950) for both placements. It isn't used, because the y offset of
its listed safe area isn't centred and nothing explains why.

**To draw them again** (after a logo revision, for instance):

```sh
L="$HOME/Documents/Red Moon Nov 2026 Logos"
swift scripts/appstore-headers.swift "$L/red_moon_logo_transparent_for_blood_moon_studio+logo.svg" <out> --guides
```

The `-logo` file is the same lockup without the crescent. `--guides` also writes `*-guides.png` with
the safe area outlined, for checking only, never for upload.

*Watch-out:* the lockups set **PRACTICE STUDIO as live text** (Futura, italic, weight 500), not as
outlines. AppKit's SVG renderer draws it upright, so the script cuts each `<text>` out and sets it
itself in the face the file names, and stops if that face isn't installed. Anything else that renders
these SVGs gets the same problem, a browser off Apple hardware included, since it has no Futura. For
the site and anywhere else, ask the designer for an export with the text converted to outlines.

## The iPad, for 1.7 (ADR 0413) — the pictures are chosen, the words are proposed, nothing pasted yet

App Store Connect won't take a version that runs on an iPad without at least one **13-inch** picture, and scales it for every
other iPad ([Apple's sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/),
read 2026-12-25): 2752×2064 on its side or 2064×2752 upright, or 2732×2048 and 2048×2732. Ours are on their side.

**The frames** are chosen and made: *Screenshots — 1.7*, below. The captions are the iPhone's where the screen is the same one, so the
two sets tell one story (ADR 0279).

**Words that stop being true with 1.7**, in this file and in App Store Connect:

- **Description:** *"Nothing you play leaves your phone unless you send it yourself."* Proposed: *"Nothing you play goes anywhere
  unless you send it yourself."* The line after it already says *your device*.
- **Description, new, after *Make it yours*.** Proposed: *"**On iPhone and iPad** • On an iPad, your loops, notes and tab sit beside
  the song, and a routine's blocks beside the one you're playing • One plan covers both"*. It leaves out syncing, because there is
  none (ADR 0382 D6), and Help & FAQs says so.
- **Description, One plan** (ADRs 0378 D9 and 0415). Proposed, as the app's own plan screen has it: *"Your songs and loops, the
  Metronome, the Journal, everything in the Toolkit and one puzzle, Name the note, are free. The plan is for practising: drills,
  routines, Today's session, the loop trainer and the other fifteen puzzles. It also saves Metronome presets, and brings the other
  seven moons."* **The puzzles have to be named before the pictures go up**, because the eighth shows one that's on the plan
  (Guideline 2.3.2). The Metronome stays on the free list, with its grooves, chords and drone.
- **App Review notes, One plan** (ADR 0415), after *Every practising screen leads to it until the plan is bought*. Proposed: *"So does
  **Save as a preset**, behind the Metronome's bookmark."*
- **App Review notes**, a line of their own: *"**iPad:** the app runs in a window of any size, one window at a time. On an iPad the
  plan screen is behind **Practice** in the sidebar too."*

**Macs and Vision Pro:** App Store Connect offers the app on both unless it's told not to. ADR 0413 D7 recommends turning both off for
1.7, before it goes on sale. In *Apps ▸ Red Moon ▸ Pricing and Availability*, on Apple's help pages of 2026-12-25:

- under *iPhone and iPad Apps on Apple Silicon Mac*, untick **Make this app available**, then **Save**;
- under *iPhone and iPad Apps on Apple Vision Pro*, untick **Make this app available on Apple Vision Pro**, then **Save**.

## Screenshots — 1.7 (shot 2026-12-31, for iPhone and iPad)

Tomisin chose the frames, their order and their words on 2027-01-02, on a private page with every version side by side. The story
is still ADR 0279's. Against 1.6's ten, 2 has the band, 6 is the grooves and 8 is a puzzle, and *Your sources* and the take are out.

**iPhone**

| # | Verb | Headline | Capture (test) |
|---|---|---|---|
| 1 | WORK IT OUT | Loop the bar you can't play. Slow it down. | `AppStoreShots.testWorkItOut` |
| 2 | BUILD IT UP | Drums and chords behind your drills. | `AppStoreShots.testBuildItUpWithTheBand` |
| 3 | RUN IT | Line up the hard parts. Press play. | `AppStoreShots.testRunIt` |
| 4 | KEEP IT | Pick up where you left off. | `ManualShotsUITests.testJournalTimeline` |
| 5 | WORK IT OUT | Name the notes by ear. See them on the neck. | `ManualSongMapShots.testWatchOnTheNeck` |
| 6 | BUILD IT UP | Put a groove under your practice. | `AppStoreShots.testTheGrooves` |
| 7 | RUN IT | Today's session, shaped by your goals. | `ManualSessionShots.testSessionPlanning` |
| 8 | LEARN THE NECK | See the chords inside the scale. | `AppStoreShots.testChordsInTheScale` |
| 9 | KEEP IT | See the days you played. Never a score. | `AppStoreShots.testKeepItLog` |
| 10 | MAKE IT YOURS | Pick your moon. | `AppStoreShots.testHomeInEachMoon` |

**iPad**

| # | Verb | Headline | Capture (test) |
|---|---|---|---|
| 1 | WORK IT OUT | Loop the bar you can't play. Slow it down. | `AppStoreShots.testWorkItOut` |
| 2 | BUILD IT UP | Every drill runs against a click. | `IPadAppStoreShots.testBuildItUp` |
| 3 | RUN IT | Line up the hard parts. Press play. | `IPadAppStoreShots.testRunItPlaying` |
| 4 | BUILD IT UP | Drums and chords, in with the click. | `IPadAppStoreShots.testTheBand` |
| 5 | KEEP IT | See the days you played. Never a score. | `IPadAppStoreShots.testKeepIt` |
| 6 | YOUR STUDIO | All of it, a tap away. | `IPadAppStoreShots.testHome` |

The finished set is `~/Documents/Red Moon Screenshots 2/appstore-2026-12-31/`: `6.3/`, `6.9/` and `6.5/` for iPhone, `ipad-13/` for
iPad, with `captures/` and `frames.json` beside them. It was shot on an iPhone 17 Pro Max (the grooves on an iPhone 17) and an iPad
Pro 13-inch (M5), with iOS 26.5, on `main` as #595 and #596 went in, and neither changes a screen in the set. The two with the Journal
in them were taken again on 2027-01-01, when its search hint changed (#597).

**To put them up**, on the 1.7 version in App Store Connect:

- **First the description:** frame 8 is a puzzle that's on the plan, and *One plan* doesn't name the puzzles yet. The words are under
  *The iPad, for 1.7*, above. Everything else on the plan that the frames show is named there: drills, routines, Today's session and
  the moons (Guideline 2.3.2, as for 1.6's frame 10).
- **Then check they still match the app.** The accessibility work planned before 1.7 may lighten the Metronome's purple in dark mode
  (iPhone 6 and 10, iPad 4 and 6) and put a tick on *Follow* and *Grid* (1 in both sets). Shoot again whatever it changes.
- **iPhone:** take 1.6's ten out and upload `6.3/` in filename order. That's the only size the required slot took for 1.4. `6.9/` fits
  the optional large display.
- **iPad:** upload `ipad-13/` in filename order.

**To shoot them again**, from copies of two simulators that have settled (`docs/manual-shoot-list.md` says why). Once for each, by id:
`POCKET_SIM=<id> POCKET_SHOOT_SETTLE=1 ./scripts/shoot-manual.sh`. Then a run for each row, two at a time at most:

`POCKET_SIM=<id> POCKET_SHOOT_COPY=1 POCKET_SHOT_OUT=build/shots/<run> POCKET_SHOOT_ONLY="<tests>" ./scripts/shoot-manual.sh`

| Run | On | Tests | Why it's on its own |
|---|---|---|---|
| `by-ear` | iPhone 17 Pro Max | `ManualSongMapShots/testWatchOnTheNeck` | it wants a piece nothing has touched |
| `grooves` | a 6.3-inch iPhone | `AppStoreShots/testTheGrooves` | a Pro Max is taller, and cuts the row of Originals in half |
| `home` | iPhone 17 Pro Max | `AppStoreShots/testHomeInEachMoon` | Home says when something was last practised, so it comes before anything is |
| `iphone` | iPhone 17 Pro Max | `AppStoreShots/testWorkItOut` `AppStoreShots/testBuildItUpWithTheBand` `AppStoreShots/testRunIt` `ManualShotsUITests/testJournalTimeline` `ManualSessionShots/testSessionPlanning` `AppStoreShots/testChordsInTheScale` `AppStoreShots/testKeepItLog` | |
| `ipad-home` | the 13-inch iPad | `IPadAppStoreShots/testHome` | as Home on iPhone |
| `ipad` | the 13-inch iPad | `AppStoreShots/testWorkItOut` `IPadAppStoreShots/testBuildItUp` `IPadAppStoreShots/testRunItPlaying` `IPadAppStoreShots/testTheBand` `IPadAppStoreShots/testKeepIt` | |

Home's minutes, days and *Last practised* count from midnight on the day of the shoot. So an iPhone's Home and an iPad's that will stand
side by side, as on the website, are shot in the same clock hour.

Give each run a folder of its own. The pictures are in its `filed-partial/`, or, after a run with a failure, in the `.xcresult`
under its `runs/` (`xcrun xcresulttool export attachments --path <it> --output-path <dir>`). *No images filed* is right here: no
page of the manual has them.

Then a `frames.json` with the captures and the words above, and `swift scripts/appstore-frames.swift frames.json <out>`. It knows an
iPad's capture by its shape and writes `<out>/ipad-13/`. Non-breaking spaces (`\u00a0`) keep *Press play.*, *in with the click.* and
*Never a score.* together. Without them each of those headlines leaves its last words alone on a line.

iPadOS 26 draws a small arc in the bottom right corner of the screen, the handle for resizing a window. The script turns windows off on
an iPad before it shoots, so the corner is clean.

## Screenshots — 1.6 (shot 2026-11-24; the story is ADR 0279's, four frames changed) — history, superseded by 1.7's

Four frames change, decided by Tomisin on 2026-11-24; the other six are the same screens as 1.4.1's set
(checked capture against capture: 03 and 05 identical, 06 one pixel, 01 a playhead second, 08 two loop
tiles swapped, 09 a later week). The site led on three of the four.

| # | Verb | Headline | Capture (test → slug) | Change |
|---|---|---|---|---|
| 1 | WORK IT OUT | Loop the bar you can't play. Slow it down. | `AppStoreShots.testWorkItOut` | — |
| 2 | BUILD IT UP | Every drill runs against a click. | `AppStoreShots.testBuildItUpArpeggio` | **new**: an A minor 7 arpeggio drawing its neck, in place of *Alternate Picking*'s staircase over half a phone of black. Made through New exercise, since a fresh install seeds no arpeggio |
| 3 | RUN IT | Line up the hard parts. Press play. | `AppStoreShots.testRunIt` | — |
| 4 | KEEP IT | Pick up where you left off. | `journal/timeline` | **new**: the Journal, as on the site since 11-18 |
| 5 | YOUR SOURCES | Keep the lesson beside the part it's for. | `references/section` | — |
| 6 | WORK IT OUT | Name the notes by ear. See them on the neck. | `reference/watch-on-neck` | — |
| 7 | KEEP IT | Record a take. Note what you heard. | `journal/take-moments` | **new**: the take, moved from frame 4 and reshot (its screen says *Take 1* since ADR 0307); the loop ramp it replaces is gone |
| 8 | RUN IT | Today's session, shaped by your goals. | `reference/practice-hub` | — |
| 9 | KEEP IT | See the days you played. Never a score. | `AppStoreShots.testKeepItLog` | — |
| 10 | MAKE IT YOURS | Pick your moon. | `AppStoreShots.testHomeInEachMoon`: Blood in front, Jade and Cold behind | **new**: replaces plain Home (*Your method*). Three captures in one frame, `"behind"` in the manifest |

The finished set is `~/Documents/Red Moon Screenshots 2/appstore-2026-11-24/` (`6.3/`, `6.9/`, `6.5/`,
`captures/`, `frames.json`), shot on main's 1.6 (14) code on the iPhone 17 Pro Max simulator. **To update
1.6 in App Store Connect**, which starts with 1.5's frames: delete 02, 04, 07 and 10, upload
`02-build-it-up`, `04-keep-it-journal`, `07-keep-it-take` and `10-make-it-yours` from `6.3/`, and drag each
into its place. If the optional large-display slot holds frames, do the same there from `6.9/`.
**Done by Tomisin on 2026-11-24**, with the 1.6 description (Make it yours, the seven moons on the plan).

Frame 10 shows the themes, which are on the plan, so the description's **Make it yours** and **One plan**
lines say so (Guideline 2.3.2).

**To shoot them again:** as below, plus `AppStoreShots/testBuildItUpArpeggio` and
`AppStoreShots/testHomeInEachMoon`, **each in a run of its own**: the arpeggio run writes a drill and its
history, and the moon test passes `-moonTheme <raw>` per launch, which leaves nothing on the simulator.
Run the manual figures by test name (`POCKET_SHOOT_ONLY="ManualShotsUITests/testJournalTimeline …"`)
rather than whole passes; `testWatchOnTheNeck` needs a run of its own (pass `map`). On 2026-11-24 the
first `base` run lost `testPracticeHub` to dropped taps on a cold simulator and `testWatchOnTheNeck`
waited out 90 s of audio loading; both passed on a retry. A run with a failure files nothing, so export
its passing captures with `xcrun xcresulttool export attachments --path shoot.xcresult --output-path <dir>`.

### The site's landing screens

The site's landing page has ten screens in Blood Moon (`site` branch, `app/_media/shots/blood/<screen>.png`): the nine
frames above other than the themes frame, plus Home (`reference/home`). **Only Home is in the other seven moons too**
(`app/_media/shots/<moon>/home.png`), for the one section where a visitor picks a moon. So a screen that changes is one
picture to take again, and Home is eight. From 2026-11-25 to 2026-12-25 the whole page wore the moon a visitor picked,
and every screen was shot in all eight.

| Run | Moons | Tests | Site screens |
|---|---|---|---|
| Home | all eight | `ManualShotsUITests/testHome` | home |
| App Store | `blood` | `AppStoreShots/testWorkItOut` `testRunIt` `testKeepItLog` | song-player, routine, log |
| Manual | `blood` | `ManualShotsUITests/testJournalTimeline` `testTakeMoments`, `ManualPracticeShots/testPracticeHub`, `ManualReferenceShots/testReferencesSection` | journal, take, today, sources |
| Arpeggio | `blood` | `AppStoreShots/testBuildItUpArpeggio` | drill |
| Neck | `blood` | `ManualSongMapShots/testWatchOnTheNeck` | by-ear |

`POCKET_SIM="iPhone 17 Pro Max" POCKET_SHOOT_MOON="…" POCKET_SHOT_OUT=build/shots-moons/manual
POCKET_SHOOT_ONLY="…" ./scripts/shoot-manual.sh` per run, each its own erased device, as above. Give
`POCKET_SHOOT_MOON` even for Blood Moon alone: a moon run's images are named `<slug>@<moon>`, so nothing is filed over
the manual's own. Take them from the run's `export/` by the names in its `manifest.json`. They are 1320 px wide; the
site takes them at 900 (`sips --resampleWidth 900`).

**`POCKET_SHOOT_MOON="blood blue jade corn silver pink harvest cold"` runs a test once per moon, on one seeded
device** (`ManualShotCase+Moon`; the script forwards it to the test runner and refuses a name that isn't a `MoonTheme`
raw value, since the app would quietly shoot Blood Moon). One device, not one per moon, because **the seed isn't the
same twice**: shot on eight erased devices on 2026-11-25, Home's *Jump back in* named three different songs across the
moons, so picking a moon would have changed more than the colours. Seeded once, Home says the same thing in every one.

On that shoot the drill's name field failed twice (it is now tapped until it has focus) and its count-in twice; each
passed on a retry.

## Screenshots — 1.4.1 (reshot 2026-11-16 for ADR 0292; the story is ADR 0279's) — history, superseded by 1.6's

Ten frames, one story: the four verbs twice, then the roof. Shot dark at 09:41 on the iPhone 17 Pro
Max simulator by the manual's harness, with the plan unlocked (no padlocks, no prices: Guideline
2.3.7), and captioned by `scripts/appstore-frames.swift`. The finished set is in
`~/Documents/Red Moon Screenshots 2/appstore-2026-11-16/`: **`6.3/`** (1206×2622), `6.9/` (1320×2868)
and `6.5/` (1242×2688), with the captures in `captures/` and the manifest that captioned them,
`frames.json`, beside them. Upload **`6.3/`**, in filename order: App Store Connect's one required iPhone
slot is now *iPhone with Dynamic Island (medium display)*, which takes only 1206×2622 or 1179×2556. It
rejected the other two sizes there on 2026-10-27 ("File dimensions are invalid"). The 6.9" set fits the
optional *large display* slot; App Store Connect scales the 6.3" set for every size left empty.

The storyboard and the captions are unchanged from 1.4's set (`appstore-2026-10-27/`). Only the colours
moved: 1.4.1 makes Red Moon red (ADR 0292), so the app's teal and blue became terracotta, and the
frames' verb and glow went with them. Shot on main at 2f4719f, the 1.4.1 (11) cut.

| # | Verb | Headline | Capture (test → slug) |
|---|---|---|---|
| 1 | WORK IT OUT | Loop the bar you can't play. Slow it down. | `AppStoreShots.testWorkItOut` (Binta's *Chords* at 0.75×, gridlines off) |
| 2 | BUILD IT UP | Every drill runs against a click. | `exercises/run-live` |
| 3 | RUN IT | Line up the hard parts. Press play. | `AppStoreShots.testRunIt` (*Open mic, Friday*) |
| 4 | KEEP IT | Record a take. Note what you heard. | `journal/take-moments` |
| 5 | YOUR SOURCES | Keep the lesson beside the part it's for. | `references/section` |
| 6 | WORK IT OUT | Name the notes by ear. See them on the neck. | `reference/watch-on-neck` |
| 7 | BUILD IT UP | Ramp a loop up to full speed. | `reference/loop-automator` |
| 8 | RUN IT | Today's session, shaped by your goals. | `reference/practice-hub` |
| 9 | KEEP IT | See the days you played. Never a score. | `AppStoreShots.testKeepItLog` (the Practice log stepped back to last week) |
| 10 | YOUR METHOD | Your songs, drills and routines, in one place. | `reference/home` |

**To shoot them again:**
1. `POCKET_SIM="iPhone 17 Pro Max" POCKET_SHOT_OUT=build/shots-appstore POCKET_SHOOT_ONLY="AppStoreShots/testWorkItOut
   AppStoreShots/testRunIt AppStoreShots/testKeepItLog" ./scripts/shoot-manual.sh` for frames 1, 3 and 9. Their images land in `build/shots-appstore/export/`, named in its `manifest.json`.
2. `POCKET_SIM="iPhone 17 Pro Max" POCKET_SHOT_OUT=build/shots-appstore-manual POCKET_SHOOT_PASS="base player exercises map" ./scripts/shoot-manual.sh`
   for the rest (`filed-partial/`).
3. Copy the ten captures into the set's `captures/`, then
   `swift scripts/appstore-frames.swift frames.json <out>`. Start from the last set's `frames.json`
   rather than the table. It has the non-breaking spaces (`\u00a0`) that keep *a click* (frame 2) and
   *full speed* (frame 7) together. Without them each headline leaves its last word alone on a line.

*Watch-outs:* frame 10's *Jump back in* names *I'd Rather Go Blind (Cover)*, one of the seed's covers
credited to Jack Trader, so a real song title is on screen (in 1.4's set it was frame 4's take, and that
set passed review). Frame 9 is **last week**, not this one: the seed is dated back from the day of the
shoot, so the current week holds only the days gone by, and the 2026-11-16 shoot, on a Monday, drew one
bar. Last week is always whole. Its header reads the dates, with a *This week* button beside them.
Frame 5's links read `example.com`. The practice log's
lower half (`journal/month-heatmap`) is unusable as a frame: its header ghosts under the navigation bar,
and it ends on *0 Mastered*.

## Screenshots — REVISED shoot guide (re-shoot, 2026-07-21) — history

**Why re-shoot:** the `appstore-final/` set was shot **2026-07-16** and now predates
a batch of UI-changing merges (all Jul 20–21): Home regrouped into titled sections
(ADR 0102 / #159), search-first chord picker (ADR 0103 / #160), centralised Journal
(ADR 0100 / #157), 9th-chord grips (#158), pinch-zoom focal + loop-edge snap
(ADR 0098/0099), plus the net-new **Hear** audio surfaces (ADR 0097). Sequence the
shoot **after** Hear merges so the build and the shots match.

**Target size — CONFIRMED 6.5" / 1242×2688 (2026-07-22).** ASC rejected a 1320×2868
upload ("dimensions should be 1242×2688 / 1284×2778 …") — this listing exposes the
**iPhone 6.5" Display** slot only. Workflow that worked: shoot on the **iPhone 17 Pro
Max simulator** at native **1320×2868**, then **downscale** to 1242×2688 with
`sips -z 2688 1242` (downscaling stays crisp — unlike the old 16 Pro 1206×2622 set that
was *upscaled* → soft; the 0.4% aspect difference is invisible). Final upload set lives
in `Documents/Red Moon Screenshots 2/appstore-2026-07-22/upload-6.5/`.

### Verified working recipe (2026-08-07) — start here

Every line below was run and confirmed on the day. Device: **iPhone 17 Pro Max**
(`93C716BA-F669-4E25-92BD-0D76411B4203`), native capture **1320×2868**.

```bash
DEV=93C716BA-F669-4E25-92BD-0D76411B4203
xcrun simctl boot $DEV
xcodebuild build -scheme Pocket -configuration Debug \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro Max" -derivedDataPath /tmp/shots-dd
xcrun simctl install $DEV /tmp/shots-dd/Build/Products/Debug-iphonesimulator/Pocket.app
xcrun simctl launch $DEV click.decooperations.pocket -seedScreenshots -appearance dark
# re-apply after EVERY launch — a relaunch resets it
xcrun simctl status_bar $DEV override --time "9:41" --batteryState charged \
  --batteryLevel 100 --cellularMode active --cellularBars 4 \
  --dataNetwork wifi --wifiMode active --wifiBars 3
xcrun simctl io $DEV screenshot raw/01-hero.png
swift scripts/prep-shot.swift raw/01-hero.png upload/01-hero.png   # 1242×2688, opaque
```

⚠ **`xcrun simctl ui $DEV appearance dark` DOES NOT WORK.** `simctl` reports `dark`
and the app still renders the cream light theme, across a relaunch. Pass
**`-appearance dark`** as a launch argument instead: `AppearancePreference` is an
`@AppStorage("appearance")` value, and iOS reads `-key value` launch arguments as
UserDefaults, so this sets the app's *own* preference and sidesteps the system one
entirely. The final set is dark by decision, so getting this wrong wastes a whole shoot.

⚠ **Alpha must be flattened — ASC rejects a PNG with an alpha channel, and `sips`
will not reliably remove one.** `scripts/prep-shot.swift` downscales and flattens in a
single pass by drawing into an opaque `noneSkipFirst` CGContext. Verify with
`sips -g hasAlpha`.

⚠ **Seed audio is not in the repo and has been lost once already** (the July shoot's
files were gone by August). It now lives outside git at
`~/Documents/Red Moon Screenshots 2/seed-audio/`. `ScreenshotSeed` reads the
**filename** as the song title, and only `Red Moon`, `I Don't Trust Myself With Loving
You` and `I'd Rather Go Blind` have artist/BPM/key/loop metadata written for them.
The simulator's `AVAudioFile` decodes AAC but **silently fails on mp3** — convert
first: `afconvert in.mp3 out.m4a -d aac -f m4af`.

**Clean status bar (don't crop — normalise):** slots demand exact pixel dimensions,
so you can't crop the clock/battery/signal off and submit a shorter image. Instead
override the Simulator status bar to Apple's canonical clean state before every shot:
```bash
# boot the sim, then override once per boot:
xcrun simctl status_bar booted override \
  --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularMode active --cellularBars 4 \
  --dataNetwork wifi --wifiMode active --wifiBars 3
# navigate to each screen, then capture:
xcrun simctl io booted screenshot 01-hero-loop.png
```
Loop-trainer shots (#1/#2) need a **local audio file** imported into the sim first
(Apple Music can't be tapped); everything else runs off seeded content.

**FINAL SET — SHOT 2026-08-07.** Ten frames, dark, 1242×2688, alpha flattened, at
`~/Documents/Red Moon Screenshots 2/appstore-2026-08-07/upload-6.5-dark/`
(raw 1320×2868 masters beside it in `raw-1320x2868/`). Upload in filename order.

| # | File | What it shows |
|---|---|---|
| 1 | `01-hero-waveform` | Red Moon playing, 92 BPM, three saved loops with target speeds — the moat |
| 2 | `02-save-as-loop` | A–B drawn, **Save as loop**, at 0.75× — and 92 BPM has become 69, so the pair shows the tempo following the speed |
| 3 | `03-tuner` | "You're in tune!", needle centred on E². **Free surface** — the 2.1 mitigation, and the most legible frame at thumbnail size |
| 4 | `04-home` | Grouped hero with **Jump back in** populated (an app in use, not freshly installed) |
| 5 | `05-scale-drill-running` | A Minor Pentatonic mid-run: 80 BPM · Andante · **quarters** (ADR 0121's note rate) and the **command** stage lit |
| 6 | `06-routine` | Seven blocks mixing exercises with **loops from the user's own song** + rests — the "chain it into a session" claim, shown |
| 7 | `07-metronome-automator` | Automator By Bars, +5 every 4 bars to 110, staircase and Step 1/5 |
| 8 | `08-chord-placer` | Custom chord editor, "Looks like" resolving to **Cmadd9/D♯ 2nd inv** live |
| 9 | `09-chord-run` | Current grip large, **Next** ghosted beside it |
| 10 | `10-library` | Sorted by **Mastery**, so sections read *Polished · Solid · Needs work* rather than A–Z |

Notes for whoever reshoots next:
- **Sort the library by Mastery, not Title.** Alphabetical gives section headers of
  "F", "I", "L" — an index. Mastery gives *Polished / Solid / Needs work*, which says
  something about practice.
- **Shoot run screens mid-run.** The idle version truncated the exercise title ("A Minor
  Pentato…"); during a run the 4/4 chip disappears and the full name fits.
- **Watch the translucent nav bar.** A row caught half-scrolled under it smears behind
  the title and reads as a rendering glitch. Scroll so a header or a gap sits under it.
- Slot 3 leads with the tuner deliberately: only the first three appear on the install
  sheet, and a free, instantly-readable tool earns that place over a third loop screen.
  ASC ordering is drag-and-drop, so this is cheap to change without reshooting.

Old set (superseded): `Documents/Red Moon Screenshots 2/appstore-final/` (01–08,
1242×2688, shot 2026-07-16).

## Pre-submission checklist

### 1.4 (10), the resubmission on 2026-11-08: work through this one first

1.4 (8) went to review on 2026-10-27 and was pulled on 2026-11-02. Build 9 was a second upload. The
10-26 list below still describes App Store Connect's setup; tick what's still open there as you pass
it. This block covers only what's different for build 10.

**In the repo, before the archive**
- [ ] The prep PR merged (`pocket-417`): build 10, the file-timestamp declaration in
      `PrivacyInfo.xcprivacy`, the `[1.4]` CHANGELOG cut and this What's New
- [ ] main's UI job green **on that merge** (`scripts/main-ui-green.sh`). It changes `project.yml`, so
      the UI job runs on it
- [ ] `/ready-to-ship` clean (run 2026-11-04 on 39194ef: lint, build, 4,422 unit tests, the Release
      build; it found the manifest gap this PR fixes)
- [x] The ten App Store frames checked against the app as it is now (backlog item 21). Done
      2026-11-05, each 10-27 frame beside a fresh capture of its subject on iPhone 17 Pro: no screen in
      them has changed. Only seed state differs: frame 4's take is now on *Binta*, frame 9's month is
      November, frame 10's *Jump back in* names another song. Frame 6 is the loop's door to *Watch it
      on the neck* (ADR 0254), which ships; the section's door is the one ADR 0291 holds back

**The build**
- [ ] Archived from main's head in Organizer with **Xcode 26.5**. After `xcodegen generate`, re-tick
      automatic signing on **Pocket and PocketShare**
- [ ] On upload, leave *Manage Version and Build Number* **off**, so the build stays 10 and matches
      the CHANGELOG. 9 came from it renumbering a second upload
- [ ] 1.4 (10) processed, and swapped in for build 8 on version 1.4. No *ITMS-91053 Missing API
      declaration* email this time

**App Store Connect**
- [ ] Pay once reads **£4.99** (ADR 0280)
- [ ] Description and What's New pasted again through `./scripts/export-listing.py --copy`, since
      both changed after 10-27
- [ ] Screenshots: the 10-27 set stays. The frame check above found nothing to reshoot
- [ ] Review notes: unchanged, and re-checked on 2026-11-04 (*Try the demo* is in the empty Song
      library on a fresh install, *Restore purchases* is on the plan screen)
- [ ] Submit, with **Manually release this version**

**On the phone:** no TestFlight round (decided 2026-11-02). The sandbox pass ran on 2026-11-04 on a
`run-device.sh -s` build from 39194ef: an account switch, then the free week bought.

### 1.4 (2026-10-26): the first submission's list

**App Store Connect**
- [x] The version record renamed from 1.2 to 1.4 (2026-10-26)
- [x] The new age-rating questions answered (2026-10-26). Since 2026-01-31, App Store Connect won't
      take an update without them
- [x] Paid Applications Agreement active (checked 2026-10-26)
- [x] Subscription group **Red Moon** created, with the display name *Red Moon* (English U.K.)
- [x] The monthly, `click.decooperations.pocket.plan.monthly2`, created in it: 1 month, £0.99
- [ ] The monthly's introductory offer: Free, 1 week, all countries, no end date
- [x] Pay once, `click.decooperations.pocket.plan.payonce`, created: non-consumable, £14.99
- [ ] Pay once's price moved to **£4.99** (ADR 0280), and 1.4 pulled from *Waiting for Review*,
      given the new description, and resubmitted
- [ ] Family Sharing **off** on both (ADR 0259). It can't be turned off once it's on
- [ ] Read the US prices App Store Connect generated for both products, and decide whether to keep
      them (ADR 0256 D1)
- [ ] A review screenshot of the plan screen on **both** products, from the TestFlight build
- [ ] The old *Red Moon Pro* products (`…pro.monthly`, `…pro.annual`) confirmed removed from sale.
      `…plan.monthly` is spent: never reuse it (ADR 0277)

**The build**
- [ ] #383 merged, and main's UI job green (`scripts/main-ui-green.sh`, ADR 0255)
- [ ] Archived from main in Organizer with **Xcode 26.5**, not `testflight.yml`, which is pinned to
      Xcode 16. Apple has refused uploads not built with the iOS 26 SDK since 2026-04-28. After
      `xcodegen generate`, re-tick automatic signing on **Pocket and PocketShare**
- [ ] 1.4 (8) processed, and attached to version 1.4

**On the phone (TestFlight, sandbox)**
- [ ] Purchases: never bought → the plan screen · the free week and Home's countdown · cancel ·
      Pay once · Pay once while the monthly renews → the cancel-the-monthly flow · reinstall and
      Restore purchases · lapsed. A sandbox account gets the free week once per group, so use a
      fresh tester to see it again
- [ ] Save to Red Moon from YouTube, Files and Photos: never bought, lapsed, on the plan
- [ ] Still owed from #379: Mail, Messages and AirDrop; a WhatsApp `.opus` voice note; ~~the *Added*
      alert over a running routine~~ (it waits for the routine to be closed, ADR 0406 D5)
- [ ] Upgrade 1.3 (7) → 1.4 (8), on a device that doesn't hold your own practice history. 1.3 (7)
      expires from TestFlight in early December

**The listing**
- [ ] Name *Red Moon Practice Studio* (done), subtitle and keywords
- [ ] Promotional text replaced
- [ ] Every text field pasted through `./scripts/export-listing.py --copy <field>`, never from this
      file. The description carries the *One plan* block, the promise and **the EULA line at the end**
- [ ] The description's £ prices: if English (U.K.) is the only English localization, every
      storefront reads them. Decide whether to add English (U.S.)
- [ ] *What's New — 1.4* pasted
- [x] Screenshots: the 1.4 set is shot (see *Screenshots — 1.4*). No price, padlock or "free" in any
      of them (2.3.7)
- [ ] Screenshots uploaded to version 1.4, in filename order, after deleting the 1.1 set it carried
      over (which predates the hub, the sheets, References and the plan)
- [ ] App Privacy re-checked, *Purchases* included
- [ ] App Review notes pasted, after the sandbox pass confirms the plan sentence

**Submit and release**
- [ ] One submission: version 1.4 (8), the *Red Moon* group, the monthly and Pay once. A new group
      goes to review with its first subscription and a build that shows it (what cost 1.1 two
      cycles)
- [ ] Version release: **Manually release this version**
- [ ] On approval: release it, then **turn availability back on** (Pricing and Availability ▸ App
      Availability). It has been off since 2026-08-07, and nothing in App Store Connect warns you
- [ ] `uk-site`: the prices, the founding-price wording, the free line, *practice studio*, privacy
      §Purchases and the terms. Keep the `#red-moon-practice` anchor. Push at go-live, with the real
      App Store link
- [ ] Tag `v1.4` on main

### History: the free release and 1.1. Don't work from these

**For the free release (ADR 0237), before anything below:**
- [ ] Both `…pro.annual` and `…pro.monthly` and the **"Red Moon Pro"** group removed from
      sale in App Store Connect
- [ ] Description pasted from above, with **no** subscription or EULA lines, no usage
      counts, and no "no ads" as a selling line
- [ ] Promotional text and review notes carry no subscription wording
- [ ] No screenshot shows the paywall, a padlock or a PRO badge
- [ ] App Privacy: nothing declared under Purchases
- [ ] App Privacy: **Product Interaction removed** — there is no analytics (ADR 0239);
      the three contact-form types stay
- [ ] `decooperations.co.uk/privacy` Red Moon section: usage counts, the region split,
      *Settings ▸ Privacy* and Aptabase removed, matching `docs/privacy-policy.md` (ADR 0239).
      Written in `uk-site` PR #75, with the free-price and file-sending changes; merge it
      when the free build is live
- [ ] Paid Applications Agreement kept or dropped — the owner's call

**The 1.1 checklist, kept as history:**
- [ ] Subtitle, promotional text, keywords, description entered (above)
- [ ] ~~🔴 **Terms of Use (EULA) URL is in the Description**~~ — **no longer applies**:
      Red Moon sells no subscription (ADR 0237). The 1.1 note, for the record:
      `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`, bare text, at
      the end. **This is what rejected 1.1 (3) on 2026-08-08**, automatically and before
      any human review. Guideline 3.1.2 wants it in the metadata *as well as* in the
      binary; the binary half has been right since ADR 0144 (`PaywallView` + Settings ▸
      About), so the description is the only place that can fail. Re-check this on every
      version whose description is retyped — a locked, released version's description
      cannot be edited, so the mistake is only ever fixable *before* approval.
- [x] **10 screenshots re-shot 2026-08-07** on iPhone 17 Pro Max, dark, clean 9:41 bar,
      downscaled to 1242×2688 and alpha-flattened — every file verified `hasAlpha: no`.
      At `~/Documents/Red Moon Screenshots 2/appstore-2026-08-07/upload-6.5-dark/`
- [ ] Upload those ten to the **6.5" slot** in filename order (ASC keeps the previous
      version's screenshots when you create a new version, so **delete the July set
      first** — otherwise 1.1 ships 1.0's images)
- [ ] `support@decooperations.co.uk` mailbox live — **the app now ships this address**
      (Settings ▸ About ▸ Contact Support, and in plain text inside an FAQ answer,
      ADR 0145), so a dead mailbox is now a bug in a shipped build, not just a
      broken link on a page
- [x] "Red Moon Practice" section added to decooperations.co.uk/privacy — **live and
      ADR-0147-correct as of 2026-08-07** (verified by fetching the page)
- [x] Live site: §3 microphone wording — **DONE 2026-08-07**, see the item above
      ⚠ Editing that page is JSX, not HTML: a plain space between `</strong>` and the
      next word does **not** survive the build. Use `{' '}`. Four words on the live
      privacy policy were joined to the ones before them ("own copy**inside**",
      "practice takes**you**", "counts**Unless**", "counts**these**") — two of them
      pre-existing. All fixed; every built page was swept for the pattern.
- [ ] Live site: confirm the §3 heading's `id` is `red-moon-practice` so the anchored
      Privacy Policy URL actually lands
- [x] **Support page is LIVE at `decooperations.co.uk/redmoon/support`** — verified
      2026-08-07. It was already deployed and this checklist never knew: the real page
      is a **Next.js route** (`app/redmoon/support/page.tsx` on the `uk-site` branch),
      not the static `docs/site/support.html` this file kept pointing at. Its content
      was checked against the shipping app and is accurate — free surface per ADR 0144,
      analytics wording per ADR 0147, and "Today's session" really does ship (Pro-gated
      `PlannerView`). ⚠ `docs/site/support.html` is therefore **redundant**, exactly
      like `privacy.html`: the live page is richer and diverged long ago. Edit the
      route, never the local copy — and delete the local copy so nobody edits the
      wrong one.
- [x] Live site: §3's microphone paragraph now covers the **tuner** as well as practice
      takes, and states the mic is the only permission requested (2026-08-07). The
      audio-files bullet also gained ADR 0148's "we keep our own copy" fact, which it
      predated
- [ ] Support URL + Privacy Policy URL pasted into the form
- [ ] ~~App Privacy answered: Product Interaction → Analytics → not linked, not tracking (ADR 0120)~~ — superseded: analytics removed by ADR 0239; see the free-release list above. The original line: **Unchanged by ADR 0147** — the nutrition label encodes collection type, linkage and tracking, none of which the region split moves
- [x] ~~`APTABASE_APP_KEY` set in `project.yml` from the real EU-region app key (done 2026-07-29)~~ — the key, the SDK and `AptabaseSinkTests` were all removed by ADR 0239
- [ ] Category: Music (primary) / Education (secondary)
- [ ] Age rating questionnaire → 4+
- [ ] Price: Free · Availability set
- [x] **Archived and uploaded 2026-08-07 — "Pocket 1.1 (3) uploaded".** Done in **Xcode**,
      not the CLI: only *Apple Development* certificates were installed, and an App Store
      upload needs an *Apple Distribution* one, which only automatic signing creates.
      ⚠ The repo checks in `CODE_SIGN_STYLE: Manual` for CI determinism and `xcodegen
      generate` rewrites the project — so **re-tick "Automatically manage signing" +
      team 2L35PZ86GP after every regenerate**, and set the destination to *Any iOS
      Device (arm64)* or Archive stays greyed out. ("Pocket" in the upload dialog is the
      internal `PRODUCT_NAME`; `CFBundleDisplayName` is Red Moon.)
- [ ] Build finished processing and attached to **version 1.1**
- [ ] **What's New** filled in — paste-ready copy is in the section above. Required for a
      new version, and read by App Review and by new visitors on the product page
- [x] **Add for Review → Submitted 2026-08-07 15:30**, submission
      `b4535945-c425-4de7-8d58-fbc4b1bb4aaf`, four items: iOS App 1.1 (3) · Red Moon Pro
      Annual · Red Moon Pro Monthly · **Red Moon Pro (Subscription Group)**.
      ⚠ **The first-subscription rule, in full** — it cost two cycles today. A first
      auto-renewable subscription must be reviewed *with an app version binary that
      surfaces the purchase* **and** *with its subscription group*. The group is a
      separate reviewable object with its own display-name localization; adding only the
      two products leaves "must be submitted with its subscription group" and no obvious
      next step. Pulling the app version out strands the subscriptions as well.
      ⚠ **Withdrawing before review is free** — not a rejection, no mark on the account,
      no queue penalty. And **App Review Information stays editable while Waiting for
      Review**, so a forgotten note can still be pasted after submitting (unlike the
      binary). Save, then reload to confirm it stuck — ASC discards unsaved fields
      silently.
- [ ] 🔴 **TURN AVAILABILITY BACK ON once 1.1 is approved.** 1.0 was removed from sale
      2026-08-07 (done) while 1.1 is prepared, so the app is currently **not on the
      store at all**. Nothing will remind you: an approved 1.1 with no availability
      just sits there, downloadable by no one, with no warning anywhere in ASC.
      Pricing and Availability ▸ App Availability ▸ Manage ▸ re-select the territories
- [x] "Dont" → "Don't" in the seeded library — already fixed (no `Dont` remains in the source)
- [ ] **Photos, add-only (ADR 0351 D2, 2026-12-09):** `NSPhotoLibraryAddUsageDescription` added so a
      month's recap picture can be saved with *Save Image*. The app still has no key to **read** the
      library. The live privacy policy's "the microphone is the only system permission" is now wrong:
      owed a `site` PR. Mention it in the review notes for the release that ships it.
- [x] Permission audit: the app now requests **one** permission, the microphone.
      `NSAppleMusicUsageDescription` was removed (no MusicKit, no `MPMediaLibrary`;
      `SongRef.appleMusic` is test-only), and the mic string was rewritten to say
      "Red Moon" — not the internal target name "Pocket" — and to cover the **tuner**
      as well as recording. ADR 0115 §7 reused ADR 0069's string without widening its
      wording, and a purpose string that doesn't match actual use draws 5.1.1.
      **If any Apple Music browse path is ever built, re-add the string in that commit.**
