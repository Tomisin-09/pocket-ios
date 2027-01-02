# Changelog

All notable changes to Red Moon Practice (internally *Pocket*) are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/).

Sections are cut at the commit that bumped `CURRENT_PROJECT_VERSION` in `project.yml`,
which was the only durable record of where a build was taken until 1.4, the first version tagged
(`v1.4` and `v1.4-build10`, both on `7d1a250`; 1.4.1's `v1.4.1` and `v1.4.1-build11` are on `6c9e00d`,
the lock-screen change merged after its cut, which is where build 11 was archived; 1.5's `v1.5` and
`v1.5-build13` are on `13a2b3f`, build 13's commit; 1.6's `v1.6` and `v1.6-build14` are on `8557b69`,
build 14's commit):
build 2 at `8062382` (2026-07-22), build 3 at `de4614b` (2026-08-07), build 4 at the 1.2
cut (2026-08-12 — squash hash added on merge, as the others were), build 5 at the beta-grant
fix (2026-08-18 — the closed beta's second build, cut because build 4 walled every tester
out of the app), build 7 at the 1.3 cut (2026-09-10 — squash hash added on merge), build 10 at
the 1.4 cut (2026-11-04), build 11 at the 1.4.1 cut (2026-11-16), build 13 at the 1.5 cut (2026-11-22), build 14 at the 1.6 cut (2026-11-24), build 15 at the 1.6.1 cut (2026-11-26). **There is no build 6 here**: it was uploaded to TestFlight from
`pocket-273-beta-grant-unconditional` and never merged, so no commit on `main` records it.
**Nor are builds 8 and 9**: 8 went to review on 2026-10-27 without a section of its own and was
pulled on 2026-11-02, and 9 was a second upload of the same code. Both are inside 1.4's section,
because neither was released. **Nor is build 12**: it was uploaded from `55c1d9f` on 2026-11-22
and replaced by 13 before review, to take the *Remove copy* fix. One `### Added`
group straddled that line — collection sessions landed after the 1.0 build was cut,
ear training before it — so 1.0 and 1.1 each carry their own copy of that heading.

## [Unreleased]

### Added
- **Feel the song** (ADR 0441). Two haptics, both off until you turn them on in Settings ▸ Sound & feel. **Feel each bar** taps on the
  first beat of every bar as a song plays, so you can keep your place with your eyes on the neck; the song needs its tempo and its 1.
  **Feel the song as you drag** ticks for each marker, loop, bar and beat you drag over. Free, and for iPhones: an iPad has no haptics,
  and no longer shows the switch for them.
- **A plainer font, if you'd rather** (ADR 0440). **Plain font**, in **Settings** under **Appearance**, writes everything in the font iOS uses
  in place of Red Moon's own. The widgets and **Save to Red Moon** change with it.
- **Red Moon on the iPad** (ADRs 0382, 0413). A sidebar holds every place in the app, beside what you're doing when the iPad is on its
  side and a tap away when it's upright. The song player has your loops, markers and snags in view with a bigger waveform, and the
  song's tab follows along under the loops. An exercise has your notes and takes beside it, and a routine its blocks. The Metronome
  has the band and the ramp open beside the tempo, and the Journal has the Practice log. It turns any way up, and fits beside another
  app. What you do on one device stays on it: Help & FAQs says how to take a copy across. The plan covers both.
- **Then and now: hear an older take beside a newer one** (ADR 0397). When a loop or an exercise has more than one take, each
  take's screen has a row for it. It puts the first take you recorded above this one, each with its own play button and strip.
  One plays at a time and each keeps its place, and either can be changed for another take. Red Moon says nothing about the
  playing: you're the one listening. Free.
- **Widgets, and buttons for Control Center** (ADR 0396). On the Home Screen: **Last song**, which goes back to the song you
  practised last, **Metronome**, which starts the click at the tempo it last played, and **Tuner**. On iOS 18 and later,
  **Metronome** and **Tuner** are also buttons for Control Center, the Lock Screen and the Action button. All free. They
  wear your moon theme. If a tap would lose something you're in the middle of, Red Moon asks first.
- **Start and stop the click without opening Red Moon** (ADR 0405). The Metronome widget's **▶** starts it where you are, at
  the tempo it last played, and turns into **■**. On iOS 18 and later it's also a switch for Control Center, the Lock Screen and
  the Action button, which lights up while the click goes and says the tempo where there's room. Open Red Moon and the Metronome
  is there with it, without missing a beat. If you'd left Red Moon on another screen, it stays on that one: open the Metronome
  when you want it. It stops when you play something else in Red Moon, and the time counts as practice. Pause it on the Lock
  Screen and **▶** there starts it again.
- **Next reminder, a widget for the routine you've set one for** (ADR 0406). It shows the routine, when it's for and how long
  it takes, small or medium. The medium one shows its blocks and has a **Start** that plays it. A reminder stays up for an hour
  after its time. Tap anywhere else and the routine opens. Part of the plan.
- **Puzzle, a widget that asks you a note** (ADR 0407). Tap one of four answers and it shows you the right one, without opening
  Red Moon, and **Next** asks another. It asks what you've set Name the note to ask. The small one shows the question, and a tap
  goes on with it in Red Moon. Free. On the plan it can ask Two notes or Numbers in a key instead: touch and hold it, then
  choose **Edit Widget**.
- **Loops someone sends you can go on the song you already have** (ADR 0395). When the song is one of yours, Red Moon asks:
  put them on your own, or **Add as a separate song** as before. Tick the loops and markers you want. If your recording is
  longer or shorter than theirs, **Check they line up** plays them on yours and moves them earlier or later until they sit
  right. Your own loops, markers, tempo and practice stay as they are, and **Undo** takes back what was just added.
- **You can read and keep a routine someone sends you, with or without the plan** (ADR 0393). **Add this routine?** now lists
  what's inside: every block with its target tempo or its song, about how long it takes, and the songs that come with it.
  Without the plan you can add it, look through its blocks, open its songs and loops, and send it on. It's in **Practice**,
  under **Sent to you**. **Start** needs the plan, and so does changing it. The *Added* message has an **Open** button now,
  too.
- **And an exercise someone sends you** (ADR 0399). One sent on its own is yours to read and keep without the plan too: its
  tempo, the notes that came with it, and what it plays, drawn. It's in the same place, and you can send it on.
- **Send a routine as a link** (ADRs 0392, 0408, 0411). **Send this routine** starts with **Link | File**. A link holds the
  whole routine inside the address itself: nothing is uploaded, and Red Moon keeps no copy. They tap it in the message and Red
  Moon offers to add it. Without Red Moon it opens a page that shows what's inside and where to get the app, with an **Open in
  Red Moon** button for once they have it. A routine too big for a link goes as a file, and the screen says so. A song's loops
  go the same way from **Send this song**, an exercise from **Exercise details**, and a chord, a progression or a tab from its
  own send screen.
- **Change sharps to flats where you pick names** (ADR 0433). **♯ ♭** is on a puzzle's **Notes** page, the chord picker, a custom chord,
  **Draw your own** and the Chromatic tuner. It's the choice Settings has, so changing it in one place changes it everywhere no key decides.
  **Find the note** can **Mix sharps and flats** too, and asks for C♯ one time and D♭ the next. It's free wherever the screen it's on is.
- **Find a triad on the neck** (ADR 0434). **Triads** can ask the other way round: *Find G's 2nd inversion*, and you tap its three
  notes on the D, G and B strings. The neck shows seven frets with the shape somewhere on them, so each is wide enough to tap. **Ask for**
  sets which way, or both, and **Strings** which sets of three. **Chords** can be major and minor, **Major only** or **Minor only**. Rounds
  you've saved with Triads still ask you to name it, and so does your Puzzles list if you've changed its settings before.
- **Stay in position** (ADR 0434) is a new puzzle: a progression in a key, on three strings, inside five frets, or six on the A, D and G.
  Find each chord's triad in turn, and the last one stays on the neck in outline, so you see how little has to move. Then it plays the whole
  thing. Pick the chords, the keys, the strings, and anywhere on the neck or one spot. On a bass it uses the A, D and G, and so does Triads.
- **Chords in the scale, a new puzzle** (ADR 0436). It shows a major scale's shape and asks for one of the key's chords in it: *Find the IV,
  F*, and you tap its three notes on the strings that are lit. Or three notes are ringed and you say which chord they are. Or only the chord
  shows, and you fill in the scale around it. Turn any of the three off, pick which chords, take each scale's most common shape or all five,
  and mark the notes by name, by interval, or not at all until the answer. Every answer shows the chord in its place in the scale, and plays
  the key's I and then the chord. On a bass it uses the A, D and G. It can be timed.
- **Quick look: answer a puzzle from memory** (ADR 0439). **Name the note**, **Two notes**, **Triads** and **Chord tones** can show
  their notes for 2 seconds, a second or half a second, and then take them away. Tap **Show it** when you're ready, and **Look again** as often as
  you need: a right answer still counts, and the question comes back in a later round. It's at the end of each puzzle's settings, off until you
  turn it on. With VoiceOver on the notes stay up.
- **Time a round of puzzles, against your own quickest** (ADR 0435). Tap the stopwatch after **Questions**. The clock counts up while a
  question waits for you, and stops while you read the answer, so reading never costs you anything. Each miss adds 5 seconds. The end says your
  time and whether it's your quickest so far at that round, which **Start** shows you next time. It's off until you turn it on, and works for
  every puzzle but the ones by ear and **Numbers in a key**. A round you save as an exercise can be timed too. No countdown, no streaks, nobody
  else's times: only your quickest is kept, and it's in your backup. Name the note is free to time.
- **Nineteen grooves to play over** (ADRs 0390, 0425). AB Composer has written eighteen: rock, funk, R&B, boom bap, lo-fi,
  Afrobeats, bossa nova, jazz, blues, a shuffle, a ballad and more. Some go round in two bars, and four have a swing of their own.
  Sixteen play in 4/4, two in 12/8, and there's one each in 6/8 and 3/4: the **Groove** page has the ones for the meter you're
  in, on the metronome and on an exercise. **Rock** is his now, and a preset kept with Rock plays the new one; **Jazz** is as it
  was. Turn the chords on over a groove of two bars and it begins again with them. Free.
- **Hear a groove, or your chords, before you start** (ADR 0430). With the metronome stopped, tap a groove and you hear two bars
  of it at its own tempo, with no click. A bar's chord, a sound and a rhythm are heard as you tap them, and **Listen** on the
  **Chords** page plays your bars once through and marks the one you're hearing. While the metronome plays, what you pick comes in
  there at the next downbeat, as before. On an exercise too. Free.
- **Every groove shows its beat and its tempo** (ADR 0430). They're tiles now, in five families, each with the tempo it was
  written for. The one you've picked is on a card over them, with how it feels and its beat drawn over two bars. **Set to 100 BPM**,
  or whatever its tempo is, moves the metronome there. Picking a groove never changes your tempo by itself, and turns the drums
  on. Free.
- **More ways to play the chords, and one of your own** (ADR 0431). They can go a note at a time: **Up and down** the chord, **Rolling**
  up from its bass, or on the guitar **Travis**, with the thumb keeping the beat. **Boom-chick** goes from the bass to the chord,
  and **Bossa** and **Stabs** play around the beat. **Yours** is a bar you tap out in eighths, with **Every beat**, **3-3-2** and
  **Off the beat** to begin from. The rhythm you've picked is on a card that says what it plays and draws it, and **With Rock**, or
  whichever groove it suits, plays it with the drums before you start. With the drums on, the chords now swing as the groove
  does. **Boom-chick** makes a waltz in 3/4, and it, **Up and down** and **Two-feel** play in 6/8 and 12/8 too. Free.
- **Fills** (ADR 0426). **Rock**, **Boom bap** and **Lo-fi** can play a fill every eighth bar, so you hear where the phrase turns
  over. It's a switch on the groove's card on the **Groove** page, off to start, and a preset or an exercise keeps it. With the
  chords on, the fill waits for their last bar and leads back to their first. Free.
- **Send a chord, a progression or a tab** (ADR 0394), free, to anyone with Red Moon: a chord from its own screen, a
  progression from its row's hold menu or its screen, and a tab of yours from its share menu, above **Plain text** and
  **PDF**. They see it drawn before they add it, can hear a chord or a progression, and get their own copy to keep. If they
  have it already, Red Moon says so and adds nothing.
- **Send a metronome preset** (ADR 0415), as a link or a file, from its **⋯** in Presets. They see its tempo, its bar and what plays,
  and **Play it** starts it on their own Metronome, whether they have the plan or not. Sending one is part of the plan, and so is
  keeping one you were sent. If playing it would go over chords of your own that no preset has, Red Moon asks first.
- **Every puzzle has a guide** (ADR 0418). Tap the **ⓘ** in a puzzle's settings, or on an answer. It has ways to work the
  answer out, something to tap and hear, then the theory. Hear the gap's plays all twelve intervals up, down or together, Two
  notes' shows any interval on the neck from any string, Which scale?'s plays all seven scales from the same root, and Make the mode's
  shows what moves on the way from major to each mode.
  They follow your instrument, so a bass gets a bass's neck and its own tips. Name the note's is free, and the others come with their
  puzzles on the plan.
- **Puzzles** (ADRs 0378, 0379, 0404, 0417, 0418, 0422, 0434, 0436). Home's Learn section has a **Puzzles** tile beside **Toolkit**: sixteen
  short puzzles in four groups. *Fretboard*: **Name the note**, **Find the note**, **Two notes**,
  **Triads** and **Stay in position**. *Intervals*: **Hear the gap**, **Chord tones**, **Chord tones by ear** and **Which chord?**.
  *Scales*: **Which scale?**, **Make the mode**, **Finish the scale** and **Chords in the scale**.
  *Progressions*: **Numbers in a key**, **Fill the gaps** and **Which progression?**. Pick one, or turn on **Mix** and
  tick a few, pick 10, 15 or 20 questions, and start. The list opens on one puzzle, so nothing you ticked last
  time joins your round. Each row says how it's set, and its arrow opens
  its settings: which notes, frets and strings, which intervals, how the gap plays, which kinds of chord, sus2
  and sus4 among them, which scales and shapes, which keys, how many to hide. A round asks nothing outside them.
  Name the note and Find the note start from four presets (**Open position**,
  **The dots**, **Root strings**, **Everything**) or ask from your own notes (naturals, all twelve, only
  sharps and flats, or a key), frets (your own range too) and strings, with a small neck showing every
  place a round can ask. Find the note asks on one string, for every place, or both. You answer with a tap. A neck
  shows only the frets you set, so they're wide enough to hit: press one and it lights with its number above your
  finger, slide to change it, and lift to answer. The part of the neck a question is about is lit. **Full screen**
  turns a round on its side, so a neck you answer on is as long as the phone. A green ✓ or a red ✗ says whether
  you got it, and the words beside it name the right answer. The right answer turns green and plays on
  the recorded guitar, and a wrong pick stays, grey and struck through. Nothing buzzes. **Hear it** and
  **Hear yours** play the answer and your pick, and in Triads and the chord-tone puzzles each note's tile
  plays the chord, then that note. Once you've answered Hear the gap, each button plays its interval, so
  you can compare them by ear. In the three scale puzzles an organ holds the root under the scale.
  Make the mode starts from the scale each mode is nearest to, where one note changes, or from **Major** for every mode, where you find
  each note that changes, up to four of them. Finish the scale asks about major, natural minor, their pentatonics and four modes, and a
  mode's own note is always one of the three missing. Both can mark the neck by **Interval** in place of note names.
  In Name the note and Find the note, the answer shows a way to the
  place from a note you know, an open string, fret 12 or a dot, rather than counting up from the open
  string. Turn on **Slow answers come back** and a right answer that took a while comes back in a later
  round. A note rings for 2.5 s on the low E down to 1.5 s at
  the top of the neck, then is let go. If you play bass, the neck puzzles show a bass's four strings, sounding an
  octave up on the guitar. The end of a round says
  how many were right, once, and lists the ones you missed, which come back sooner in your next
  rounds, as long as your settings would still ask them: Red Moon keeps which questions you missed, not your score.
  **Try these 4**, beside **Another round**, asks only the ones you missed, straight away.
  Get every one right and the round ends on a big green tick (ADR 0419).
  A finished round goes in the Practice log as **Puzzles**, at most a minute a question. **Name the note** is free;
  the other fifteen come with the plan.
- **Saved puzzles** (ADR 0380). A round of puzzles can be kept as an exercise. **Save as exercise**, in
  the Puzzles list's toolbar and under **Another round**, opens **New puzzles**: a name from its puzzles
  (*Two notes*, *Fretboard puzzles*, *Mixed puzzles*), **Change puzzles**, **Questions**, and **Works on**,
  the skills its puzzles serve. The exercise opens on its own screen with **Start**. A round that reaches
  its end is a run of it, and **Done** goes to its Done screen, where the rating is yours. **Edit puzzles**
  changes its puzzles, their settings and its length, and **Works on** follows; the name stays. In a
  routine, a block of saved puzzles asks one round a run and waits for its **Start**. Today's session uses
  it too: an **Away from your instrument** session can hold it beside your loops, a generated block takes
  as many rounds as fill its time, and a goal with note names or intervals offers **New Puzzles
  exercise**. A shared one shows its puzzles before it lands, and a backup brings it back whole.
- **More of how a note was played can be marked** (ADR 0420), in Name the notes, My tabs and Draw your own. **Two strings hammered or
  pulled at once** can each start at a fret of their own: tap where the first started, then **Another string too?** and where the
  second did, so a G and B barred at 9 hammer to 11 and 10. **¼** under **Bend** is the small blues curl, written *7b¼*. **Slide
  off** is a note you leave by sliding away, **Down** the neck or **Up** it, written *7\\* or *7/*. The neck and the running board
  draw both. (Draw your own has one note at a time, so it has the last two.)
- **Scales and arpeggios can go root to root** (ADR 0421). **Edit shape**'s **Advanced** has a **Root to root** switch: the run goes from
  the shape's lowest root up to its highest and back, rather than over the whole shape, which turns round on whatever note its last string
  ends on. A natural minor in its most common shape goes A to A, where it turned round on C and sounded like C major coming down. **Lower**
  and **Upper** go root to root too. A new exercise has it on in the shapes that hold two octaves that way, a scale's most common one
  among them, and off in the rest, where it would leave out half the notes. Exercises you've already made play as they did. Guitar only: a
  bass box runs root to root already.
- **Arpeggios can be played in a sequence, and scales have two more** (ADRs 0427, 0428). **Edit shape**'s **Advanced** has **Sequence** for
  an arpeggio now, as it has for a scale: **Skip one**, **Skip two**, **Groups of 3** and **Groups of 4**, on the guitar and the bass. Scales
  of seven notes have **In 6ths**, each note and the 6th above it, and **In triads**, the three-note chord on each note, which the two
  diminished have too. A line under the row says the notes: *A C E, C E G, E G A and so on, up and back.* You're only offered what the run
  can play: 6ths need two octaves.
- **Hear an exercise before you play it** (ADR 0414). An exercise on the guitar's neck has **Hear** on its card, beside
  **Edit shape**: it plays the drill once through on the recorded guitar, with the board walking along. A chord
  exercise's strums each chord in turn and lights the one you're hearing. It stops when you tap it again, start the
  drill or open anything over it, and it's there in a routine until you press Start. Bass drills and strumming patterns
  don't have it.
- **An exercise can play its own notes while you play it** (ADR 0416). An exercise's **Backing** gains a **Notes** page.
  Turn on **Play the drill's notes** and a scale, an arpeggio, triads, a picking run or a drill you drew is played on the
  recorded guitar as the board lights it, from the first beat after the count-in, at the run's tempo. It swings with the
  click, and has its own fader on **Mix**. It can play with the drill's chords, and turns down while you record a take
  through the speaker. Off until you turn it on, and kept with the exercise. Not on the bass yet.
- **Hear is back in the exercise editors, on the recorded guitar** (ADR 0381). Over the board in Scales,
  Arpeggios, Triads, the warm-up and picking runs and *Draw your own*, **Hear** plays one pass of the drill
  on the guitar the band and the puzzles play, at the pace the board walks (60 BPM, 30 for a broken triad),
  and the board walks with it from the first note. Each note is held for as long as it's written and lets
  go as the next is picked; a tie holds on, a bend sounds where it lands, and a Triads shape played
  Together is strummed. It reads **Stop** while it plays, and stops for good when you tap it, leave the
  editor, change the drill, leave the app or lock the phone, or a call comes in. Up the high e past the
  12th fret, notes play from new recordings of G5, B♭5 and C6 rather than E5 sped up. A bass exercise has
  no Hear yet. In Triads the bar sits under the chord's name, over the board, so Hear stays put as the walk
  names each chord. With **Up and back** on, Hear and **Watch** end on the note the run started from (ADR 0414).
- **A transcription follows its loop when the loop is resized** (ADR 0376). Make a loop longer after
  counting it, and the *Transcribe* card says so (*The loop is longer than when you counted it: 3.2 s more
  at the end.*) with **Count the new part**. That opens the count on just the part you added, with a beat
  or two before it so you hear the way in. Taps there aren't counted, and each row shades them. Save adds
  what you tapped to the piece and keeps every name you've given. **No new notes** tells it the new part had
  nothing in it. Make a loop shorter, and the card says how many notes are now outside it, with **Take them
  out**. Nothing is ever taken out unless you ask, since shortening a loop to drill one bar is common. Both
  keep the piece as it was under **Versions**. *Name the notes* now opens on the first note still to name.
- **An exercise can play chords** (ADR 0369). An exercise's **Backing** gains a **Chords** page, between
  **Drone** and **Groove**, as on the metronome. A drill with chords of its own (a chord change, Chords &
  Strum, a triads run, an arpeggio) has **Follow the drill's chords**, on to start: the band plays the
  drill's chords with it, and changing them in **Edit shape** changes what the band plays. Turned off,
  the drill gets a loop of its own that starts as the chords it was following. Chords that change off
  the beat, or more than twice in a bar, can't be followed yet, and the page says why. Every other drill
  has a loop of its own, as on the metronome; on a drill that marks a key it plays in that key and
  moves with the drill, and a minor drill's starts on minor chords (*Am–Dm–Am–Em* in A). The chords come in on the drill's bar after the count-in, even when their
  sounds load late. The Backing row names them (*4/4 · Am–Dm–Am–Em · Rock*, or *The drill's chords*),
  the click can now go off under the chords too, and **Save as exercise…** and **Make exercise…** at the
  metronome bring the chords along. An exercise's drone still follows the drill, not the chords. Under
  **Practice Settings**, **Keep in step with the chords**, on to start, makes every hold last until the
  drill and the chords start again together: a 5-bar drill over 4 bars of chords holds for 20 bars, and
  each hold reads *drill ×4, chords ×5*. Off, holds go by the drill and the chords loop on their own.
  While the drill plays, a card above the tempo shows the chord the band is on and the next one, each
  with its Roman numeral in its colour, and counts the beats to the change: *Bar 2 of 4 · Dm iv ·
  Next · in 3 · Am i*. Free.
- **Two chords in a bar** (ADR 0372). On the metronome's Chords page, a bar's picker has **Split this
  bar**: the bar gets a second chord from halfway through (beat 3 in 4/4), and reads *G | C*. Choose which
  chord you're changing at the top of the picker, move the second a beat sooner or later, or **Join** the
  bar back into one chord. The second chord is struck on its beat whatever the rhythm, and the playing
  view's chord card changes at it. Chords saved before still load.
- **Versions are other ways to play it** (ADR 0375). **Versions**, at the foot of the *Transcribe* card,
  shows once there's a piece, with a card for each version: the one in use first, with a green *✓ In use*,
  then the rest, newest first. Each card draws its piece and says where it sits on the neck, *Frets 5–8 ·
  G to B strings*, and how it compares with the one in use: *Same notes, played another way*, *Same count
  · 2 notes differ*, *8 notes · a different count*. It says what's different, never which is better.
  **Name the notes** names any version where it is, without using it first. **Play it another way** opens
  Name the notes on a copy, on Fret & string, with every note where it was: move the ones you'd play
  somewhere else, and Done keeps the copy as a new version. Cancel keeps nothing, and neither does Done if
  you changed nothing. **Watch it on the neck** plays any version with a note on the neck, and when a loop
  has more than one, they sit under the loop's name to switch between while it plays. From the song
  map's tab, Versions has no naming: use a version, delete one or watch one.
- **Name the notes can repeat the note you're naming, and says when every note is named** (ADR 0373).
  **Repeat**, the loop arrow beside the tempo, plays what tapping the note plays, again and again, with a
  gap as long as the phrase, 1.4 s at least, to play it back in. Name a note and the next one comes in a
  moment later; tap any note to hear it at once. It stays on, the next time too, until you switch it
  off. The moment the last note gets a name, the line by the count turns green, *✓ All 11 named*, with
  how many aren't on the neck yet on a lick; Done fills in; and a banner offers *Watch it on the neck*,
  or *Play it through* if you named them all by ear. It says what you did, never whether it's right.
- **An exercise can play a drone and drums** (ADR 0368). An exercise's **Backing** is one row under
  **Practice Settings**, so the staircase stays on the screen. It says what plays under the drill,
  *4/4 · Drone A · Rock*, and opens **Backing**, the metronome's band sheet for this drill, on its
  **Click** page, the click's time and feel, beside **Mix**, **Drone** and **Groove**. On a drill that marks a key (a scale run, an arpeggio, a triads run, a drawn drill
  with a root) the drone follows it: **Follow the drill's key** is on, and moving the drill to another
  key in **Edit shape** takes the drone with it. Turned off, or on a drill with no key, the drone keeps
  a key of its own. **Mix** sets the click against the drone and the drums, and the click can go off
  only while one of them plays. If only the drums do, a meter they rest in brings it back on (ADR 0389). A click that's off still
  counts you in (ADR 0423). As on the metronome, the drone comes in after the count-in, the drums
  play the count-in, and recording a take through the speaker turns the drone down. The changes wait
  for **Save changes** or Start, and the drill then plays its band wherever it runs, a routine's block
  included. An exercise's band is its own: changing it leaves the metronome's alone. **Save as
  exercise…** and **Make exercise…** at the metronome now bring the click's level and switch, the
  drone and the drums; the chords stay behind until an exercise can play them. At the largest text
  sizes the band sheet's Mix page scrolls instead of cutting its lines short, and the part names and
  the drone's keys shrink to fit, on the metronome too. Free.
- **A run can rest before it repeats** (ADR 0367). A picking run, a scale, an arpeggio box and a triads
  run each have a **Repeats** row under **Up and back**. **Straight on**, where every run starts, goes
  from the last note straight into the first, as runs always have. **On beat 1** rests until the bar
  line, so each time through starts on beat 1, and **After a bar's rest** rests a bar more. The rests
  are in the run's own rhythm and the exercise's own bar, and a run that comes back ends on the note it
  started from before it rests. The line under the row says what the rest comes to, *Rests for 1 note,
  then starts again on beat 1*, and the board above it plays the rest. The **ⓘ** beside **Repeats**
  says what each of the three does. A triads run through a progression doesn't have the row: its chords
  already hold for their bars. Free.
- **An exercise's click can subdivide and swing** (ADR 0365). Under Practice Settings, an exercise has
  a **Backing** row that says how its click plays: *4/4*, or *4/4 · ♫ · Swing light*. Tap it for its
  **Click** page, the metronome's **Time & feel**, for this exercise: tap a beat to change it,
  and pick the time signature, the grouping, a **subdivision**, a pattern and **swing**. Click
  withdrawal stays on the metronome. The time signature is set there now, so the line under the
  staircase loses its **4/4** chip and says only the time and the bars. The changes wait for **Save
  changes** or Start, as the tempos do,
  and then the drill plays its click that way everywhere: a run and its count-in, a block in a routine
  and its preview, and a freeform block's click. The subdivision is the click's, not the drill's rhythm:
  a drill in sixteenths still clicks once a beat until you pick one, and changing it leaves the command
  tempo alone. On a strumming drill whose click follows the pattern, the row says *Plays the strum
  pattern*. **Save as exercise…** and **Make exercise…** at the metronome now bring the subdivision and
  the swing with the tempo and the bar. Free.
- **The metronome's playing view** (ADR 0363). While the click plays, the screen is about the music.
  With Chords on, a card leads it: the chord you are hearing, large; the next chord that changes, with
  the beats until it (*Next · in 8*); and the line of four bars being played, the bar you are in filling
  beat by beat, with *Line 2 of 3* under it on a longer loop. It changes chord on the beat you hear the
  chord, not before. With Chords off there is no card, and the beat row and the tempo are larger. The
  beat row is still where you change a beat, and − / +, typing the tempo and TAP all stay. Under the
  tempo, a running ramp says what it does next: *Counting in · 3*, *+2 in 3 bars, to 120*, then
  *Reached 120*. Under the title, *Bar 5 of 12 · 4/4*, or *Paused*. Above the buttons, **The band**
  has a switch for each part, Click, Drone, Chords and Groove, the same switch as its tile's, and
  **Mix ›** opens their levels. **Pause** goes back to the screen you set things up on, with **Resume**
  beside TAP.
- **The guitar plays the chords** (ADR 0362). The Chords page has **Sound**: Keys or **Guitar**. The
  guitar strums the same bars, string by string, in the app's own chord shapes: the open shape where
  one fits, otherwise the lowest grip. Its **Rhythm** has the keys' comps, each strike a
  down-strum, and three strums from the strum editor: **Folk**, **Down-up** and **Reggae**. In a comp
  a chord's first strike is picked harder; a strum picks every stroke alike, the ups softer. A
  chord rings until the next, for up to 8 seconds. Each sound
  keeps its own rhythm, and a change of sound is heard from the next downbeat. Every rhythm plays at
  about the same loudness, and the guitar is about as loud as the keys. The Chords tile shows a guitar when it's the sound picked. Free.
- **Grooves at the metronome** (ADR 0361). The band has a **Groove** tile: drums under the click, picked
  rather than written. They come in on the first downbeat and
  play a ramp's count-in with the click; turned on, or given a new groove, while the click runs, they
  come in at the next downbeat. A groove's *ands* swing when the click's eighths do, and jazz always
  swings. With click withdrawal on, the drums thin out with the click; while a take records they keep
  their level, as the click does. In a meter the groove isn't in the drums rest, and the
  tile says so. A groove from a newer Red Moon, in a backup or an exercise someone sent you, rests too: the tile says it
  needs a newer Red Moon, and the exercise keeps it (ADR 0389). **Mix** has a fader for the drums. It starts on Rock, at 80%, and off. Free.
- **Set a loop's command tempo from the song player** (ADR 0359). While a loop is running, a line
  under the speed slider shows its command tempo, the fastest speed you play it cleanly, and a button
  names the speed you're playing at: **Set 92% as command**. Tap it when the loop sounds clean, and
  the command moves there, with the loop's warm-up; **Undo** puts both back. When the speed and the
  command agree, the line reads **At command**. A backing track has the line too, and the song's own
  speed still leaves it out. A ramp that has played out asks *Which was the fastest step you played
  cleanly?*, and sets the step you pick the same way. Nothing is picked for you. Before, a command was
  set in the loop's edit sheet or on a drill's Done card.
- **Chords on keys at the metronome** (ADR 0358). The band has a **Chords** tile: a piano plays a
  chord a bar, in time with the click, under the drone. Its page shows the loop as bars, up to 64;
  tap a bar to choose its chord (a root, ♭ or ♯, and one of 23 types, the common ones first), or
  **No chord** to let the keys rest there. **Clear** empties every bar, and **Undo** brings them back.
  **Start from** fills every bar from a built-in progression or one of yours, **Key** moves every
  chord into the key you pick, and **Rhythm** sets how the chords are struck: On 1, Two-feel,
  Charleston, Push, or Mix, which changes figure from bar to bar. Changes are heard from the next downbeat, and
  the chords play on through a muted beat and a locked screen, and stay on the beat as you unlock it. It
  starts as I–V–vi–IV in the drone's
  key, and off. **Mix** has a fader for the chords, and the **Drone** page has *Follow the chords'
  key*, on to begin with. Free.
- **Sound credits** (ADR 0357, 0358, 0361, 0362). Settings ▸ Help & About lists the library each
  instrument's recordings come from: the keys are Meta Piano and the guitar Meta Steel Guitar, both
  from Meta Open Sound, and the drums are Virtuosity Drums, from Versilian Studios, with Big Rusty
  Drums' kick, from Karoryfer Samples, all released under CC0.
- **A drone at the metronome** (ADR 0352, 0353). Under the tempo, **The band** has a tile for each
  part that plays with the click. The **Drone** tile plays a held note in any key, under the click
  and in time with it: it comes in on the first downbeat, a change of key or sound crosses over at
  the next one, and it plays on through a muted beat, a meter change, a ramp and a locked screen.
  Three sounds (Organ, Reed, Pad), three voicings (Root, Root + 5th, + Octave) and two registers;
  it starts on Organ, Root + 5th, Middle, in A, and off. Tap the tile to set it, or its power button
  to turn it on and off. Free.
- **The band sheet** (ADR 0353, 0358). One full-height sheet sets up the band: **Mix** has a fader
  and a power button for each part, **Click** chooses
  the click's sound (the same setting as in Settings), and **Drone** sets the drone. The metronome
  opens as you left it, except that the click is never muted when you come back. Turned off, the click still counts you in
  to a ramp (ADR 0423).
- **Export as spreadsheet** (ADR 0351). The Practice log has a **⋯** button at the top right with
  **Export spreadsheet…**, which makes a CSV file of everything you've logged: one row for each
  drill, loop or song you played, with the date and time, the minutes, the kind, its name, the song
  it counts under, and its tempo. Save it to Files, mail it, or open it in Numbers, Excel or Google
  Sheets. It holds what happened and nothing else: no totals, no scores.
- **‹Month›, in full** (ADR 0351). In the first week of a month, a card at the top of the Practice
  log opens a recap of the month just ended, and **More about** any finished month has a row that
  opens the same recap. It is a picture you can keep or send: **Tempos** lists the drills that
  reached a new tempo that month (*84 → 96*) and the songs you played most, and **Month** shows the
  month's grid; a month with no new tempo opens on **Month**. Both carry the Red Moon moon and
  wordmark in your theme, your artist name, the month, what you play, and the month's time, takes and
  notes. **Share this picture** sends it as an image to WhatsApp, Messages and the rest, and **Save
  Image** puts it in Photos: the first time, Red Moon asks to add to your Photos (it can't see what's
  already there). Nothing leaves your phone unless you share it.
- **When you play** (ADR 0351). The Practice log has a new **More about** section under the month,
  with a **When you play** row that shows its answer: the part of the day you played most in, and how
  long a middle sitting ran (*Evenings, mostly · 22 min a sitting*). Open it to see that month's
  minutes by time of day or by day of the week, or its sittings by length. It follows the month
  you've paged to.
- **Goals on the Practice log** (ADR 0351). Once you have a long-term goal, **More about** has a
  **Goals** row: *8 h 45 min on goals · 22 h 55 min free play*. It opens your goals in the order you
  ranked them, each with its time that month and when you last practised it, counted the same way
  as *What you played › By goal*, and *Free play* for the rest. Under them, **Time most days** puts
  the time you chose in Settings ▸ You beside a middle day you played. It replaces the list of
  long-term goals at the bottom of the Practice log, which counted a goal differently.
- **A note keeps the command tempo change made with it** (ADR 0348). Write a note on the screen at the
  end of a run and move the command tempo there, and the note now shows the move beside the tempo you
  played at: *96 → 102 BPM · 16ths* for a drill, *90% → 85%* for a loop. The note's editor lists it as
  **Moved command to**. Older notes are unchanged, and your exported copy carries the move.
- **Metronome presets** (ADRs 0346, 0364, 0415). The metronome's bookmark now opens **Presets**: save
  what's on the metronome under a name of up to 24 characters, and load it back with a tap. A preset
  keeps the tempo, the meter with its beat row and grouping, the subdivision and the swing, and the
  band: whether each part plays, its settings and its level, the click's included. The list says what
  each one plays, *96 BPM · 4/4 · drone · chords · Rock*. Loading one puts it all back, the chords from
  their first bar, and stops a running ramp; if it would replace bars on the Chords page that no preset
  holds, it asks first. With a preset loaded its name sits under the meter, and when you change
  anything it keeps an **Update** button says what it will change: *Update: 90 → 98 BPM, drone,
  chords*. **Make exercise…** on a preset copies its tempo and meter into Practice (part of Red Moon's
  plan). Saving a preset and updating one are part of the plan too. Without it, the ones you have still
  load, and can be renamed and deleted, and your exported copy carries them. The Metronome is free, with
  its grooves, chords and drone. *Save as exercise…* is on the same sheet.
- **The Done screen can set the warm-up and the reach** (ADR 0333). Switch on *Change the command
  tempo* after a run and it now shows three rows, **Warm-up**, **Command** and **Reach**, each with
  where it was and where it's going. The warm-up and reach move with command as you step it, the same
  way they do on the run screen, until you step one yourself. It works for loops too, in percent. A
  row is left out when the run had that phase switched off.
- **A written tab can have rhythm** (ADR 0341). **Rhythm**, under a tab's name in My tabs, opens a
  sheet: **None** keeps the tab as notes in order with the bar lines you place, or pick a time signature
  and say where the first note falls, for a tab that starts on a pickup. With a time signature, every
  note has a length: **Length** under the strip, **Rest** and **Tie** in place of **Bar line**, and the
  bar lines come from the lengths. The line over the strip says where the next note falls (*bar 2, the
  and of 3*) and how short the last bar is. Reading the tab, *The tab so far* and the PDF space the notes
  by length, with stems, beams, ties and rests under the strings. Plain text keeps the notes in order and
  says it can't show how long each lasts. **None** brings back the bar lines you placed. An older version
  of the app reads such a tab in order, without its rhythm, and shows a rest as an unnamed note.
- **Draw your own has a length per note, and ties** (ADR 0341). **Length**, under the row, sets a note
  to a quarter, an eighth, a triplet or a sixteenth, and every note placed after it takes the same, so
  ♩ ♪♪ ♪♪ ♩ can be drawn as it's written. **All notes** gives the whole run one length, as the
  subdivision did. The row draws the rhythm under the notes (stems, beams, a triplet's 3), puts a bar
  line wherever the lengths fill a bar, and says how short the last bar is. **Tie**, beside **Rest**,
  holds a note on from the one before at the same string and fret: written *(7)* under an arc, and not
  picked again. The tempo is counted in the run's fastest note, and the line under **Length** says
  which. An older version of the app plays such a drill evenly, at its fastest note.
- **An exercise can be renamed** (ADR 0339). Its name is now the first line of **About** on its ⓘ
  sheet: change it and tap **Done**. Routines that use the drill show the new name; journal entries keep
  the one it had when you practised. Clearing the line keeps the old name, since a drill always has one.
  The sheet's bar now says **Exercise details**, centred, with the share control on the left: with the
  name in the bar and both buttons on the right, a long name slid off-centre. A drill shared mid-rename
  goes under the name on screen, as its description already did.
- **One octave can be the top of the box** (ADR 0338). In a generated scale or arpeggio, **Octaves** at 1
  now offers **Which octave**: **Lower**, which is what one octave has always played, or **Upper**, the
  box's top octave, measured down from its highest note. On the 5th-fret A minor pentatonic that's C to C
  on the top three strings. Upper starts where that octave starts, so *Start from the lowest root note*
  steps aside while it's chosen. The position and the suggested name still name the box. Guitar and bass
  scales and guitar arpeggios; a bass arpeggio always plays its two octaves. Saved drills are unchanged.
- **Watch it on the neck on a guitar neck** (ADR 0337). Watch now draws the same neck the editors do:
  the board, its frets and inlays, and strings thickening towards the low one, with the lick's notes on
  the wood and the empty spots left bare.
- **A guitar neck to place notes on** (ADR 0336, the last of three parts). Name the notes, the tab
  writer and Draw your own now draw the neck as a guitar's: the board from the nut, its frets, the
  inlays on the wood and the strings thickening towards the low one, with each note you place sitting
  between two frets as it does under your fingers. **Names on** over the neck puts every empty spot's
  note name on the wood; tap it for **Names off** to see only the neck and your notes. It's one switch
  for all three. The open strings sit left of the nut, as faint rings.
- **Bends and vibrato in Draw your own** (ADR 0336, the second of three parts). A note you draw can
  be bent a half, whole or step and a half, with **Pre-bend** and **Release**, and given **Vibrato**,
  the same marks Name the notes has. The row writes them after the fret as tab does, *7b9*, *7b9r~*,
  and the board draws the bend and the wave on the note being played, as the editors draw them.
  Nothing in an exercise makes a sound, so a bend is shown, not heard. A drill with bends opened on an
  older version plays the frets and loses the bends if it's saved there.
- **Seven new scales and seven new arpeggios** (ADR 0328). Scales: Harmonic Minor, Phrygian
  Dominant, Melodic Minor, Locrian ♮2, Altered, and the two Diminished scales (half–whole and
  whole–half). Arpeggios: Minor-major 7, Half-diminished 7, Diminished 7, and Dominant 7♭5, 7♯5, 7♭9
  and 7♯9. Each comes in the same five positions as the scales you already play, so you can change
  scale without moving your hand, and on bass too. The seven-note scales also come as 3 notes per
  string. The scale and arpeggio menus are now grouped so the longer lists are easy to scan.
- **Nine new chord types** (ADR 0329): m7♭5, dim7, mMaj7, m6, 13, 7♭9, 7♯9, 7♯5 and 7alt (7♯5♯9).
  Each is the shape a chord chart prints, on the A string and, for all but 7♯9 and 7alt, the low E,
  and frets at every root. They're in the chord picker on its own **Jazz & altered** page,
  and in a progression's **Any chord**, where the chord types are now grouped. In Name the
  notes, **By ear** can name a chord 13, 7♭9, 7♯9, 7♯5 or 7alt too. A progression
  numbers them the way your songs' chord badges do (viiø7, V7♭9), plays their triad in Triads, and
  states their third on bass.
- **Shells** (ADR 0330): the maj7, 7 and m7 as just their root, 3rd and 7th, the three-string shapes
  jazz players comp with, rooted on the low E, the A, or the D string (as 1 3 7 and as 1 7 3). They're
  in the chord picker under **Shells**, after Triads, each labelled with its root string and its notes
  low to high, and slide to any root like the other shapes. A progression still places
  the full chords. A shell you build yourself, or place on the neck in Name the notes, is now named
  too ("C7"), and on the neck it's called a chord, not a triad.
- **The metronome's beat dots change the bar** (ADR 0326). Tap a beat to make it an accent, a plain
  beat, a soft ghost or silent; its size shows which, and a dashed ring is off. The sheet under them is
  now **Time & feel**, and it gains a **Pattern** (All, 2 & 4, Downbeat, or Offbeats, which turns every
  beat off so only the subdivision's clicks sound), a **Grouping** for 5/4 and 7/8 (7/8 as 2+2+3,
  3+2+2 or 2+3+2 as well as 4+3), and **Swing** for Eighths and Sixteenths, from Light to a Hard
  triplet feel. The control under the dots says what you've changed: *7/8 · 2+2+3 · ♫ · Swing light*.
  A bar too wide for the screen, such as 12/8, scrolls and follows the beat. The dots between the
  beats now light as their clicks sound.
- **Save as exercise keeps the beat row** (ADR 0326). A drill saved from the metronome plays the
  accents, ghosts and silent beats you set, and its previews play them too.

### Changed
- **Light mode is easier to read** (ADR 0440). Every word and symbol in colour is a shade darker there, so it can be read on a button, a
  card and a list as well as on the page: each space's own colour, in all eight moon themes, and the greens, reds and oranges, which were
  the faintest. *Undo*, *Done*, *Save as loop* and *Set the 1* are a green you can read, and the tempo sheet's chosen length and the **A**
  and **B** handles have their letters back. Small grey words that were fainter than the rest (the days of the month, a neck's fret
  numbers, a hint) are the same grey as the others now, in both looks.
- **Dark mode is easier to read too** (ADR 0440). Buttons that wrote in white on a light colour write in black, as the rest already did:
  *Add 4 chords*, *Build a chord*, My chords' *Hear*. Small grey words and the Metronome's purple are a little brighter. A chip in a sheet,
  *Save changes* and a block's *×3* are on a darker ground, and a loop's play button is as bright on every row.
- **Increase Contrast works** (ADR 0440). Turn it on in iOS, under Settings, Accessibility, Display & Text Size, and words get stronger
  still, with clearer outlines, frets and strings, and bar lines. The app used to ignore it.
- **Bold Text works** (ADR 0440). Turn it on in the same place in iOS and every word in the app is heavier. It used to reach only the numbers.
- **Large text keeps its words whole** (ADR 0440). Home's tiles go one to a row once a name would break (*Metron / ome*, at 235% on an iPhone
  SE), and so do this week's numbers. **Start today's session** lets go of its sparkles before it breaks a word. In Settings, and in the
  details of a song, a loop or an exercise, a row's value goes under its title and isn't cut. Labels wider than the screen wrap.
- **The rest of the app at large text** (ADR 0440): the Library, Practice, the Journal, the Practice log, takes, goals, routines, references, the
  Toolkit and the Metronome's settings. Names, notes and times are whole, rows go to one column when they have to, and a ramp's tempo is no
  longer cut to *1…*. What a menu chose is under its name, where it was cut to *N…t*, and the chord picker has as few shapes to a row as their
  words need. A word too long for the whole screen has a hyphen where it's broken, as in iOS's own apps. The Journal's month and day
  used to be drawn over the entries under them, and the Library's letters over the songs.
- **The last lines large text cut are whole** (ADR 0440): the message with **Undo**, which is a card there with **Undo** under it, a routine's list
  beside a run on an iPad, a block's tempos once it's done, the sessions you haven't saved yet, the chords under a drill's neck, what the line-up
  sheets say of each thing in them, and the Metronome's time and feel.
- **Build a session** says how long each length comes to on a line of its own. In the three choices the middle one was cut, *Focused · ~2…*.
- **A kind of exercise says its whole name** on Practice, at every text size. *Chords & Strum* was cut.
- **Small buttons are easier to tap** (ADR 0440). An **ⓘ**, a **✕**, an arrow or a **−** and **+** now answers a finger anywhere in the space Apple
  asks for round a button, and so do **Undo**, **Loop controls**, **Set the 1**, the headings of **Loops** and **Markers**, and a day in the Journal.
  They're drawn the size they were. Where two sat closer than that, each has the room up to the other. With iOS's Button Shapes on, a button that's
  only words is underlined.
- **VoiceOver's two-finger double tap plays and pauses** (ADR 0440) from anywhere but the bar at the top of the screen: a song, a take, the
  metronome, and an exercise, a loop or a song you're practising. It started whatever had played last, which could be another app's music.
- **VoiceOver and Voice Control say more, and take the words you can see** (ADR 0440). *Mastery* is one control you swipe up and down on, in
  place of five dots with no state. Each block in a routine says its own name, and so does a snag. A place in a song is said as a time, and a
  swipe moves it by five seconds. A take can be trimmed without dragging, and the arrows in an exercise's shape say what they change. Voice
  Control takes *Write a note*, *Practice now*, *Play along* and *Half speed* as they're written. An entry in the Journal is four things to
  VoiceOver where it was six. An arrow is said as a word, *90 to 120*, the large words at the top of a page are a heading, and a picture that
  only decorates isn't read.
- **Nothing is in iOS's blue any more** (ADR 0440): it's hard to read on cream. On iOS 17 and 18 the buttons at the top of a page are the title's
  colour, as iOS 26 has them. The last eight in Settings, **Prepare a copy** and **Privacy Policy** among them, and **Adjust range on waveform** in
  a loop's sheet are Red Moon's terracotta.
- **With Smart Invert on, pictures keep their own colours** (ADR 0440): a photo in a reference, the app icons, and Red Moon's moon and name.
- **In large text, hold a small symbol to see it large** (ADR 0440), with its name, as iOS's own bars do it.
- **Undo waits longer** (ADR 0440): ten seconds, where it was four, or six on a song's map. Swipe the message down to send it sooner. With
  Switch Control on it waits until you've finished with it, as it does with VoiceOver.
- **With Reduce Motion on, nothing slides in** (ADR 0440). Messages and bars fade.
- **Follow, Grid, Bars and Click have a tick while they're on** (ADR 0440), where only their colour said so.
- **The small print in lists is easier to read in light mode** (ADR 0440): the titles and notes of each section, and the values on the right.
- **Another scale, root or layout opens on its most common shape** (ADR 0429). Change one in **Edit shape**, or while you're making an
  exercise, and the run goes to the shape most players learn first, as a new exercise does. It used to keep the shape's number, which is
  another shape in another scale: A minor pentatonic at the 5th fret turned into a less usual A major down at the 1st. An arpeggio does the
  same when you change its chord or its root. The other shapes are where they were, and an exercise you've made stays on its own until you
  change one of these.
- **A sequence is called what it is** (ADR 0427). In a pentatonic, *In 3rds* was mostly 4ths and *In 4ths* mostly 5ths. There, and in the
  blues and bebop scales, they're **Skip one** and **Skip two** now. The scales of seven notes keep **In 3rds** and **In 4ths**, and the two
  diminished keep **In 3rds**. An exercise you've already made keeps its name.
- **A note played twice in a row shows on the board** (ADR 0427). Its dot fades for a moment and comes back, where the two used to look
  like one long note. That's in drills you've drawn as well. A tied note stays lit, since it's held.
- **A take turns the song down** (ADR 0414, amending 0360 D2). Record a take in Active listening, Improvise or the loop trainer
  with the sound coming out of the speaker, and the song drops to about half as loud while it records, as the metronome's
  drone and chords do, so it doesn't bury your playing. It comes back up when the take ends. In headphones nothing changes, and
  if they go in or come out halfway through a take, the level follows.
- **The Metronome opens as you last played it** (ADR 0415, amending 0396 D4): at the same tempo and time signature, with the same
  beats, subdivision and swing. It used to open at 90 in 4/4 every time, though the band stayed as you left it and the widget
  already brought the tempo back. A tempo you carry over from a song still wins. Free.
- **Edit shape's rows are all one size** (ADR 0414). Scale, Arpeggio, Root, Layout and Sequence were a size larger than Rhythm
  and Repeats, and in a different typeface.
- **Paying once will be £14.99 after the founding window, not £9.99** (ADR 0410). The first 30 days on sale are still £0.99 a
  month or £4.99 once, and the monthly after them is still £2.99. Whoever has the plan by then keeps their price.
- **The lock screen says which exercise you're playing** (ADR 0402). It used to say *Metronome* for every one of them. Now it
  has the exercise's name, with the tempo and the meter under it, on its own or in a routine. A block of your own practice
  with a click says its name too. The Metronome is still *Metronome*.
- **Red Moon asks before it drops words you're still writing** (ADR 0400). A song's notes, a journal entry, a note under a
  loop, and a new name or description in **Exercise details** used to go without a word when you closed the screen. So did a
  whole routine's edit, on **Cancel**, and a session built for you, on **Back**, with the name you'd given it. Now each asks
  *Leave without saving?*, and only when there's something to lose. In a routine nothing stops to ask: a note half written on
  a block goes in your Journal as the block ends, and if you're in the middle of a quick note, or naming a phrase's notes, the
  routine waits until you've closed it.
- **An exercise you send goes with your tempo, as a place to start** (ADR 0398, amending 0188 and 0209). It used to arrive at
  your warm-up, about 15% lower: a drill set at 70 opened at 59 on the other phone. Your rating and progress still stay with
  you, and nothing on their phone says anybody has measured it. **Send this routine** says so under *Goes with it*.
- **Contact Support goes through Red Moon's own server** (ADR 0350, amending 0161). A message from
  Settings ▸ Help & About ▸ Contact Support went to Formspree, a form service in the US, which emailed it to
  the support inbox. It now goes to a small server of our own in London, which emails it to the same inbox
  and keeps no copy. The form and what it sends haven't changed. When the reply address can't be right, the
  form says *that email address doesn't look right*, where it said *should be an email*.
- **Try the demo brings in Binta** (ADR 0383, amending 0219 §9). The empty library's **Try the demo**
  adds *Binta*, the song Home's **A song to start on** card offers, the same way the card does, and
  opens it, so a new player lands in the first-song guide on real music from either door. It used to add
  *Slow Bend*, a song with its loops already made over a generated arpeggio. A spinner sits beside the
  button for the second it takes to read the song. A Binta deleted a moment before, its Undo still
  showing, is removed for good first, so its delete can't take the new copy's audio with it.
- **A chord's Hear strums a guitar** (ADR 0381). On a saved chord in My chords and in the chord placer,
  **Hear** strums the shape down on the recorded guitar, as **Which chord?** plays it, where it sounded the
  built-in tone as a block. A bass chord, and the tuner's reference note, keep the tone.
- **The away switch's line says what the session is built from** (ADR 0380 D6, amending 0354 D2): *Built
  from your loops and saved puzzles*, still one line. With nothing to build from, the notice names both.
- **Auto-start blocks names its exception** (ADR 0380 D5): *…the first always waits for you, and so does a
  round of puzzles.*
- **The tile beside Toolkit is Puzzles** (ADR 0378 D7, amending 0235 D6). It no longer opens a Toolkit
  tool you pick, so its hold menu, *Hold to change* and Settings ▸ Practice ▸ **Beside Toolkit** are gone.
  Everything it could open is still in Toolkit.
- **What's free names the puzzles** (ADR 0378 D9). The plan's sentence, Settings ▸ Your plan and both
  plan questions in Help & FAQs say that Name the note is free for good and the other fifteen puzzles come
  with the plan. A puzzle's own wall is titled with the puzzle you tapped, and buying from it ticks that
  puzzle.
- **While a run plays, one line says what the ramp does next, in place of the staircase** (ADR 0371).
  Under the tempo, an exercise says the phase it's in, the next step, how far off it is and the top of
  the run: *Command · +5 in 3 bars, to 100*. On the last step it says *Back off · ends in 4 bars*, and in
  the last bar before a change the warning takes the line's place, *Speeding up to 95*. A loop says the
  same in passes, *Command · +5% in 2 passes, to 100%*. The staircase is still there before you start,
  and comes back when you pause, with the step you reached lit.
- **While a run plays, the board comes first and the tempo is large under it, with marks for the run's
  steps** (ADR 0371, amended). The tempo moved from the top to under the board, at the metronome's size,
  so the board sits higher. Under the line, a row of marks, one per step, fills as the run goes through
  them. Pause brings the staircase back under the tempo without moving it. A loop's run shows its speed
  as large, with the same marks.
- **Count the notes has its own sheet, under a *Transcribe* card** (ADR 0374). Active listening's last
  section is one card, titled by what the loop holds (*Transcribe this riff*, *Transcribe these chords*),
  with the steps *Count · Name · Tab* at its head. Before a piece it shows the blank tab the loop will
  become and **Count the notes**. With a piece it shows the piece, *Watch it on the neck* (filled once
  every note is named), **Name the notes** and **Count again**. Counting opens a sheet: ▶, the tempo and
  *Show beats* in one row, then the passes and *Clear*, with a big pad across the bottom third, where your
  thumbs reach holding the phone in both hands, so a scroll never counts as taps. **Save** is in the
  sheet's bar and says which pass it keeps. **Cancel** keeps your passes until you leave Active listening,
  and the card says how many you've counted. At the largest text sizes the pad grows to fit its words
  instead of cutting them off, here and in Name the notes.
- **Holds go by the drill** (ADR 0367). On a drill that comes round in whole bars, every hold in
  Practice Settings goes up and down by the drill's length: a drill 5 bars long holds for 5, 10 or 15
  bars, so each change of tempo lands where the drill starts again, and the run ends at the end of a time
  through. Under each hold it says how many times through the drill it plays, *once through* or *3 times
  through*. A hold you had already set is read as the nearest whole number of times through, and saved
  that way the next time you save. On the 5-bar drill a 16-bar command becomes 15 and each 4-bar rung 5.
  Every hold is at least once through, so a long drill's holds can grow: the Legato preset is 11 bars
  long, so each of its holds is now 11 bars and its run is longer. A drill that doesn't come round in whole bars, such as a scale that goes straight on, still moves a bar
  at a time. In a session, a block's command hold is stretched or shortened in whole times through the
  drill too. Free.
- **Practice Settings opens a sheet** (ADR 0366). On an exercise's or a loop's run screen, and on a
  routine block's preview, Practice Settings is a row that says what the run will play. Tap it, and a
  sheet opens with the staircase at the top, lighting the phase whose row is open, over the four rows.
  A drill's fretboard or strum lane no longer pushes the staircase out of sight while you shape the
  run. **Done** closes it. Your changes still wait for **Save changes** or Start on a run screen, and
  are kept as you make them on a block's preview. The screen keeps its own staircase, which no longer
  lights a phase.
- **The band waits for a ramp's count-in, and turns down for a take** (ADR 0360). With a ramp counting
  you in, the drone and the chords come in on the bar it counts in to, so the chords' first bar is the
  first bar you play; before, they came in under the count-in and ran a bar ahead. While a take records
  through the phone's speaker, the drone and the chords play about half as loud, so the take is your
  playing over them rather than under them; through headphones nothing changes. In the chords' **Start
  from**, the 12-bar blues says its chords, *I7 – IV7 – V7*.
- **A loop is measured by its command tempo, and songs and loops no longer show rating dots**
  (ADR 0359). A song shows its speed instead, *slowest 60%* or *full speed*: on the song player's
  title strip, its card in the Songs library, Home's **Jump back in** card and Song details, whose
  Progress screen names the loop that sets it. A loop shows its command tempo, on the song player's
  rows and on Home. The Songs library's **Group by** offers **Speed** in place of Mastery, in four
  groups, *Under 75%*, *75–99%*, *Full speed* and *Not measured*, with each card's colour stripe to
  match; a library grouped by Mastery opens grouped by Speed. The Loops library loses its **Mastery**
  sort, and opens sorted by Command if that's where you left it. The loop's edit sheet loses its
  **Mastery** field. The ratings you had given are kept, but no longer shown. A drill's Done card
  still asks how clean the run felt, and exercises keep their ratings.
- **A loop drill's Done card opens blank, and everything that weighs a loop reads its command tempo**
  (ADR 0359). The card still asks *How clean did that feel?*, and your answer still leans the offer
  to raise or settle the command tempo, but the loop doesn't keep it, so the next run starts blank. A
  note you write on that card keeps the run's rating; a loop note written anywhere else keeps its
  command tempo alone. Today's session favours the loops furthest from full speed, as it favoured
  low-rated ones, and puts a loop at full speed last, as it did a loop rated 5. The Practice log's
  **Mastered** counts the loops whose command tempo is at full speed. A loop's own journal page
  compares its first and latest command tempo, *75% → 90%*, without the dots. The app's own words
  and Help & FAQs explain the difference between mastery and command tempo as it now stands.
- **The song player's automator wears your theme.** The ramp's steps, the lit step while it runs, and
  **Set ramp**, **Resume** and **Run again** are in the theme's Practice colour, as the metronome's
  ramp is in the metronome's; they were system green. **Stop ramp** is the grey of the run screens'
  stop rather than red, since stopping a ramp loses nothing. The **A** on an armed loop's row is in the
  same colour.
- **A song you send no longer carries its audio** (ADR 0355). **Send this song…** sends the song's
  loops, markers and tempo, and **Send this routine** with **Include the songs** on sends each song
  the same way; the recording stays with you, and the person you send it to adds their own copy. Red
  Moon doesn't carry a recording from one person to another. The send screens list **The audio file**
  first under **Stays with you**, and because nothing needs Red Moon's copy any more, every song can be
  sent: the *Can't go* rows and the size line are gone. It goes as a small *Red Moon practice* file.
- **A song someone sends you arrives without its audio** (ADR 0355). **Add this song?** says so before
  you add it, and **Open** on the confirmation shows the song with **Find the file**, to choose your
  own copy of the recording. A copy of a different length gets the warning that the loops may not line
  up. A *practice pack* from an older version still opens, and any audio inside it isn't used.
- **A practice file from anyone is checked before you see it** (ADR 0356). Routines, drills and songs
  someone sends you, or that you download, have every number held to what Red Moon's own screens
  allow: a tempo of 400 arrives as 300, a loop that ends before it starts arrives the right way round.
  Names and notes are cut to a sensible length and lose any hidden control characters, and a file far
  larger than any practice file is refused with *This file is too large to be a Red Moon practice
  file.* The preview now says *The sender gave their name as …* rather than *Sent by …*, since nothing
  proves who wrote a file, and a file that names Red Moon itself as its sender shows no name.
- **A drill's own pattern is checked too** (ADR 0356 D7). A drill's run, drawn notes, chords, strum
  pattern and beat row are held to what its editor can make wherever they're read, so a file, a
  restored backup or anything already saved can't hold a pass count, fret or chord length that freezes
  or crashes the app when the drill opens: a run of a trillion passes plays the editor's eight, a note
  past the 24th fret sits on the 24th. Drills made in Red Moon are unchanged.
- **A song with no audio asks for its file instead of playing a made-up tune** (ADR 0355). The song
  player, a loop in a routine and a play-along used to play the generated demo arpeggio for any song
  with neither a copy nor a link to a file. Only the demo song plays it now; any other song without
  audio says so and offers **Find the file**, with a sentence of its own when it never had any here.
- **Today's session asks one question: how long have you got?** (ADR 0354). Three buttons, Quick,
  Focused and Full, each saying what it is built as; tap one and the session is built and opened,
  ready to start or change. There is no Generate any more. The length you said you usually play is
  marked **Your usual**, and **Away from your instrument** is a switch under the lengths.
- **Goals live on one sheet** (ADR 0354). **Edit goals**, at the bottom of Today's session, opens
  **Goals**, with a **Today** tab and a **Long-term** tab, each with a **Use for this session**
  switch. The switches replace *Build from*, and a sentence on Today's session says which goals the
  session will follow. The long-term list is ranked, added to and edited here; its own screen is
  gone.
- **Today's goals clear themselves overnight** (ADR 0354). A goal on the Today tab steers the day it
  was set, so *Clear* is gone. **Make long-term** moves one to the bottom of your long-term list to
  keep it. Goals for this session set before this update stop steering sessions; they are still in
  your backup.
- **Practice has Home's button** (ADR 0354). The Today's session card on Practice is now the same
  **Start today's session** button as Home's, subtitled *Choose how long you have* on both. The goal
  chips are gone, and a session you didn't save is a slim row under the button. The smaller card
  lets the Loops shelf show without a scroll.
- **The metronome sets its tempo on a tape** (ADR 0353). The slider and its two TAP buttons are
  gone. Drag the ruler under the number, marked with the Italian tempo names, one tempo for every
  small step; the number, **−** and **+** still work as before, and one **TAP** now sits beside
  **Start**. The ramp has moved off the screen into its own sheet, opened from the **Ramp** tile,
  which says what the ramp will do (*+5 every 4 bars, to 110*) and arms it with its power button;
  in the sheet, **Ramp the tempo** turns it on, then **By Bars** or **By Time**, and **Start ramp** is
  pinned to the bottom.
- **The Practice log's three parts have headings** (ADR 0351). **This week**, the month and
  **All-time** now head their parts in large type, so it's clear where one period ends and the next
  begins. The current month is headed with its name (*December*) rather than *This month · December*,
  and **More about** now sits inside the month, under a small heading like *What you played*'s.
- **Every loop shows up in Practice** (ADR 0347). Loops no longer need a command tempo before they
  appear on the Practice screen and in the Loops library. A loop without one says *No command tempo
  yet*, and tapping it opens its run, starting from the loop's own speed; starting the run gives it a
  command tempo, and the Done screen can move it after. **Practice now** on a loop's settings shows on
  every loop, and *Show all loops* has gone from the Loops library's options, since there is nothing
  left for it to add. A loop on an Apple Music song still isn't listed, because its audio can't play.
- **Loops follow their command tempo too** (ADR 0333). Change a loop's command on its run screen,
  the routine's block preview or the Done screen and its warm-up keeps the same share of it, as a
  drill's does: 80% under 90% becomes 89% when command goes to 100%, and comes down with it on a
  settle. A loop's reach now goes by the song's beat where the song has a tempo: 10% above command
  while the loop plays a beat a second or slower, easing to the usual 6% by two a second, so a
  120 BPM song slowed to 50% reaches 55%. A song with no tempo keeps 6%, and a reach you've set
  yourself doesn't change.
- **A hold can be any number of bars** (ADR 0344). **Each step** and **Hold** in an exercise's
  Practice Settings now move one bar at a time, from 1 to 1,000, where before they went in fours. A
  phrase of three, five or seven bars can be held for its own length. Your drills play exactly what
  they did before, and a routine's length is unchanged.
- **Leaving work you haven't saved asks first** (ADR 0343). Cancel on Name the notes, a new exercise,
  Edit shape, a custom chord, a progression, a note, a snag's line, a message to support, a reference
  link, a skill, a song's or a loop's details, or a goal, with something changed, asks *Leave without
  saving?* and says what would be lost. **Back** does the same where a screen was pushed, a new
  exercise's form among them. While there's something to lose the sheet won't swipe away. Nothing
  changed, or changed back, and it closes as before. **Edit shape** gains a **Cancel**.
- **The tab writer keeps its techniques behind one row too** (ADR 0342). *Into it*, *Bend* and *Vibrato*
  sit under **Techniques**, under the neck and **Chords**, which says what's on the note while it's shut
  (*None on note 3*, *Hammer-on · Vibrato*) and opens on the same controls as before. It starts shut.
  Name the notes is unchanged.
- **Draw your own keeps its techniques behind one row** (ADR 0340). *Into it*, *Bend* and *Vibrato* now
  sit under **Techniques**, under ↶ ↷, which says what's on the note while it's shut (*None on this note*,
  *Hammer-on · Vibrato*) and opens on the same controls as before. It starts shut, so a run of picked
  notes isn't written over a block of controls it never uses, and open in a Legato drill, where the
  hammer-ons and pull-offs are the point.
- **A broken triad's preview walks at half the pace** (ADR 0313). The board over the Triads rows, and the
  one on the exercise's screen before you press Start, now play a broken triad at 30 BPM instead of 60,
  so you can follow one shape into the next. Together keeps 60, and playing the exercise is unchanged.
  Every preview board now says its pace underneath, *Preview at 60 BPM, whatever the exercise's
  tempo.*, so the walk isn't taken for the speed you'll practise at.
- **Draw your own opens on the neck** (ADR 0337). The neck you tap now comes straight under
  *Generate · Draw your own*, with the row of notes right under it, so each note you tap shows up just
  below your finger. Under the row are ↶ ↷, *Rest* and *Clear*, then *Into it*, *Bend* and *Vibrato* for
  the note you just placed, then the subdivision, and the preview of the run last, so the neck is on
  screen when you open the editor instead of below it. One line under the row says what a tap does,
  *Tap the neck for note 3.*, as in Write a tab. **Guide** sits on the neck's own row beside **Names**,
  and one sheet picks its key and its scale together; the pill says what it marks, *A Minor Pentatonic*,
  and the next drawing opens on the guide you last picked. ↶ ↷ are bigger, bordered buttons, as in
  Write a tab.
- **The neck's inlays stay out from under your notes** (ADR 0337). An inlay with a note on the string
  beside it is left off while the note is there, so it no longer looks like a second, smaller note
  under the G string at frets 5 and 7. In Name the notes, Write a tab, Draw your own and Watch it on
  the neck.
- **Draw your own is on the same neck as Name the notes and Write a tab** (ADR 0336, the first of three
  parts). The notes sit in a row that keeps the one you're on in the middle, with bar lines drawn from the
  time signature, and the three notes either side are numbered on the neck. The **+** at the end grows the
  run, so the 8-bar limit is gone; pick a note to change it, put one in before it or take it out, and
  **Rest** writes a rest. Changing the subdivision keeps every note in order instead of moving them onto
  their old beats, and a new time signature keeps them too. **Into it** joins a note to the one before as a
  hammer-on, pull-off or slide; in a Legato drill the joins worked out for you show first, and you can
  change one or choose **Picked**. The guide still marks every note of the scale or arpeggio across the
  neck, roots ringed. Undo and redo cover every change.
- **The chord picker is pages** (ADR 0335). Each set of shapes has a page of its own: My chords,
  Movable, Triads, Shells, Open, Sus & 6ths and Jazz & altered (on bass, My chords and Bass shapes).
  Swipe between them, tap a name in the row of tabs, or use the arrows beside the page's name, so a
  set no longer hides under the others or behind a folded heading. **Add chord** opens on the page you
  last picked a chord from, and swapping a chord opens on that chord's page. A search looks through
  every page at once and groups what it finds by page. A page with nothing at the chosen root says so
  instead of disappearing.
- **A new exercise names itself** (ADR 0334). The Name field fills in from what you choose below it,
  *A minor pentatonic · fret 5*, *1-3-2-4 · fret 5*, *G–C–D changes*, and keeps up as you change
  them. Type over it and it's yours. Clear it and the suggestion comes back. Basic, Rhythm, Ear
  training, Theory, Your own practice and a drill you draw yourself still need a name typed.
- **The warm-up moves with your command tempo** (ADR 0332). Change Command on the run screen, the
  routine's block preview or the Done screen, and the warm-up keeps the same share of it: a warm-up
  of 68 under a command of 80 becomes 85 when command goes to 100, where before it stayed at 68 and
  the climb grew. Lowering command lowers the warm-up the same way, and Command can now go below the
  old warm-up, which it couldn't before.
- **A slow drill reaches further** (ADR 0332). The reach above command is 10% while a drill plays a
  note a second or slower, easing to the usual 6% by two a second. It goes by how fast the notes
  come, not BPM alone, so a 60 BPM drill in quarters now reaches 66, and the same tempo in
  sixteenths still reaches 64. A reach you've set yourself doesn't change.
- **Chord charts draw open and muted strings smaller** (ADR 0329 D10). The ○ and × above the nut now
  scale with the chart, so on the chord picker's small charts they no longer run into each other.
- **Click withdrawal never brings back a beat you turned off** (ADR 0326). A bar thinned to its
  downbeat plays the downbeat as your beat row has it, so under 2 & 4 those bars are silent.
- **The metronome keeps its place when you change it** (ADR 0325). Changing the tempo while the click
  is running no longer restarts the bar, so dragging the slider no longer fires an accent at every
  step; the bar carries on at the new speed, the way a ramp step always has. A new time signature or
  subdivision now starts on the next downbeat, so the bar you're in finishes first. A drill on the
  neck or the strum lane keeps its place through a tempo change instead of jumping.
- **The click no longer stutters while the screen is busy** (ADR 0325). It's now queued on its own
  thread, so scrolling, or a sheet opening, can't hold it up.
- **Pictures in your references zoom** (ADR 0331). Pinch, or double-tap to go in and out, the way a
  PDF already does. Any note you wrote now sits above the picture.
- **Naming a chord by ear waits for its quality** (ADR 0370). In Name the notes, tapping a chord's root
  on By ear used to move straight on to the next chord, so the m7 you tapped after it landed on the
  wrong one. A chord now stays on its chip until you tap the next, so you can name it the way you'd say
  it: D, then m7. A single note, or Muted, still moves on by itself.

### Fixed
- **Turned on its side, the song player fits the screen** (ADR 0437). On an iPhone with a loop on, Back and Play ran off the edges, and with
  the first song's guide up neither was there to press. Now they stay put. *Loop controls*, **Follow** and **Grid** are beside the song's
  name, the guide stands beside the waveform, and the waveform takes the height that's left.
- **Upright, the song player fits the screen too** (ADR 0438). At the largest text sizes, or with the display zoomed, both of its sides were
  off the screen. On an iPhone SE the first song's guide pushed Back off the top. Now the text above the loops grows as far as there's room
  for it, and the guide shows a step at a time where three don't fit. A small window on an iPad fits as well. On an iPhone, *Set 85% as
  command* is as large as it is on an iPad.
- **You can see where a loop ends while you move it.** The loop's name was on the same line as its two times, and cut the second one off.
  Now it's above them. On an iPhone on its side, the drawer shuts as you start, so the waveform is there to drag on.
- ***Loop controls* says how to move a saved loop's ends**: tap the slider on its row. It still said to drag the loop's edge.
- **The tuner fits the smallest iPhone.** When you tuned up before a routine on an iPhone SE, *Listening…* ran into the title and
  **Start practising** was nearly all off the bottom. Now the note and the needle draw in to fit. At the largest text sizes, where
  most of its words were cut and *Listening…* was under the bar on any iPhone, it scrolls.
- **At the largest text sizes, *Tune up first?* says all of what it has to say.** It lost its last few words.
- **At the largest text sizes, every sharp and flat on the neck has its name**, in Draw your own, Name the notes, My tabs and Watch it
  on the neck. They were *…*, and the strings' names stood beside the wrong strings. In the row under Draw your own's neck, each note's
  number and string are back in its box.
- **With larger text, the custom chord board numbers its frets properly.** From the 10th up, each lost its second digit.
- **With larger text, the strings' names beside a playing board no longer run into each other.**
- **At the largest text sizes, a puzzle on its side keeps Show the rest clear of the count**, and *Fretboard* is no longer broken in two
  beside *From an earlier round*.
- **The Template row of an exercise is a row again on iOS 26.** It was a card 152 points tall.
- **A sheet's title isn't cut between its buttons.** *Send this routine* was *Send this rout…* on an iPhone SE. It goes on two lines there.
  So does the name of an exercise, a loop or a take at the top of its page, and **Save to Red Moon** in the share sheet.
- **The calendar behind *Jump to…* in the Journal shows every day in large text.** At the largest size the 10th onwards were all *…*. The page
  scrolls too: on an iPhone SE a month of six weeks was cut at the bottom at any size.
- **A custom chord's page scrolls** once it's taller than the screen, as it is with larger text, and under a chord with a name on the
  smallest iPhone (ADR 0433). Before, what didn't fit was out of reach.
- **Scrolling a sheet no longer presses the button your finger started on** (ADR 0432). On an iPhone, a scroll that began on a chord in
  the chord library put it in the drill and closed the sheet. It's iOS that presses it: always on iOS 18, and on iOS 26 and 27 if your
  finger had rested there first. Now nothing is pressed in the chord library, Name the notes, Count the notes, Versions, Watch it on the neck,
  Practice Settings, a puzzle's settings, the metronome's Chords page, the metronome itself when you open it from a song, the plan's page,
  or any other page of a sheet that has buttons to scroll past. On iOS 18 a small button in a list can still do it, if your finger rests
  on it first.
- **A sequence no longer stumbles at the top of the scale** (ADR 0427). In 3rds, in 4ths or in groups, a scale went on with bits of the
  pattern once there weren't notes enough for it, and came back to its top note over and over before it turned round. Now it stops on its last
  whole group, plays the top note twice as it turns, and comes back the way it went. Exercises you've already made do too. Some of them are
  longer for it, most of all in quarters, because a run stays at each tempo until the scale has been all the way round.
- **One string hammered out of a chord that's still ringing can be joined to it** (ADR 0420). Tapped as two notes, the second only
  said that the first was on another string. If you placed the ringing string again, one link takes it out: **Take G9 out**.
- **Most common marks the same shape in every key** (ADR 0421). For a Lydian scale and a plain minor arpeggio it was on a less usual one
  in nine of the twelve, and a new exercise opened there. Exercises you've already made keep their shape.
- **A bend let down on one string of a double stop writes its r on that string alone** (ADR 0296). The tab put one on the string
  you'd only held as well, as if you'd bent that too. Tabs you've already written are put right.
- **Into it and Bend stay on the screen at the larger text sizes**, in Name the notes, My tabs and Draw your own. They ran off the
  side, and now they take more rows.
- **With VoiceOver, you can get to Undo** (ADR 0424). The message at the bottom of the screen is read out as it comes up, in the lists,
  the song player and the song map, and it says where **Undo** is. It stays until you use it, close it with **Close message** or a
  two-finger scrub, or open something over it. It used to go after a few seconds without a word.
- **With VoiceOver, Undo in the song player says what it puts back.** After you saved changes to a loop, set its command or
  changed the song's tempo, it said *Restores the deleted item*, though nothing had been deleted.
- **A loop deleted in the song player stays deleted** (ADR 0424). Leave Red Moon while **Undo** was still up, have iOS close the app
  before you were back, and the loop was there again.
- **A long strumming pattern no longer pushes the screen off its sides** (ADR 0414). Sixteenths in 6/8 did at any text size, and
  every pattern did at the largest. The arrows now draw in to fit.
- **At the largest text sizes, an exercise card's title and buttons no longer break in the middle of a word**, and the tempo
  ruler's names and numbers no longer run over its marks (ADR 0414).
- **Update is in reach while you type a song's notes** (ADR 0414). The keyboard's ✓ lay over half of it and took the tap.
- **After a pause, the board keeps up with the click** (ADR 0416). Press **Resume** and the board, the strumming arrows or
  the chord strip stood still for as long as the count-in had been, then ran that far behind the click for the rest of
  the run. Now they start again with it.
- **On Backing's and the Metronome's Mix, the percentages stay on one line at the largest text sizes** (ADR 0416).
- **On *Sound credits*, the arrow beside a library no longer covers its words at the largest text sizes** (ADR 0425).
- **Under a swung click the board swings too** (ADR 0416). A drill in eighths or sixteenths lights each note where the
  click puts it. It used to walk straight.
- **A bass arpeggio no longer offers Octaves** (ADR 0414). It always plays its two octaves, whatever the row said.
- **Names on the tempo ruler don't run into each other** (ADR 0414). *Larghetto*, a few steps before *Adagio*, is left off it.
  The line under the number still says it.
- **VoiceOver says which rows of a menu need the plan** (ADR 0415): *Make exercise…* in a preset's **⋯**, and *Practice this
  progression as triads* where you touch and hold a progression. They drew a lock and didn't say it.
- **A progression someone sends you lines its chords up along the top** (ADR 0414), where one held for two bars stood higher.
- **Your first reminder rings** (ADR 0409). Switching on **Remind me** for the first time brings up iOS's question about
  notifications, and iOS had thrown the reminder away before you could answer. So nothing rang, even after **Allow**, until
  you next opened that routine or changed its days or time. One you set while notifications were off was lost the same way.
  Now Red Moon hands them over as soon as they're allowed, and any that were lost come back when you open it.
- **A reminder nobody has allowed no longer says when it's next** (ADR 0409). If you left Red Moon while iOS was asking, nothing
  rang, but the routine, its card in Practice, Settings and the widget all went on naming a time. Now the routine and Settings
  say it isn't being delivered, and **Allow notifications** there asks you again. If you allow them in the Settings app instead,
  the warning has gone when you come back.
- **A reminder you switch off while notifications are off stays off** (ADR 0409). iOS had kept it, and rang it again once
  notifications were back on, though Red Moon said it was off. One you'd moved rang at its old time, and one whose routine you'd
  deleted rang too.
- **At the largest text sizes, the note that notifications are off no longer breaks a word in two** (ADR 0409).
- **A sound that can't start no longer looks as if it had** (ADR 0405). iOS can refuse one, as it may during a phone call, and
  the Metronome, an exercise, a song and a loop all went on regardless, with a stop button and nothing to hear. Now a song or
  a loop waits, paused, and the Metronome and an exercise stay as they were. The same could happen after headphones or a
  speaker were changed while the Metronome was paused.
- **A click you switch on with a block of your own practice already open plays at the block's tempo** (ADR 0405). It played at
  90, in four, whatever the block said. Switched off there, it stops. It clicked on, with no button left to stop it by.
- **A song you're importing no longer opens over what a reminder or a widget has just opened** (ADR 0405). It waits for you in
  the library.
- **A sheet that needs the plan has *Not now* while the App Store is still answering** (ADR 0406). There was only a spinner.
- **A tapped reminder brings you back to its routine from a song you've just opened from another app** (ADR 0406). With the song
  over the routine's page, the tap did nothing.
- **A song shared from another app no longer ends the routine you're playing** (ADR 0406). The *Added* message closed whatever
  was open to make room for itself: a routine, the Metronome with its click, or a sheet with something half written in it. Now
  it waits until you've closed that, and so does anything somebody sends you.
- **Two scale shapes are fingered the way players finger them** (ADR 0403). In position 5, which is natural minor's most
  common box, one note was on the wrong string: A natural minor's B is on the G string now, next to the C it leads to.
  Harmonic minor's raised 7th moves there too, to sit under its root. In position 4 a note was missing near the top, in every
  seven-note scale and three of the arpeggios, and it's there now. An exercise you already saved in one of those positions
  changes with it: the first sounds the same, and the second is a note longer each way. Every scale and arpeggio shape was
  checked, and no other note was wrong or missing.
- **Tapping what an entry says opens it, in an exercise's or a loop's Journal** (ADR 0400). The words kept the tap to
  themselves, so only the rest of the row opened it.
- **An exercise's new name is kept when you tap a song linked to it** (ADR 0400). The song opened, and the name went with the
  sheet.
- **A line half written on a snag stays with its note** (ADR 0400). In *Name the notes*, taking a note out, or undoing that, left
  the line on the note that took its place.
- **New instructions on a block of *Your own practice* could be lost on Done** (ADR 0400). With large text they could scroll
  right out of sight, which saved them, and **Done** then put the old ones back. Sending the exercise before **Done** sent the
  old ones too.
- **A recording you share to Red Moon no longer opens over a song that's still playing** (ADR 0395). **Open**, on the *Added*
  message, pauses what was playing first. The two could sound at once, with no way to stop the first but going back to it.
- **Something you're sent says *Added* when the second try at saving it works** (ADR 0395). After *Couldn't save*, **Try again**
  saved it and said nothing.
- **A very long tab opens at once** (ADR 0394). Its page drew every row before it showed any, and a few thousand notes could
  hold Red Moon still for many seconds.
- **A damaged tab, chord or progression no longer stops the app** (ADR 0394). A tab with an impossible fret or time
  signature, from a backup that had been edited or damaged, closed Red Moon as My tabs opened. It's now put back on the
  neck as it's read.
- **An exercise somebody sends you said the wrong target before you added it** (ADR 0393). *Add this exercise?* printed a
  tempo from when the exercise was first made, and the one you got aimed lower. It says the one you get.
- **Send this routine says that descriptions go** (ADR 0392). The routine's own description and each exercise's have always gone
  with it, but the screen listed *Your notes* under **Stays with you**.
- **A reminder opens its routine whatever you have open** (ADR 0387). With one reminder's routine on screen, tapping
  another's did nothing, and with the Metronome up the routine opened behind it. A tapped reminder could also close a
  tab you were writing, a routine you were editing or one you were playing. It now opens its routine in place of
  what's there, and asks first if that would lose something.
- **A song's player is made when you open the song** (ADR 0388). The Library used to make one for every song on screen,
  each with its own audio engine, and make them all again after every save. Active listening, Improvise, the loop
  trainer and *Watch it on the neck* did the same behind the screens that open them. Each is now made once, when it
  opens.
- **Typing in a song's notes no longer builds a routine with every letter** (ADR 0401). *Song details* can build you a
  routine from the song, and Red Moon was building the whole routine each time anything on that sheet changed, whether you
  opened it or not. *Build a session*, from a collection, did it each time you picked a length, and *Today's session* did it
  after every block you finished. Each is now built once, when you open it.
- **Connecting headphones with an exercise open is less likely to close Red Moon** (ADR 0388). The Metronome, an exercise and
  the tuner made a new audio engine each time anything behind them changed, and threw the last one away. The one crash we've
  seen came as headphones connected just after. Each screen now makes one, when it opens.
- **Restore brings a copy back.** In Settings ▸ Your data, *Restore this copy?* closed itself about a second after
  it opened, so nothing could be restored. It now stays until you choose. Afterwards the sizes on that page count
  what came back, and a reference picture is no longer counted as a recording. If your iPhone hasn't room for the
  copy's recordings, nothing is added and it says so, so you can make room and restore again.
- **Contact Support opens and stays open.** The form in Settings ▸ Help & About could slide up and close
  itself half a second later. The row also ignored a tap in the space between its words and its envelope. One
  tap anywhere on the row now opens the form.
- **Link exercises opens on your exercises.** From a song's details it nearly always opened on *No exercises in
  your library yet*, however many you had.
- **The metronome's beats and tempo stay put as the chords change.** A long chord name made the chord card
  shorter, and everything under it moved. The card now keeps its height, and the name shrinks to fit it. At the
  largest text sizes the band's tiles keep their names in one piece, where they read *Dron/e* and *Chor/ds*.
- **What you make is kept the moment you make it** (ADR 0318 D9). A new exercise, a copy, a folder, a saved
  chord, a progression, a song you'd just added, and a loop, a marker or a snag in the song player were written
  to your iPhone some seconds after you made them, and an app that closed before then came back without them.
  They're saved as you make them now, and so are edits, stars and deletes in the same places. If a new exercise,
  a progression, a song's details or notes, or a song you're adding can't be saved, Red Moon says **Couldn’t
  save**, with **Try again**.
- **Cancel on a song's notes leaves them as they were.** It kept what you'd typed, and said *Saved*: a tap on
  either button pressed both.
- **What couldn't be saved is saved once** (ADR 0318 D10). With your iPhone full, each save that failed left an
  extra copy of anything new. Once there was room they were all saved, so *Try again* could leave two or three
  of the same thing. It leaves one now. A restore that couldn't be saved could leave its exercises and songs
  behind the same way, and doesn't now.
- **Leaving a loop while it counts in doesn't start it.** If you went back during the *3, 2, 1*, the loop
  started anyway, and played on with its screen gone. It now stays silent. A song in a routine counts in the
  same way, and had the same fault.
- **Up next says when the next block is Improvise.** On a routine block's Done screen, an improvise block
  showed only its song, under a training loop's icon. It now says *Improvise* before the song, with
  Improvise's icon, as its row in the routine does.
- **On iOS 18, a marker shows the moment you drop it.** With the song stopped, a new marker took 3 to 6
  seconds to reach the Markers panel and the waveform. A snag is added the same way now.
- **Count the notes keeps the pass you counted when you play the loop again** (ADR 0374 D5). Now and then,
  pressing play after counting took the pass off the list and switched **Save** off until the loop came
  round. A note tapped before then started a pass that Save would have kept instead.
- **Add this exercise? puts each value under its name at the largest text sizes.** Side by side, they
  broke words in two (*Typ/e*).
- **A routine that asks whether you've tuned up waits for the answer** before it builds its first block.
  A block built under the question could start behind it.
- **At the largest text sizes, rows put their control under their name.** The run editors broke words
  in two: their menus (Rhythm, Repeats, Scale and the rest) read *Repea/ts* beside *Eighth/s*, the
  picking run's steppers *Stagge/r per string* beside *Of/f*, and its Movement header *Movemen/t*.
  Practice Settings cut its tempos and holds to *…*: a tempo of 90 read *…* and a hold of 15 bars *……*.
  At the accessibility text sizes, the menu, the stepper or the − value + now sits under the row's name
  with room for every word, and Practice Settings' values are wider to match. The triads editor's
  Progression and Frets rows do the same. So do a new exercise's command tempo and a freeform block's
  click tempo, which use Practice Settings' tempo row. A Movement or Advanced header puts what's on under
  its title, and **Watch** and **Display** go one under the other when they don't fit side by side. The
  standard text sizes are unchanged, but for one row: on a 375-point phone like the SE, the triads
  editor's **Frets** broke as *Fr/et/s* beside its two steppers, and the steppers now go under it.
- **An ⓘ's explanation can be read whole at the largest text sizes.** Its popover is 260 points wide,
  and a long explanation ran off the screen and was cut down one side. At the accessibility text sizes
  the explanation now opens in a sheet that scrolls, under the name of what it explains. Every ⓘ in the
  app uses it.
- **The metronome's beat dot stays on the click you hear when headphones come or go** (ADR 0363 D8).
  The dot allows for the time the sound takes to reach you, a fifth of a second or so over Bluetooth,
  but it measured that only when the click started. Headphones connected while it played left the dot
  ahead of the click, and resuming on the speaker after they came out left it behind, until the next
  Start. It is now measured again on Resume and whenever the sound moves to another output, and the
  new chord card keeps to the same moment.
- **Section headings no longer look greyed out.** On Practice ▸ Loops each song heading was set in a
  faint grey, fainter than the number of loops beside it, so a list with every song closed read as
  switched off, in light and dark. The song library's headings (the letters, and the Mastery and
  Recently Added groups) and References sorted by Site or Where it's used had the same grey. Every
  section heading is now in the full-strength text colour, as the template headings on Exercises
  already were; the arrow and the count stay grey.
- **Rating a run no longer throws away the tempo you just set** (ADR 0348). On the Done screen, switching
  on *Change the command tempo*, stepping the tempo and then tapping *How clean did that feel?* reset
  the card and switched it off, so nothing changed when you finished, and a rating of 3 hid the card
  altogether. Once switched on, the card now keeps what you set whatever you rate. Switch it off to let
  the rating lean it again.
- **Tapping the neck in the tab writer no longer stutters** (ADR 0342). Saving the tab as you wrote made My
  tabs, underneath, read every tab you've kept and draw the writer again, so the delay grew with your tabs.
  The writer now keeps a tab when you tap **Done**, as Name the notes and Draw your own do. **Back** with
  something written asks *Leave without saving?* first, and a tab you open and close unchanged no longer
  moves to the top of My tabs.
- **A note you tap on the neck appears at once** (pocket-517). The spot you tapped eased back from being
  pressed, and the note it placed faded in with it over half a second, behind the strip that had already
  moved on. That was the lag still left in the tab writer after saving moved to **Done**, and Name the notes
  and Draw your own, on the same neck, had it too. A spot no longer dims while you press it.
- **Something you delete stays deleted when Red Moon closes straight after.** A drill, routine, song or
  take deleted from its list, or a progression from its page, could come back the next time the app
  opened, if it was closed in the moment after the delete. Each delete is saved as it's made now.
- **A loop you resize while paused plays its new bounds.** Set an A/B span, pause, drag an edge in,
  press play: the song played on past the new end, out to where the span used to stop. It loops the
  span you see now, from where you paused if that's still inside it, else from its start. ✕ while
  paused had the same fault: play went on looping the cleared span. It plays on through now.
- **One dot per fret on a Legato board.** Where a run hammered onto a fret and later picked it, the
  board drew two faint dots there, one over the other, so that fret looked brighter than the rest. It
  draws one now, however a note on it is played.
- **Draw your own calls a rest a rest.** *Into it* said a rest before a note "isn't named yet", the
  wording from Name the notes.
- **A PDF you attach stays a PDF** (ADR 0331). It was being saved as a picture of its first page, so
  a tab of several pages kept only page one, at a size too small to read. PDFs attached before this
  update stay as those pictures: attach the PDF again to get every page, sharp at any zoom.
- **The song map's tab stays readable at larger text sizes.** Each string's name and notes printed over the
  next string's, and the chords and bar numbers over the top one. The lines now grow with your text size, so
  everything keeps its own row.
- **The Journal's search box says what it looks for in full:** *Song, exercise or date*. It said *Search by song, exercise, template or
  date*, and most screens cut it short. It still finds a template.
- **A few things were in iOS's blue and are in Red Moon's colours now:** the pencil and **Update** in a song's details, a loop's
  *Journal* row, its **Command tempo** slider and **Set**, the eye on *Watch it on the neck*, and **Cancel** while you trim a take.

### Internal
- **Lint asks for both halves of what keeps a scroll from pressing** (ADR 0432). `sheet_scroll_presses`: a scroll view in a file named
  for a sheet has `scrollsPastItsButtons()`. `bare_style_beside_an_in_sheet_one`: where one button in a file has an in-sheet style, they
  all do. `PlainInSheetButtonStyle.swift` is `InSheetButtonStyle.swift` now, with a twin for each of iOS's looks, and
  `InSheetButtonStyleTests` holds each to the same picture as the one it stands for.
- **The iPad's tests close Red Moon before they turn the iPad** (`turnWithNothingOpen`). Five of them needed a second try in four
  runs from 26 to 29 December, each as it opened the app. The launch closed the last test's copy while the iPad was still turning,
  and iPadOS opened Red Moon again to finish the turn. Ten rounds of that on a simulator opened eighteen copies, and now open ten.
- **The iPad is on in every build** (ADR 0413). `TARGETED_DEVICE_FAMILY` is `1,2` for the app and both extensions, so the
  entries below that say *Debug builds only* are in the release too. `IPadSupportTests` reads all three. `iPad smoke` runs
  on `main` as well as on pull requests, and `scripts/main-ui-green.sh` wants it and `UI tests` green. Seven sentences that
  called the device a phone don't, and a lint rule, `phone_in_user_copy`, stops the next one.
- **No word on a widget is cut on the smallest there are** (ADR 0413 D5): an iPad mini's, and a small iPhone's with Display
  Zoom on. `WidgetFacesTests` draws every face there and found four that were, two of them on a small iPhone with larger text
  too: the Metronome's 288, which read *2…*, and the tuner's strings in *Half step down*.
- **A round of puzzles on an iPad stands in the readable column** (ADR 0413 D9). It took the whole window, and on its side five frets
  were stretched right across it. `ReadablePageTests` measures the question, its answer, the bar and the round's end. On a phone
  nothing changed.
- **The picture script builds again.** `UITestCase.swift` calls `UITestCase+ScrollingBack.swift` since #559, and
  `PocketShootUITests`, which CI doesn't build, never got the second file. So no picture could be taken, the manual's or the App Store's.
- **A UI test restores a copy** (`RestoreUITests`). No test had ever opened *Restore*, so nothing noticed that it
  didn't work. The test is handed its files in place of the system's picker (`RestoreCopySeed`): one that isn't an
  archive, then a copy for a restore that can't be saved and one for a restore that can. What a restore opens hangs
  on the page now (`RestoreHost`), not on the section, where every row presents it (`docs/swiftdata-gotchas.md`).
- **UI tests bring back a row that one swipe took past the top** (`pullBack`). `scrollIntoView` only swiped up, so
  the row was gone for good, and the test said the drill wasn't in the library.
- **Red Moon's first server** (ADR 0350). `infrastructure/support/` is one route on API Gateway and a Lambda
  in London that emails a support message through Amazon SES. It stores nothing, and its logs hold a request
  ID, a status and a reason code. In the app `SupportServerSender` replaces `FormspreeSender`, behind the same
  `SupportSending`, and `SupportRequest.payload` takes the server's field names. The app's tests and the
  server's share one sample message (`PocketTests/Fixtures/support-message.json`), so neither side can change
  the fields alone. The daily practice summary the server was first planned for (ADR 0349) is recorded as
  withdrawn, and its brief is gone from `infrastructure/`.
- **The iPad's bigger sheets take a page** (ADR 0382 D4, slice 7; Debug builds only). The chord picker, the
  progression picker, adding to a routine, *New exercise*, *Edit shape*, a song's details, *Active listening*,
  *Improvise* and *Name the notes* open at the page size in place of the small form sheet (`pageSheet`, iOS 18 and
  later). Their lists and forms stand in the readable column, and the chord picker has six shapes to a row
  (`ChordPicker.columnCount`, `ChordPickerColumnsTests`). `iPad smoke` gains `IPadSheetUITests`. On a phone nothing
  changed. *Active listening*, *Improvise* and *Name the notes* came up small from a loop's *Edit loop* until a page
  stopped setting a height of its own (ADR 0413 D10).
- **The Oracle's UI test is out of the full run** (ADR 0377 D5). Nobody has been able to open the Oracle since ADR 0211,
  and its test still ran on `main`. It went red when #574 made *Written on your phone* say *this device*. The test reads the
  new words now, and runs by hand. The check that the Oracle can't be reached still runs on every pull request.
- **The iPad's lists and forms stand in a readable column** (ADR 0382 D4, slice 6; Debug builds only). The exercise,
  routine and loop lists, a routine's page, the Toolkit's lists, Help, the glossary and the run screens without a
  step chart stretched their rows across the whole window. They take ADR 0105's 700 pt now. The list itself keeps the
  window, so a drag that starts beside the rows scrolls them (`readableRows`, `ReadablePageTests`,
  `IPadPagesUITests`). The Library, Settings, the Journal and the practice log do the same now, and My chords shows
  four diagrams across. On a phone nothing changed but one sheet: with the phone on its side, the song player's
  settings line up with the other sheets there.
- **The Journal on an iPad has the Practice log beside it** (ADR 0382 D4, slice 5; Debug builds only). In a window
  with room for the sidebar, the log is a 380 pt column to the right of the timeline, with its name and its ⋯ at
  the top. A thread, and the accessibility text sizes, have the timeline alone, and so has an 11-inch upright,
  where Home's *This week* still opens the log. `JournalTabView.showsLog` is the pure rule
  (`JournalColumnsTests`), and `iPad smoke` gains `IPadJournalUITests`. On a phone nothing changed.
- **The Metronome on an iPad** (ADR 0382 D4, slice 5; Debug builds only). One screen, stopped and playing alike,
  where a phone swaps one for the other. On its side the beats, the tempo and its tape stand on the left over
  **TAP**, **Start** and ●, with the chord card, the band and the ramp's settings on the right. Upright, and at
  the accessibility text sizes, they stand in one column. **Start** and **Pause** move nothing. The ramp's settings
  are always open there, with **Start ramp** at the top, so the band has a *Click* tile where the *Ramp* one was.
  In the sidebar the Metronome is now a place like the others: its row closes what's open, asking first if that
  holds unsaved work, and leaving it stops the click and logs the minutes. `MetronomeLayout` is the pure rule
  (`MetronomeLayoutTests`), and `iPad smoke` gains `IPadMetronomeUITests`. A phone keeps its two screens.
- **The song's tab stands beside an iPad's player** (ADR 0386; Debug builds only). With two columns it sits under
  the loops, drawn from the same notes as the map's Tab view. The line being played is marked, and the tab holds
  still until that line or the next isn't all on show, then turns to it like a page. In a loop whose lines fit it
  never moves. A tap on a line goes there without starting or stopping the song; a line the armed loop doesn't
  reach lets the loop go. A line that holds more than the column fits is broken at a bar line, where the map's
  scrolls sideways. The loops take their own height up to half the column and then scroll, and the tab has the
  rest. With no notes worked out it's one folded row, *Tab · None*, which says where they come from and offers
  **Active listening** on the loop being played. `SongTabFollow`, `SongTabLayout.fitting` and
  `SongPlayerLayout.sideColumn` are the pure rules (`SongTabFollowTests`, `SongTabLayoutTests`,
  `SongPlayerLayoutTests`). `SongTabPanelTests` measures the shared column on a real screen, `SongTabPlayerTests`
  taps its lines on a real player, and `iPad smoke` gains `IPadSongTabUITests`.
- **A run on an iPad on its side has two panes** (ADR 0382 D4; Debug builds only). The drill takes about 60% of
  the width, where its fretboard, strumming lane, chords and step chart used to stretch across all of it: a
  four-fret board drew each fret about 11 times as wide as its strings are apart. The shape now stands in a card
  about 1.4 times a phone's size, a fretboard shows at least six frets so none is stretched, and the tempo under
  it is about 116 pt. Beside a run of its own stand its notes, with a field to write one, its last take, which
  plays there, and Practice Settings and Backing. Beside a routine's block stand the routine's blocks: a tap on
  one goes there, a block that ran to its end is ticked, and *Previous* and *Skip* sit under them in place of
  the progress strip. Start and Pause move nothing on the left but the chart. While paused it stands on the
  right, and the tempo and the step marks stay where they were. Upright, in a window under 900 pt wide, and at
  the accessibility text sizes, a run keeps its one column. `RunPanes` is the pure rule (`RunPanesTests`),
  `RunShapeCardTests` measures the cards it counts on, and `IPadRunUITests` checks the real screen.
- **A run on an iPad draws its step chart in proportion** (ADR 0382 D4, slice 4; Debug builds only). An
  exercise or a loop, stopped or paused, drew the phone's 96 pt chart across the whole screen: about 12
  times as wide as its bars were tall on an 11-inch on its side. It now keeps the iPhone 17's proportions,
  about 3.7 to 1, with its bars at most 30% of the screen's height and never over 300 pt: about 213 pt on
  an 11-inch upright. They grow only into room the screen has spare: under a drill's fretboard, a loop's note
  card or a routine's progress strip they take what is left above the transport, down to the phone's 96,
  where the screen scrolls as it did. The routine player's tune-up offer, a block's Done screen and the
  session's end stand in a centred 700 pt column. `RunScreenLayout` is the pure rule
  (`RunScreenLayoutTests`), and `iPad smoke` gains `IPadRunUITests`, which measures the chart both ways up.
  On an iPhone the run screens are as they were.
- **The iPad sidebar's tests pass on every iPad the simulator has.** They were written on an 11-inch, and two
  failed elsewhere, on main too. *Upright it opens over the screen* has nothing to open over on a 13-inch,
  which is 1032 pt wide upright and keeps the sidebar beside it (`WindowLayout.sidebarFromWidth`, 1000 pt):
  there it checks the sidebar is beside and skips the rest. *A row asks before losing work* tapped Journal
  while typing, and on an iPad mini on its side the keyboard squeezes the sidebar to Home, Practice and
  Settings; it asks from Practice instead. To stay, it taps outside the question on the writer's title: the
  fixed point it used landed on the tab's Rhythm row on a mini, whose sheet then covered the sidebar. Its
  taps that open something are tried again if the simulator loses one, as Toolkit's first tap was, which
  left no *My tabs* to find, and it types into the tab's title once the field holds the keyboard. *Jump
  back in and a reminder land with the sidebar* waits for the sidebar to slide away before asking for it
  back: until then it lies over the button that brings it back, which has no point to tap.
- **On an iPad, the transport sits under the overview, with markers and snags under it** (ADR 0382 D4;
  Debug builds only). With two columns the transport no longer stays at the bottom: an 11-inch on its side
  had about 150 pt empty between it and the overview. Markers and snags stand side by side in that height
  instead, and the loops have the right-hand column to themselves. Each panel is open while it holds
  something and says *None* while it doesn't, so a first marker opens it; it folds apart from the list's
  panel. They take at least 104 pt, which the waveform gives way to: about 9 pt on an iPad mini on its side.
  A window under 640 pt tall keeps them under the loops. `IPadSongPlayerUITests` drops a marker there.
- **The song player on an iPad** (ADR 0382 D4, slice 3; Debug builds only). From 900 pt of its own width
  the player takes two columns: the speed bar, the waveform, the overview and the transport on the left,
  and the loops, markers and snags beside them, about a third of the width. An 11-inch iPad on its side
  has two, with the sidebar hidden or shown; upright it keeps the phone's stack. The waveform keeps its
  proportions: about 2.76 times as wide as it is tall, the first mockup's, never under the phone's
  140 pt or over 300, so a wider screen shows more bars rather than taller ones. `SongPlayerLayout` is the pure rule
  (`SongPlayerLayoutTests`), and `iPad smoke` gains `IPadSongPlayerUITests`, which turns an 11-inch
  iPad both ways. On an iPhone the player is as it was, upright and on its side.
- **The iPad sidebar's tests wait for the sidebar to arrive.** On iPadOS 18.5 a row tapped while the
  sidebar was still sliding in did nothing, so *Upright it opens over the screen* failed every time on a
  Home left seeded by the test before it, which slows the slide; slice 2's own build failed the same way.
  The row is now tapped once it stops moving. *A row asks before losing work* taps *Toolkit* again if the
  tap straight after *Leave* is lost, and still fails if the row asks a second time.
- **The iPad's sidebar** (ADR 0382 D3, slice 2; Debug builds only). On an 11-inch iPad on its side, a
  sidebar stands beside the screen: Home, Practice, Metronome, Song library, Journal, Toolkit, Puzzles and
  Settings, with **+** in its header. Upright, it opens over the screen from its button. A song or a run
  hides it, and its button brings it back. A row asks before it leaves unsaved work, as Back does. The
  app keeps one navigation stack at every size and the sidebar is drawn beside it, so resizing the window
  never closes or restarts a song. On an iPhone nothing looks different: Home's tiles, gear and **+** are
  where they were, now written through `RootNavigation`'s path, and the import overlay covers the
  navigation bar too. In a window, the sidebar's header and the song player's Back sit after iPadOS's own
  close, minimise and full-screen buttons rather than under them.
- **A window's size picks its layout** (ADR 0382 D2, slice 1). `WindowLayout` is a pure function of the
  window's size: *Short* under 500 pt tall, *Phone* under 700 pt wide, *Wide column* to 999 pt,
  *Sidebar* from 1000 pt. `View.onWindowLayoutChange` measures the window, safe areas included. The
  practice screen's side rail now follows *Short* instead of `verticalSizeClass == .compact`, which an
  iPad never reports. On an iPhone that is the same answer in both orientations, and
  `WindowLayoutTests` pins it at every iPhone size iOS 17 runs on. On an iPad the orientation gate
  allows all four orientations (D5); the Info.plist lists them under `~ipad` and allows one window
  (D1). Nothing changes on the iPhone.
- **The Start here smoke test waits for Markers to stop moving.** It folded Loops and tapped Markers
  while Markers was still sliding up, so on a busy simulator the tap opened Snags. It now waits for
  the fold and for the header to settle (`UITestCase.settled`, moved up from the export tests).
  Chasing it found UIKit re-laying out the player's navigation stack thousands of times a visit when
  the CPU is starved, on `main` as well; that's in `docs/backlog.md`.
- **Recordings can be heard on the metronome's clock before they're built in** (ADR 0327). Debug
  builds only: Settings ▸ Developer ▸ *Audition recordings* takes the recording session's files from
  Files, groups them by drum or note from the brief's names, and plays a group in time against the
  click (every beat, beat 1, 2 & 4, eighths, or hard-medium-soft) or a file alone. Each file shows when
  its sound starts, its peak and body level, how long it rings, whether it clips or stops while still
  sounding, a note's pitch in cents from its name, and how its format and name differ from the
  brief's. `scripts/make-audition-standins.py` writes stand-ins with known answers. None of it is in a
  release build.
- **The drone was heard on a Debug screen before it was built in** (ADR 0352). That screen, *Hear
  the drone*, was never merged on its own: its synth, schedule and renderer moved into the
  metronome (ADR 0353), and the lessons it taught are in `docs/audio-gotchas.md`. The metronome's
  timeline now reports every downbeat, sounding or not, which is what the drone follows. The loop
  has no seam, the fifth is an exact 3:2, and every key is within a hundredth of a cent.
- **The band's sounds come from CC0 sample libraries, chosen by ear** (ADR 0357). The kit is
  Virtuosity Drums' close mics with two kicks, Big Rusty's for the rock side and Virtuosity's own for
  the jazz side; the keys are Meta Piano with a gentle lo-fi tone built in; the guitar is Meta Steel
  Guitar; a clap and a shaker come from VCSL. `scripts/cut-sounds.py` cuts them into the brief's 177 file
  names, each traced to its source in `provenance.json`, ready to hear on the audition screen, which now
  reads the second kick, `kick_jazz`. Nothing ships yet: Debug builds only.
- **The audition screen reads keys and the new drum names** (ADR 0327). Keys files named
  `keys_c4_m.wav` group as *Keys, C4*, after the guitar, with their pitch checked against the name.
  `clap` and `shaker` hits group as kit pieces. Before this, all of them were flagged as names the brief
  doesn't use. Debug builds only.
- **The quizzes' guitar can be heard before any quiz is built on it** (ADR 0378, slice 1). Debug
  builds only: Settings ▸ Developer ▸ *Quiz guitar* plays the recorded guitar on a small engine of its
  own, as the quizzes will. It plays a note at a string and fret, two notes one after the other or
  together, a chord as the band voices it, a progression, and three of the quizzes' phrasings with the
  mockup's timings. Every note alone, E2 to E5, is brought to the same loudness: the recordings run
  17 LU apart, the high notes the quietest. The band still plays them as they are. The screen shows
  what the phone measures as it plays.
- **The quizzes' engine** (ADR 0378, slice 2). The eight quizzes' questions and answers, how a round
  mixes them, and what becomes of a missed question, as pure code with unit tests. Nothing is on screen
  yet. A round gives each ticked quiz an even share, counting the missed questions that come back, and
  never asks one quiz twice running while another has questions left. Every note a question plays, and
  every *Hear yours*, stays between E2 and E5. The Debug screen's three phrasings are now the quizzes'
  own.
- **The store keeps missed puzzle questions, and so does the backup** (ADR 0378 D5, slice 3). A new model,
  `MissedQuizQuestion`, holds each missed question as the engine wrote it, so a question a later build
  adds waits rather than breaking a read. The backup gains an optional `missedQuizQuestions`, so an
  archive written before it still restores, and a restore lists **Missed puzzle questions** on a line of
  its own, skipping any the store already has. Runs gain the `quiz` kind, with no unit, so no goal
  claims one. The Toolkit's colour gains a button shade, `toolkitCTA`, which the puzzles' buttons wear;
  its contrast is tested in every theme and look. A wrong answer's ✗ has a red of its own, `wrongMark`:
  system red is 2.36 : 1 on the answer card in light, and `wrongMark` is 4.97 : 1, held to 4.5 : 1 in every
  theme and look.

### Changed — build and CI
- **CI's time limits go up before they're hit** (ADR 0414 D6): the required job's from 30 to 45 minutes, and the full UI run's
  from 180 to 240. On 2026-12-25 a required job that passed took 29, and a full run that passed took 149.
- **A check that older files still open** (ADR 0391). `scripts/check-archive.py` fails when a field added to
  anything the app decodes would stop an older backup, or a file somebody sent, from opening. It runs every
  time, in the pre-push hook and in the required job, takes about a second and needs only Python.
- **The support server has a check** (ADR 0350 D6). `support-server.yml` runs the server's tests and
  validates its Terraform when a pull request touches `infrastructure/` or the shared sample message. It isn't
  a required check, and it can't reach AWS: changes go live by hand, from a signed-in Mac.
- **Pull requests run the iPad's own UI tests** (ADR 0382 D8). A third job, `iPad smoke`, runs a new test
  plan, `PocketiPad`, on an iPad Pro 11-inch on iOS 18.5. It isn't a required check. The required job and
  `UI smoke` stay on the iPhone and don't change.
- **The UI tests look at once** (ADR 0385). XCTest's `waitForExistence(timeout:)` waits a second before its
  first look, even when the thing is already on screen, and the suite makes about 2,000 of those waits:
  35 of its 94 minutes on CI. The UI tests now have their own version, which looks at once and hands over
  to XCTest's if nothing is there after 0.6 s. Every existing call uses it unchanged. `launchApp()` rests
  for one second on purpose, where the slow waits used to by accident, and `testAppLaunches` fails if the
  tests ever go back to XCTest's version unnoticed. Thirteen checks that something *doesn't* turn up (an
  alert, the Undo banner, a round opening again) keep looking for a full second, since looking too soon
  would pass. Tests that touch the song player right after opening it now wait for *Loading song* to go
  first (`songPlayerIsReady`): the slow waits had been covering for that. One that counted on an earlier
  test's song now brings its own.
- **Debug builds run on the iPad** (ADR 0382 D7, slice 1). Debug sets `TARGETED_DEVICE_FAMILY` to
  `1,2` for the app and the share extension, so the iPad build exists on the simulator and a
  development iPad while its screens are built. Release stays `1`: TestFlight and the App Store still
  get the iPhone app, which runs on an iPad in compatibility mode. Release changes only on Tomisin's
  go (D9).
- **`scripts/run-device.sh` finds a connected device again, and takes one ID per device.** The
  CoreDevice update that Xcode 27's first launch installs makes `devicectl list devices` print each
  device's UDID instead of CoreDevice's own identifier, and list the simulators too. The script looked
  for the identifier, and under `pipefail` its `grep -q` stopped at the match and killed the longer
  list (SIGPIPE), so a connected iPhone or iPad read as missing. It now reads the whole list and gives
  `devicectl` the UDID, so the iPad needs only `POCKET_DEST_UDID`.
- **`main` doesn't run the UI suite again on a tree a dispatched run already passed** (ADR 0377). The
  whole suite takes about two hours now, and a branch dispatched before merging ran it twice: once on
  the branch and once more on the same tree on `main`. When a dispatched run passed on the exact tree a
  merge puts on `main`, `UI tests` there names that run and reports green in a minute or two. Any
  other push runs the suite as before, so dispatch after merging `main` into the branch. `PocketUI`
  also skips `PracticeRunUITests`, which the smoke runs and the suite proves twice more. The release
  rule is unchanged: no release build until main's UI job is green.

## [1.6.1] — build 15, cut 2026-11-26

### Changed
- **The song player counts in the Practice log** (ADR 0322). It logged nothing, so looping a passage
  there, or ramping it on the automator, counted only if you had started it from Practice. It now logs
  the time it plays, not the time it's open. A loop you play for 30 seconds or more is listed under
  **Loops** with that loop's other time. Everything else that plays there, making loops, adjusting
  them, playing the song, is a new kind, **Exploring**, listed by song and counted like any other
  practice, so a day of making loops is a day practised. A quick listen under 30 seconds isn't logged.
- **The plan's promise says *your price*** (ADR 0320). Under the prices, the plan's screen now reads
  *"That's your price for as long as you keep the plan. Nothing you can do today will ever move behind
  a higher one."* It said *the founding price*, which stops being true once the founding window ends.
  Help's *Will the price go up?* now answers for a player who has the plan and one who hasn't yet: the
  price you join at is yours, and the price for new players can change.
- **The founding prices are for the first 30 days on sale, not 90** (ADR 0319). £0.99 a month or
  £4.99 once, then £2.99 or £9.99 for players who join after; founders keep theirs. The window itself
  needs nothing in the app, which reads its prices from the App Store; the App Store description and
  the site say the schedule. The paywall's line about the founding price changes in 1.6.1, the build
  that goes on sale, under an ADR of its own (ADR 0319 D5).
- **A new Triads run opens on triplets** (ADR 0317), not eighths. A triad's three notes now fill a
  beat, so each chord of the key's seven starts on the beat and a progression's bar holds whole triads
  instead of cutting the last one off. *Practice as triads* opens on triplets too. Exercises already
  saved keep the rhythm they were saved with, and Rhythm under Advanced still changes it.

### Fixed
- **A song block's play-along logs the time the song played** (ADR 0324). It logged from **Play
  along** to **Done**, so a routine paused on its song block and left until the next day logged the
  whole time between. Pauses, a call and time away with nothing playing are now left out, as they are
  for Active listening, Improvise and the song player. Runs already in the log are unchanged.
- **A call pauses whatever was playing** (ADR 0323). A call, Siri, an alarm or another app's audio
  stopped Red Moon's sound but left the controls reading as playing: ■ stayed up on the song player,
  Active listening still offered *Stop the loop*, and the Metronome read **Pause** while its practice
  time ran on. Now the song player, the loop trainer, the play-along, the Metronome and exercise runs
  pause (**Resume** carries on where they were), Active listening and Improvise stop their loop, and a
  take playing back pauses. Nothing starts again by itself: press play when you're ready. Headphones
  coming out pauses them too, rather than carrying on out of the speaker.
- **A tab you've just written opens when you tap it in My tabs.** Its row was keyed on an id SwiftData
  changes when it first saves a new tab, so a tap landing as that save happened could do nothing. Rows
  now use the tab's own id, which never changes.
- **Active listening and Improvise no longer log time you weren't listening** (ADR 0321). They logged
  how long their screen was open, and leaving Red Moon doesn't close a screen: a loop stopped in the
  evening, with the app left in the background, logged 755 minutes when it was opened again the next
  morning. They now log the time the loop played, as the Metronome logs the time the click sounded.
  Stopping the loop stops the count, so do a call or another app's audio, and a visit that never
  played the loop logs nothing. A loop playing with the phone locked still counts. The same goes for
  their blocks in a routine. Runs already in the log are unchanged.
- **A save that fails now says so** (ADR 0318). Every save in the app threw its error away, so a change
  that failed to save looked kept and was gone after the next launch. Where you've just asked for
  something to be kept (Save or Done on a note, a goal, a skill, Edit shape, the routine editor, a
  reference; stopping a take; a trim; receiving or restoring), a failed save now says **Couldn’t save**
  and keeps the screen as it was, and **Try again** saves it without writing it twice. Every other save
  logs the failure on the device.
- **A take only says *Take saved* once it is.** It said so even when the save failed.
- **Starting a new session no longer silently doesn't open** when its save fails, and **receiving**
  says *Added* only once it's saved.
- **A restore that can't save adds nothing.** It no longer writes the takes' audio with no saved rows
  to own them (which *Reclaim space* deletes), and says **Couldn’t restore**.

## [1.6] — build 14, cut 2026-11-24

### Added
- **Moon themes** (ADR 0311, 0312). Settings ▸ Appearance has a **Theme** row, and it opens eight
  themes: Blood Moon, Blue, Jade, Corn, Silver, Pink, Harvest and Cold. Each one is a card that draws its
  own *Start* button, waveform and mastery dots in light and in dark, and tapping a card applies it at
  once. A theme sets the colour Practice, the mastery dots and the song player wear. It moves a space's
  colour only where that space would sit beside the theme's colour, and the colours that mean something
  (live green, delete red, the loops, the chords) stay put. Every sheet wears it as well: Name the notes,
  Watch it on the neck, Active listening and the rest. So does Settings (ADR 0316): Red Moon's moon and
  wordmark head it on one line, and its icons take the theme's colour. The Red Moon wordmark and logo and the Home
  Screen icon follow the theme too. Blood Moon is free and stays the default; the other seven come with
  the plan, and a lapsed plan draws Blood Moon again while keeping the choice. *Save to Red Moon* draws in
  the app's theme.
- **App Icon, chosen on its own** (ADR 0314). Under Theme, Settings ▸ Appearance has an **App Icon** row.
  **Matches theme**, the default, changes the Home Screen icon with the theme, as above. Or keep one of
  the eight moons' icons whatever the theme: Blood Moon's icon under Harvest Moon colours, or Pink Moon's
  icon with the app left in Blood Moon. The screen shows the icons themselves, and a tap applies at once.
  Blood Moon's icon is free; the other seven come with the plan, like their themes, and a lapsed plan
  shows Blood Moon's icon again while keeping the choice.
- **Diminished and augmented chords** (ADR 0313 D1). The chord picker's **Triads** have them on all three
  string sets: diminished in its three inversions, and augmented once per set, since every inversion of
  an augmented triad is the same shape. Four-string diminished and augmented grips that slide to any
  root join the last section, now **Sus, 6ths, 9ths, dim & aug**. A progression can hold them too:
  **Chords in the key** ends on **vii°** (F♯dim in G), and **Any chord** offers both, written vii° and
  III+. On a bass drill they play their tenth.
- **Triads on three strings** (ADR 0313 D2 to D6, D10). The Arpeggios exercise has a second shape on a
  guitar drill: under **Generate**, **Box** is the arpeggio it has always played, and **Triads** plays each
  chord as a three-note shape on G-B-e, D-G-B or A-D-G. The chords are the key's own chord (**Just C**),
  the **Key’s seven** with vii° and back to the key's chord, or a **Progression**, built in or one of
  yours, copied in so that changing it later leaves the exercise as it was. A progression's chords hold
  for their bars, a seventh or ninth plays its triad, and a power chord rests. **Stay in frets** keeps
  every chord between two frets you set, shaded on the board, each taking the shape nearest the one
  before; a range that can't hold a chord names it and offers the nearest ranges that hold them all.
  **Up the neck** plays one chord's every shape, climbs the key's seven in one inversion (**Climb in**),
  or plays a progression three times, a position higher each time. A new Triads run opens on C major
  between frets 3 and 7. Over the board, the chord being played is named with its numeral and what comes
  next (*Am · vi, then F · IV*), and its three notes wear its colour, the colour Watch it on the neck gives
  that chord. Only its own root is ringed, and interval labels count from it. A run of one chord names the
  inversion instead. A range you stay in shows whole, up to ten frets, and an open string shows only
  while the nut is on the board. Up the neck, the board moves with the chord rather than each note, so it
  shifts only when the chord changes and always shows the whole chord.
- **Triads, played together** (ADR 0313 D7, D8). **Advanced** has **Play as**: **Broken**, one note at a
  time as before, or **Together**, all three notes lit at once and held for the same time, the way you'd
  strum the changes. When the chord changes, dashed rings show where your fingers just were, on the notes
  that moved. Under the editor's board, a strip lists every chord in order with its numeral, inversion and
  frets (*Dm7 · ii7 · root · 7 6 5 · plays Dm*), says *no shape* or *no triad* for a chord that rests, and
  lights the chord being played in its colour. VoiceOver reads the board a chord at a time.
- **Practice as triads** (ADR 0313 D9). A progression in **My progressions** has a **Practice as
  triads** button on its screen, above **Delete progression**, and in the row's hold menu. It opens a new
  Arpeggios exercise, already named (*Verse changes as triads*), playing the progression as triads on
  G‑B‑e between frets 3 and 7, in the key it was written in. Change anything before **Create**; nothing
  is saved until then. A progression of only power chords has no triad to play, so the button says so.
- **An exercise made in a newer version of Red Moon is left alone** (ADR 0313 D4). This version plays it
  with the click, as before, and **Edit shape** now says it was made in a newer version instead of
  opening an editor on a default shape that **Done** would have saved over it.

### Changed
- **The Toolkit is pink** (ADR 0312 D5), and so is the tile beside it on Home and everything the Toolkit
  tints: its screens, the tuner, the tab writer and the Song map's chord lane. Its indigo sat so close to
  the Metronome's purple that the two read as one colour. A printed tab keeps its colours.

### Fixed
- **A loop that repeats keeps time with the song** (ADR 0315). Set a loop to repeat to the end of its
  section or the song, and its passes used to step by the loop's length as you drew it. A loop is almost
  never exactly a whole number of bars, so each pass landed a little early or late, and the chords slid off
  the record as the song went on: on one cover, a beat out by the solo. When the song has bars, each pass
  is now a whole number of bars, as a copy's already is, and every chord keeps its place in the bar to the
  last pass: on the map's band and its count, in the Tab view, and in what Watch lights. The loop itself
  plays what you drew, as before.
- **A long run on the fretboard no longer makes its screen stutter.** The board worked out which frets to
  show about a hundred times every frame it drew, once for each fret line, number and dot, and each time it
  read every note of the run. A Triads progression up the neck, played together, took over ten times a
  frame's budget, so the sheet around it lagged as it scrolled. It now works the frets out once a frame,
  and the Triads editor works its shapes out only when you change the run, not each time the chord changes.

## [1.5] — build 13, cut 2026-11-22

### Added

- **Watch a section in one tap, and Pick in the map's toolbar** (ADR 0310 D1, D2). A section's name on the
  song map has an eye beside its bars once something in it is placed on the neck: one tap opens **Watch it on
  the neck** for that section. **Pick** at the top of the map starts picking with nothing picked, so a run like
  *Chunk 4 and Chunk 5* is two taps away. Both were only in hold menus before.
- **Shift a copy by a beat, or remove it** (ADR 0310 D4, D5). A copy the map made has **Shift a beat earlier**,
  **Shift a beat later** (when the song has bars, with an Undo) and **Remove copy** (asked first) in its hold
  menu, for as long as it's just as the map made it. Once you count, name or practise it, or put it in a
  routine, it's yours, and deleting it stays on the waveform.
- **Another key, in Active listening** (ADR 0305, slice 1; 1.5, item 1a). Beside the tempo, − and + under
  *key* move the loop a semitone at a time, six either way, so a lick can be practised in all twelve keys
  without changing its speed. The line under them says the key you're hearing (*B♭ minor · 3 up*), with
  *Original key* to go back. It starts at the recording's key every visit and is never saved. While it's
  moved, the saved piece's names are hidden, because they're the answer, and *Name the notes* names the
  same taps in the key you're hearing without keeping the names.
- **A song raised or lowered to meet your tuning** (ADR 0305, slice 2; 1.5, item 1b). Edit song has a
  **Pitch** section under the key: raise a record tuned a half step down by 1 and play along in Standard
  without retuning. It goes six semitones either way, says the key it lands in (*Up 1 semitone · F♯ minor →
  G minor*), and is heard everywhere the song plays, routines and Active listening included. The song
  player shows it with the song's facts, *+1 semitone*, which opens Edit song. It's free. A piece named on
  a raised song is shown as you hear it and kept against the record, so *Standard* at +1 is kept as *Half
  step down*. Frets named before the song was moved are offered a move on their own strings, and a note
  that would fall off the neck is left for you to name.
- **Watch what you pick, on the neck** (ADRs 0289 and 0308, slice 1; 1.5, item 3a). On the song map, hold a
  piece and choose **Pick pieces…**, or tap a section's name to pick all of it, then **Watch** on the bar.
  The song plays from the start of the first piece picked to the end of the last, repeats included, and goes
  round until you stop it. Only what's picked lights: a piece in between that isn't picked plays and stays
  dark, and the bar, the sheet and the neck say so. The sheet is headed by what you picked (*Verse 2 and
  Solo*, *Solo 4 and Solo 5*), says the bars and when they start (*Bars 39–42 · starts at 1:54*), plays
  **from bar 39**, and counts the bars as it goes. Holding a section's name offers **Watch it on the neck**
  for that section and **Pick this section**. Built in 1.4 as *Watch the section* and held back by ADR
  0291; the map's eye that played the whole song from 0:00 is gone, since the whole song is every section
  picked.
- **Notes in their chord's colour** (ADR 0308, slice 2; 1.5, item 3b). In *Watch it on the neck* from the
  song map, each note takes the colour of the chord the song is on when it's played, read from the song's
  chords lane: blue where the song rests (I, VI, III), amber moving away (IV, II), rose wanting to go home
  (V, VII), silver outside the key. Over the neck, the chord's name and Roman numeral from the song's key,
  and what comes next (*Am · i*, *then G · VII*). A numeral outlined is a chord on a note of the key that
  isn't the key's own, with the key's own beside it. A chord named by ear colours notes as a placed one
  does. With no key set, chords show their names alone, and **Set the key** opens Edit song. A song raised
  or lowered keeps its numerals and colours.

### Changed

- **Picking on the song map starts from *Pick pieces…*** (ADR 0308 D1, D8). It was *Put it together…*. The
  bar along the bottom now offers **Watch** and **Put it together** side by side, says what's picked and the
  bars it covers, and says why only when the picks can't be put together.
- **A take is numbered where it was recorded** (ADR 0307; 1.5, item 5). A take you haven't named reads
  *Take 3*, counted on its loop (every mode together) or exercise, at the metronome, or on the Journal's
  ＋, with what it was recorded on still on the line beside it. A loop's Takes sheet shows the number
  where it showed the date, and the date moves to the line beneath. The hold menu reads *Rename* on every
  take; saving the name empty brings the number back. The takes already on the phone are numbered once,
  in the order they were recorded. An exported take is named *Slow Bend · Chorus · Take 3 · 1 Oct
  2026*, and Journal search finds *take 3*.
- **A song's exercises sit behind a row** (ADR 0309 D3). Song details listed every drill linked to the
  song, a list that only grows. **Practise** now reads *Map the song*, **Exercises** with how many are
  linked (*4 linked*), and *Build a routine for this song*. **Exercises** opens the list, where a drill
  still opens its run screen, a swipe still unlinks it, and **Link exercises** adds more.
- **Works on, when you make a drill** (ADR 0309 D4). Making a Basic or *Your own practice* drill, the two
  kinds with no skills of their own, you can say what it works on under the songs, as you could only from
  its ⓘ once it was made, your own skills included. The section names the goals those skills serve, since
  a goal on a skill is what brings a drill into a session. *Your own practice* also names dialling in your
  pedals and building loops on a looper among the practice it's for.
- **A jump between notes is a small arrow** (ADR 0309 D1). On a walking board, in the exercise editors and
  the run screen, the move from one note to the next was a faint line from dot to dot. It didn't say which
  way the hand went, so a run coming back down looked the same as one going up. It's a small arrowhead in
  the gap now, pointing the way you moved, and it's left off where two notes are too close for it. Slides
  and hammer-ons keep their own marks. **Display** has a new switch, **Arrows between notes**, on to start.
- **Home's *This week* strip reads only the week** (1.5, item 2a). It used to fetch every practice run and
  every note to count seven days, so it slowed as history grew. On a copy of the phone's store it now
  costs about 32 ms at today's 437 runs (60 ms before) and stays flat at four times that history (135 ms
  before). The numbers it shows are the same.
- **Privacy Policy opens Red Moon's own policy.** In Settings ▸ Help & About and on the paywall, it opened
  Red Moon's section of Deco Operations' privacy page. It opens Red Moon's own policy now, at
  *redmoonpracticestudio.co.uk/privacy*, the page the App Store links to. 1.4 and 1.4.1 keep the old link,
  which still leads to it.

### Fixed

- **Remove copy keeps a copy it can't check.** On the song map, *Remove copy* first looks for a routine or
  a practice run that uses the copy. If that look failed, it found nothing and removed the copy anyway. It
  keeps the copy now. A failed look also stops Undo being offered after *Put it together*, which would
  otherwise take back loops a routine may use.
- **A copied piece lands on the same beats** (ADR 0310 D3). Copying chords to a section that started
  somewhere else in its bar than the loop they came from moved every chord by the same amount: on *Solo start*,
  half a bar. With bars, a copy now keeps each tap's place in the bar, starting at the first bar the piece fits
  in. Copies made before this keep their taps where they are.
- **The Scales and Arpeggios editors no longer stutter when Advanced opens** (1.5, item 2d). Each was
  one tall row holding the board, which redraws every frame, so opening or closing Advanced resized
  the whole thing while it moved. Advanced now adds its settings beneath it as rows of their own, as
  Movement does on the Warm-up, Picking and Legato editors (ADR 0293). What's in Advanced and how it
  reads don't change.
- **A linked drill or song opens from anywhere on its row.** On a song's list of exercises and an
  exercise's list of songs, a tap in the gap between the name and the chevron did nothing; only the words
  answered. The whole row does now. Found when the new Exercises screen's UI test tapped a row's middle.
- **The exercise editors' settings sit closer together** (ADR 0309 D2). Once each setting became a row of
  its own, the Scales and Arpeggios editors put about 64 points between one setting and the next, and the
  Warm-up, Picking and Legato editors were as loose. It's about 52 now, the closest iOS 26 lists allow a
  row, which is about where Scales sat before. Earlier iOS versions are unchanged.
- **Edit song's key picker no longer wraps *D♯* and *G♯*** (ADR 0305 D8). Their chips broke onto two lines
  and grew into circles while *C♯* and *F♯* fit. Every root is one line now, and at the largest text sizes
  the grid drops to four columns, then three, rather than wrap.
- **A tuning with sharps no longer breaks the neck's string names.** In *Name the notes*, *Half step
  down*'s strings read *d* over *♯* in the narrow column beside the neck. They're one line now.
- **A bent note's number no longer covers its bend** (1.5, item 2c). In *Name the notes* and the tab
  writer, once you move past a note it shows its number at its top right, which is where a bend's arc
  starts. The number hid the start of a bend, and on a bend let back down it hid the arrowhead saying the
  pitch came back. The arc now starts just clear of the number, as a release already did. Vibrato over
  an unbent note ran into the number too, and now sits to its left.
- **A bass tenth shows its tenth** (1.5, item 2b). Chord diagrams drew a four-fret box, and a bass
  tenth reaches seven frets, so the major 10th, the minor 10th and the *root · ♭7 · 10* shell showed
  only their root wherever a diagram draws: the picker's chip, the editor's row and the live run. The
  box now stretches to fit the shape, up to seven frets. Guitar diagrams don't change.

## [1.4.1] — build 11, cut 2026-11-16

### Added

- **Higher, same or lower** (ADR 0301). In *Name the notes*, on *Fret & string*, a new row over the neck
  lets you say which way a note went from the one before: **Higher**, **Same** or **Lower**. The neck
  then dims every spot the note can't be, so a *Same* leaves only the few places that pitch is played.
  Dimmed spots still take a tap, and placing the note takes the arrow off. You can go through a pass
  saying only the directions first. Each arrow waits on its note in the strip and starts dimming as
  soon as the note before it is placed. The arrows aren't saved.

- **Hear up to the note** (ADR 0300). In *Name the notes*, the menu at the top right of the strip
  (*Hear 3 notes*) has a new last choice, **Up to the note**. Tapping a note then plays every note of
  the pass before it and stops on it, so the note you're naming is still the last thing you hear. The
  play button stops a long one, and tapping another note cuts it off.

- **Prepare a set** (ADR 0299). A long-term goal can now hold several songs: a set you're getting ready
  to play for people. Start one from *Prepare a set* in Long-term goals, name it, and tick its songs.
  There's no running order and no date. A session built from it takes its songs in turn, the one you've
  left longest first. In the Practice log's *By goal*, a set shows the time on all its songs and opens
  onto them, with any you haven't played yet at 0 minutes. Mark it met after the gig, or keep it open
  and change its songs for the next one.
- **What you played, by goal** (ADR 0298). Once you have a long-term goal, the Practice log's *What
  you played* switch gains **By goal**: each goal with the time that went toward it that week or
  month, and **Free play** for everything no goal names. Tap a goal to see the kinds of work its time
  went on, and Free play to see the songs it went on instead. A goal you practised nothing toward
  still shows, at 0 minutes, so you can see the gap and change your goals if they no longer fit. A
  loop counts toward a goal only when it was played the way the goal uses it.
- **Song goals are named for their song.** A goal started from *Play a specific song* now reads
  *Play Sunday Morning* everywhere it appears, so two song goals can be told apart. A name you type
  yourself is kept.
- **What you played, by song** (ADR 0295). The Practice log's *What you played* has a switch, **By
  kind** and **By song**. By song, each song shows the time spent on it that week or month, and opens
  onto how that time was spent: ear training, improvising, loops, play-alongs, and exercises linked
  to that song. A song that is the target of a long-term goal says so underneath. The list still opens
  by kind, and remembers which you chose.
- **A bend held, then let down on a note of its own.** When the note before is bent, **Into it** offers
  a fifth choice, **Release**: the bend comes back down on this note, without picking again. Choosing
  it puts the note where the bend was. The tab writes the two as one bend and release (*10b11r10*), the
  glow holds the bend and comes down on the second note, and the neck draws it coming down, marked
  *r*. Until now a bend could only be one note, so a release you heard as a note of its own had to be
  taken out. Write a tab gets it too. A build from before this reads the second note as picked again
  (ADR 0296).
- **Help for naming bends, slides and hammer-ons.** Help & FAQs has a new group, **Naming notes &
  tabs**, with three answers: when to tap a hammer-on, slide or bend once and when twice, what to do
  with a bend and its release tapped as two notes, and what each letter in the tab means. The Glossary gains *Bend and release*, *Pre-bend*, *Grace note*, *Muted note*,
  *Double-stop* and four picking styles (economy, hybrid, sweep, tremolo), and *Bend* and *Slide* now
  say which one stays on its fret.

### Changed

- **Train your ear is now Active listening** (ADR 0302). The mode on a loop where you hum it back,
  count the notes and name them is renamed, because what you do there is listen on purpose; it never
  grades. Routines and the Practice log say *Active listening* too, and the short label under a loop
  and on the 👂 Journal chip is *Listen*. The Goals template *Train your ear* keeps its name, and so
  does the *Ear Training* exercise category.

- **Segmented controls are in Futura**, like the rest of the app's text. Every switch of this kind,
  such as *By kind · By song · By goal* and *Build from*, had been drawn in the system font.

- **A take keeps recording when the screen goes to sleep** (ADR 0304). Since 1.4, leaving Red Moon
  ended a take, and the screen locking itself counted as leaving, so a long take was cut off part way.
  Now a take carries on when the phone locks or you switch apps, with the phone's recording indicator
  lit, until you stop it. A call, Siri or an alarm still ends it and saves what you played.

### Fixed

- **Everything Red Moon plays can be paused from the lock screen** (ADR 0303). A loop run, a routine's
  loop and song blocks, Active listening, Improvise, *Watch it on the neck* and a take all kept playing
  when you left the app, with no control on the lock screen, in Control Center or in the Dynamic Island.
  Now each one shows there with a play/pause, as the song player and the metronome already did. On a
  loop that plays until you stop it, pause stops it and play starts it again. A routine moving from one
  block to the next keeps the new block on the lock screen.
- **The lock screen shows the red moon.** The square beside what's playing, in Control Center and the
  Dynamic Island too, was still the old blue crescent. It is now the app icon's own art.

### Changed — build and CI

- **A pull request runs a UI smoke, and `main` runs the whole UI suite once** (ADR 0294). The UI
  suite had grown to 64 tests and 39 minutes, and every merge ran it twice: once on the PR and once
  more on the same tree on `main`. A PR now runs `PocketSmoke`, 13 UI tests, as `UI smoke`; the push
  to `main` runs the whole suite as `UI tests`, and no longer repeats the required job. The release
  rule is unchanged: no release build until main's UI job is green. `gh workflow run CI --ref
  <branch>` runs the whole suite on a branch.

### Held back — built, not shipped

> **Do not move these into a released version's section.** The Red Moon Oracle is finished as a
> mechanism and unfinished as a voice: the reading it draws passes every guard and still reads like
> an engineer describing a data structure, so **ADR 0211** closed its door on Home rather than ship
> prose that was rejected on sight. The code, the guards and their nine test files all stay in the
> tree; nothing in the app reaches the screen. These two entries stay here until the register lands
> — release notes describing a screen nobody can open are the same mistake as a *Coming soon* tile,
> made in prose. `docs/backlog.md` holds what reopens it.

- **The Red Moon Oracle reads your week back to you.** A new **Learn** section on the home screen —
  the Oracle, with the Toolkit moving in beside it — leads to a weekly **reading**: what you
  practised, how long for, on which days, the tempos you played things at and the rhythm they were
  measured in, and the goals you still have written down. It hands you back the longest thing you
  wrote that week, in your own words, set apart so you can see which sentences are yours.
  **It cannot grade you, and that is enforced rather than promised.** It never says you were
  consistent, behind, on track, stalled or faster than before; a reading containing anything of the
  kind is thrown away in full and the plain one shown instead. It never suggests a tempo and never
  suggests you practise more. If something you wrote mentions pain or strain, it says so and stops
  suggesting things to play. **One reading a week**, because a week's reflection needs a week of
  material — and the screen always tells you the date the next one opens, never just that you have
  to wait. The one you have stays readable all week.
  In this release the reading is **written entirely on your phone, from your own practice log.
  Nothing is sent anywhere** — there is no address in the app for it to be sent to.
- **The Oracle's weekly reading reflects the shape of your week, not how much of it there was.**
  It used to open on totals — *"2 hours 10 min of practice, over 4 days and 5 sittings"*. It now
  opens on what you actually worked on, and goes on to what is harder to see anywhere else: the
  order you took things in inside one sitting, including when you came back to something later;
  what a loop's span did and how many times you played it at that width; and when a drill's tempo
  went down and stayed there.

  The totals have not gone anywhere — the Practice log still counts your minutes, days and
  sittings. They are simply no longer the first thing the Oracle says about your week. Time spent
  is the weakest thing the app knows about your practice, and a total has a denominator the reader
  supplies for themselves.

  The reading is still written on your device, still weekly, and still never grades you.

### Changed

- **Swapping a chord starts from the chord you have** (ADR 0297). Tapping a chord's name in a chord
  drill used to open the picker from scratch, so you found the shape again and chose its root again. It
  now opens on that chord's root, with its shape marked and scrolled into view. A new **Root** row over
  the chords picks the root: with one chosen, every movable shape shows the actual chord it makes there
  (*Cm7*, at its real fret) and one tap puts it in, and My chords and Open shapes show only chords of
  that root. So another shape at the same root is one tap, and the same shape somewhere else is two:
  the root, then the marked shape. **Any** shows everything, as before, and *Add chord* opens on it.
  *Use a progression*'s swaps work the same way, on bass as well as guitar.
- **Red Moon is red now.** The app icon, the logo in Settings and the name at the top of Home are the
  blood moon, and Practice wears its terracotta: *Start today's session*, the Practice tile, the run
  screens' buttons, the progress dots. So does the song player: the waveform, the speed slider and its
  buttons, and the tempo sheet. The song library takes the teal Practice had, so the two still never
  look alike. The Metronome, Journal and Toolkit keep their colours. In light mode the red is a shade
  deeper than the logo's, so small text in it is as easy to read as the teal was (ADR 0292).
- **The Warm-up, Picking and Legato editors are easier to set.** **Up and back** now opens **Movement**,
  with **Coming back** directly under it, so the switch and the choice it reveals are together.
  **Rhythm** is a row of its own; **Advanced**, which held only it, is gone. Opening Movement adds its
  settings beneath it rather than resizing the whole editor. The values down the right (*Off*,
  *Eighths*, a fret number) are as large as the labels beside them and in the app's own type, and
  Movement's collapsed row says how the run travels: *Up and back*, *One way*, *diag +1*. The finger
  pattern's reverse and delete buttons are in the same colour as the other buttons on the editor, and
  the second caption that repeated the first is gone. The Scales and Arpeggios editors get the larger
  values too (ADR 0293).

## [1.4] — build 10, cut 2026-11-04, for the resubmission on 2026-11-08

### Added

- **Importing several songs shows each one.** Pick more than one file and a sheet lists them all as
  they're read: waiting, reading, added, or skipped, with why (*There's no audio in it*, or *A
  copy-protected file can't be imported*). Tap a song that was added to open it straight away. One
  file still opens on its waveform as soon as it's read (ADR 0290).

- **Bend releases and pre-bends on the neck.** In Name the notes and Write a tab, a bent note now has
  two more switches under **Bend**: **Pre-bend**, for a string pushed up before you pick it, and
  **Release**, for a bend let back down before the next note. Together they make the four shapes, and
  the tab writes them the usual way: *7b9*, *7b9r7*, *7pb9*, *7pb9r7*. A note is named by where it
  lands, so a bend and release reads as the fret you came back to, and a pre-bend as the note it was
  bent to. On the neck the bend's arrow points the way the pitch moves, and when the strip plays, the
  glow goes up and back for a release and lights where a pre-bend is heard (ADR 0288).

- **Record yourself at the metronome.** The record button now sits beside **Start** on the metronome,
  as it does on an exercise. Arm it, and the take begins when the click does, from **Start** or from
  **Start ramp**. It carries on through Pause and ends at **■**, when you leave the screen, or when you
  leave the app (the click keeps playing on the lock screen, as before). Through the speaker the click
  is in the take, which is what you want for checking your timing; through headphones it's just your
  playing. Each take remembers the click it was played to (*96 BPM · 4/4*), shows up in the Journal
  under **Metronome**, and is listed under Start: *3 takes on the metronome*. Free, like every take.
  (ADR 0287)
- **See everything on one exercise or loop, from the Journal** (ADR 0286). Each row in the Journal is
  one moment, and nothing used to say the same exercise or loop had more. Now its caption line ends with
  a count, *6 entries*, and tapping it, or **Show all** in the row's hold menu, opens that exercise or
  loop on a screen of its own: its notes, takes and saved piece together, by day, under a header that
  shows where its first note and its latest one had the tempo (*80 → 96 BPM since 12 Oct*). **Open**
  goes to the exercise or loop itself, and Back returns you to the same place in the Journal.
- **Group your references by site, or by where they're used.** **⋯** in References now offers three
  layouts. **Newest** is the list as it was. **Site** puts every reference under the site it's from, A
  to Z, then pictures, PDFs and text files under their own headings. One kept for later sits with the
  rest of its site and says *Not filed yet*. **Where it's used** shows **Not filed**, then exercises,
  routines, songs and loops. Each heading folds, and the library remembers the layout you picked.
  `m.youtube.com` and YouTube's short `youtu.be` links now read as `youtube.com` everywhere a
  reference shows its site. (ADR 0275)
- **Share audio into Red Moon from another app.** In Voice Memos, Files or anywhere else that shares an
  audio file, tap **Share** and pick **Red Moon**: the recording arrives as a song, copied in and titled
  by its file name, and opens ready to practise. If you're on another screen, it doesn't move you: it
  goes into your songs, and the message that says so has **Open** to play it there and then. (ADR 0273)
- **Jump back in can carry a loop.** Home's card now offers the loop you last practised on its own,
  and reopens it in the mode you left it in: **Practice**, **Train your ear** or **Improvise**. Its
  second line names the song and the mode. Hold the card, or go to **Settings ▸ Practice ▸ Jump back
  in**, to pin it to **Loop**. Loops you play inside a routine don't count, so a routine stays on the
  card after you run it. (ADR 0267)
- **References, in the Toolkit** (ADR 0264). Every lesson, tab page, picture and file you keep, wherever
  it's filed, in one list with a search: **Not filed** first, then **Everything**, newest first. A link
  used on two drills is one row, and says where it's used in each place's colour. **＋** keeps a link,
  a photo or a file for later, so a lesson found today no longer needs its drill made first. Tap one
  to open it, read what you took from it, see every place it's used with that place's note, or delete
  it for good, which asks first and names every place it comes off. The Toolkit row says how many are
  waiting to be filed. Free, like the rest of the Toolkit.
  A reference waiting to be filed offers **Start an exercise from this**: New exercise opens, and the
  drill it makes already has the link (or the picture, or the PDF) attached, with your note. **Attach
  to…** files it on an exercise, routine, song or loop instead, picked from the places you practised
  most recently, from everything, or by search. Once it's filed, **Also attach to…** puts the same link
  or file in one more place with a fresh note; a file in two places is still stored once. Without
  the plan you can file onto songs and loops; if you've had the plan before, exercises and routines
  are there too, with a lock, and open again with the plan.
- **Save to Red Moon, from any app's share sheet** (ADR 0264 D8). In YouTube, your browser, Photos or
  Files, tap Share and choose Red Moon. Name it, write what you took from it, and pick where it goes:
  **Keep for later** to start with, or a recent drill, song, loop or routine, or any of them by
  search. **Save** closes and you stay where you were; the reference is in Red Moon the next time
  you open it. It takes one link, picture, PDF or text file at a time, and shared text with a link in
  it. Red Moon only appears in the share sheet for those. Nothing is fetched from the link. If the
  place you picked is gone or full by the time Red Moon opens, the reference waits in *Not filed*
  instead of being lost.
- **Name the notes can name a muted note** (ADR 0262). A dead note, struck with no pitch, like the
  chuck in a strummed part or the scratch between funk stabs, used to stay a `?` and count as left
  to name. On Fret & string, each string now has a ✕ beside its letter. Tap it and the note is
  muted on that string, and the sheet moves on as it does for a fret. With Chords on, ✕s go into
  the chord, so a chuck across several strings, or a chord strummed through a muted string, is the
  same taps. On By ear, **Muted** under the note names is for a click you heard but can't place.
  The tab writes a muted note *x*, and the line of names ✕. A muted note counts as named, and a
  strummed part of chords and chucks still counts in chords. My tabs has the ✕ too, and Watch it on
  the neck lights it. A piece with muted notes, opened on an older build, shows those notes unnamed.
- **Red Moon has one plan: £0.99 a month, or £4.99 once** (ADR 0256, 0277, 0280), and the monthly starts with a
  free week the first time you take it. Your songs are free for good:
  import them, play them, slow them down and keep your loops and markers. The Metronome, the
  Journal and Practice log, and everything in the Toolkit (My chords, My progressions, My tabs,
  References, the Tuner, the Glossary and Help & FAQs) are free too (ADR 0263). The plan is for practising: drills,
  routines, Today's session, the loop trainer, Train your ear, Improvise and Watch it on the neck. A
  door behind the plan wears a small lock; tap it
  and the screen explains what the plan is, then opens where you were going once you've paid. Today's
  price is the **founding price**, and it's yours for as long as you keep the plan: if the price ever
  goes up, it goes up for people who join later, not for you (ADR 0274). The founding price is for
  Red Moon's first 90 days on sale; after that, new players pay £2.99 a month or £9.99 once
  (ADR 0280). Nothing you can do today
  will ever move behind a higher one. If you
  stop paying nothing is deleted, and Settings ▸ Your data always exports everything. Settings
  gains **Your plan**, which says the day your free week ends and what comes after it. While the
  free week is set to renew, Home's top row counts it down (*Your free week ends in 3 days*) and
  opens your subscriptions in one tap. After
  paying once while the monthly still renews, **Cancel your monthly plan** takes you to Apple's
  subscriptions. Help & FAQs has a new *Your plan* section. The plan is for the Apple Account that
  buys it: neither way to pay is shared through Family Sharing (ADR 0259).
- **Watch it on the neck.** Once you've named a lick on the neck in Name the notes, watch it play
  back there while the loop's own recording plays. Every spot the lick uses is drawn on the neck, and
  the note being heard lights up and glows the way you played it, with the notes in order underneath
  and the one being heard ringed. The neck moves only when the note leaves the frets in view. Slow it
  down with − and +, and the screen stays awake so you can play along. Find it in the loop's edit sheet,
  holding a loop in Practice ▸ Loops, on the song map's tab sheet, under *Saved on this loop* in Train
  your ear, and on the piece in the Journal. It shows once a note is on the neck and the song's audio
  plays on this phone. Only the recording sounds: Red Moon never plays your answers back. (ADR 0254)
- **The first-run questions start with what you play.** Guitar, Bass, Piano or keys, Singing,
  Producing, Drums, Ukulele, Violin or Something else. The next question asks where you are with it,
  in its own words: a singer is asked whether they *know a few songs*, not a few chords. Guitar and
  bass start with the seven drills and Morning Routine as before. Anything else starts with an empty
  Practice library and no goals question, because you came for the looping, the slowing down and the
  metronome. Practice fills up from the loops you save. You can change your answer in
  **Settings ▸ You**, where *Instrument* is now *You play*. (ADR 0248)
- **The first song's guide points at Loop, and then at where to change the loop.** On any song, not
  just *Binta*, the Loop button is ringed while the guide asks you to tap it. Once you've saved the
  loop and closed *That's your first loop*, its row is ringed: hold it to change its name, its range or
  how you practise it. (ADR 0249)
- **A song's "Where you learned it" suggests the artist's pages.** The note under the section now
  names the artist's Instagram or YouTube alongside lessons and tab pages.

- **The first-run questions ask what you're working toward.** After *What's the dream?* comes a list of
  goals, with the ones closest to your answer at the top. Pick up to three, most important first, and
  they become your long-term goals, so Today's session builds from them from the first day. You can
  change them any time in **Practice ▸ Long-term goals**. If you answered *Just unwind*, the question
  is skipped. (ADR 0246)
- **A new install comes with a strumming drill.** *Strumming — Down-Up Eighths* joins the starter
  exercises, so *Tighten your timing* is one of the goals you can pick on the first run. (ADR 0247)
- **The song player points out the holds it hides, one at a time.** Six of its controls do something
  when you hold them that nothing on screen tells you: a loop's row, the metronome, the BPM, a
  marker's row, a panel's name and the song's name. Each now has a tip: a ring round the control and
  a line beside it saying what holding it does. You'll see at most one each time you open the app
  (coming back after half an hour or more away counts), only while the song is paused, and never
  alongside the first-song guide: they start the next time you open the app. Using the
  hold, or closing its tip, puts that tip away for good, and a hold you find on your own is never
  pointed out. **Settings ▸ Song player** has **Show hold tips** to turn them off, and **Show the
  tips again** to bring them all back (ADR 0244).
- **Time with the metronome counts as practice.** Stop the click on the Metronome screen, or leave
  it, and the time the click sounded goes into the Practice log as **Metronome** — in the minutes,
  the days, the month grid, *What you played* and Home's *This week* strip. Paused time is left out,
  and a sitting under 30 seconds isn't logged: hearing what a tempo sounds like isn't a practice
  session. Time from before this release wasn't recorded, so it can't be added back. (ADR 0242)
- **Look back through the Practice log.** *This week* and *This month* still open on now, and now page
  back through every week and month since you started: swipe a chart sideways, or use the ‹ › beside
  its title. Once you have gone back, **This week** or **This month** in the header brings you to now.
- **See what you played.** Under each week and month, **What you played** lists the time by kind
  (exercises, loops, ear training, improvising, play-alongs). Tap a kind to open it and see the
  exercise, loop or song itself, with each loop's song underneath. Tap a day on the chart or the grid
  to narrow the list to that day. From this release a run also remembers its song and its name, so a
  play-along is listed by its song and a deleted exercise keeps the name it had. Play-alongs from
  before then are listed together as *Song not recorded*.
- **Leave a line on a snag from the song player.** Hold a row in the **Snags** panel to write yourself a
  line about that spot, *what's stopping you here?*, for when you come back. It saves to the Journal of
  the loop you were running when you marked it, and shows under the row. It's the same line *Name the
  notes* shows under its strip, so one written in either place shows in both. Removing the snag keeps
  the line in the Journal.
- **Red Moon asks, once, whether you'd rate it.** After you have practised on several separate
  occasions, the App Store's rating prompt appears when you next come back to the home screen —
  never in the middle of playing, and never on the screen at the end of a session, which is for
  your own notes. It asks about the app, not about you: it is not triggered by how often you
  practise, how long it has been, or anything else about how you are doing. If you would rather
  rate it on your own schedule, or say something after that one time has passed, there is now a
  **Rate Red Moon** row in *Settings ▸ Help & About*.
- **Export a take.** Hold a take in the Journal or in a loop's Takes list, or open its **⋯** menu, and
  **Export take…** hands the recording to the share sheet: into a DAW, to your teacher, or into Files.
  It goes as the file it is, named for what it was recorded against and the day, like
  *Slow Bend · Chorus · 1 Oct 2026.m4a*.
- **Export a song's audio.** **Song details** ▸ **Audio file** ▸ **Export audio file only…** sends the file
  the song plays, as you imported it, for a DAW or another device. Your loops, markers and pieces stay
  in Red Moon.
- **Send a song to another Red Moon.** **Song details** ▸ **Audio file** ▸ **Send this song…** sends the song
  with its loops, markers and tempo grid as one *Red Moon practice pack*, signed with your artist name.
  Your pieces, mastery and practice history stay with you. Tap a pack you're sent and **Add this song?**
  shows what's in it before it lands. It always arrives as a new song; if you already have one with that
  title, it's named for the sender, like *Low Road - Tomisin copy*.
- **Send a routine with its songs.** On a routine that plays your songs or loops, the share button now
  opens **Send this routine**, with an **Include the songs** switch (on to start with) that says how much
  the songs add. With it on, each song goes with all its loops and markers, and the blocks play it at the
  other end; with it off, those blocks arrive named, as before. **Add this routine?** lists the songs
  coming with it and who sent it. Takes, pieces and practice history never go.
- **Export a tab as text or a PDF.** A tab you wrote in **My tabs**, and a song's tab in **Map the
  song**, now have a share button with **Plain text** and **PDF**: the tab as it reads on screen, headed
  with its title (and a song's artist), each section under its name.
- **Write a tab.** A sixth Toolkit row, **My tabs**, keeps tabs you write yourself, one note at a time on
  the neck: the same neck as *Name the notes*, in the Toolkit's indigo. Tap the neck and the note goes in
  at the **+**, which moves on; bends, vibrato, hammer-ons, pull-offs and slides go on the note you just
  placed, and **Chords** puts a double-stop or a chord on one note. Tap a note to change it, put one in
  before it, or take it out, and ↶ ↷ undo anything. **Bar line** and **Section** (*Intro*, *Verse*,
  *Chorus* or your own name) lay it out, and it's drawn a section at a time, under its heading, with its
  bar lines. Nothing plays, and it saves as you go. A tab opens to be read, with **Edit**; hold or swipe
  one in the list to rename or delete it. Written tabs aren't in the Journal, and they travel in the
  whole-library export and restore.
- **A Home tile that's yours.** The empty space beside **Toolkit** on Home is now a tile that opens a
  Toolkit tool: **My tabs** until you change it. Hold it and pick another, or choose in **Settings ▸
  Practice ▸ Beside Toolkit**; it takes that tool's name and glyph. *Hold to change* sits under its name
  until you've changed it once.
- **Versions of a piece.** Saving a new count over a loop's piece no longer replaces it: the old one is
  kept as an earlier version, and *Replace the saved piece?* is gone. **Versions**, under *Saved on this
  loop* in Train your ear and on a loop's tab in Map the song, lists them with the one in use first.
  **Use this version** swaps one back in, keeping the one it replaces, and **Delete** removes an earlier
  one. The map, its tab and the Journal's Pieces show the version in use.
- **Map the song.** A new row in **Song details** lays the song out, left to right, with every loop
  you've made on it sitting where it plays: chords on one lane, notes on the lane under them, and a
  second lane when two overlap. Each loop shows what it holds, the notes you've counted as dots and
  the names you've given them as a line, so the song fills in as you work pieces out. Tap one to see
  its tab; hold it to go straight to *Train your ear*, *Practice* or *Improvise*. Rows are bars when
  the song has a tempo and a 1, and seconds when it doesn't; **Bars** switches them, along with the
  waveform's **Grid**. Split the song into sections by switching on **Starts a section** on a marker;
  other markers stay as pins. **Pieces | Tab** turns the same map into the song's tab, drawn from your
  pieces: chord symbols where you tapped them, tab where you placed notes on the neck, names where you
  named them by ear, and a slash for a tap you haven't named. Tap a row of the tab to go to the pieces
  that drew it; there's nothing to edit in the tab itself. Without a tempo, the tab says so once and
  takes you to the waveform to set one. Nothing is scored and nothing is counted up: the map shows
  your pieces, never a percentage (ADR 0232).
  A song with markers and no sections is offered, once, **Use your markers as sections?**, with the
  markers named like a song's parts already ticked. A marker that starts a section can be **Same as**
  an earlier one, so *Verse 2* reads *as Verse 1*, and the Tab view writes Verse 1's chords and notes
  out under it, bar for bar, so a second chorus reads where it plays. Hold a loop for
  **Repeats to the end of the section**: one progression worked out once is drawn repeating to the end
  of its section, marked with how many times it plays, and written out in the tab on every pass, so its
  chords read in every bar they play in. Tap **+** in an empty stretch of a lane to make a loop that
  fills it exactly.
  A repeat can also run on **Through** a later section or **To the end of the song**, from the hold
  menu's **Repeats**. **Copy to…**, on a counted piece's hold menu and its tab, writes the piece across
  the sections you tick, or a run of bars you choose, each as a loop of its own that you can then change;
  **+** in a gap can start from a copy of a piece you've counted on that lane. Whatever the map makes,
  **Undo** takes back straight away. The map never deletes a loop: that stays on the waveform. The marker
  sheet now says in plainer words what **Same as** is for.
  **Put it together…**, on a piece's hold menu, makes a routine from pieces you pick on the map. Chords
  that follow one another, or notes that do, are practised in a row: each on its own, then joined to the
  ones before it. A line with chords under the whole of it is practised on its own, then played over the
  chords as a backing. It asks how fast you can play any piece with no command tempo yet, and how fast
  the backing should play, starting it with the line, then opens the routine for you to look over before
  you save it. Of two loops that start together, the shorter now sits on the
  first lane, so the pieces stay above the loop that joins them.
  The Journal's **Pieces** now lists your pieces by song instead of by day, in the order they play,
  under a heading for each song with **Map the song** beside it, so you can reach any song's map from
  the Journal. The song you changed most recently is at the top, and each piece says the day it last
  changed. **All** still shows each piece on its day.

- **Count the notes, then name them.** *Train your ear* has a new section for working a lick out by
  ear. Slow the loop down and tap the pad once for every note you hear; each time round the loop gets
  its own row of dots, so you can see when your passes agree. **Name the notes** lays one pass out as
  a strip of numbered notes: tap one to hear it with the notes just before it, ending on it (**Hear 3
  notes** at the top of the strip sets how many, from just the note to eight, and each lights up as it
  plays), or play the whole loop from the strip and watch each note light up as it goes by, on the
  strip and where you placed it on the neck, then say what it was, by
  **Fret & string** (where you played it) or **By ear** (what you heard: a note, or a chord by its root
  and kind, with the kinds grouped by how many notes they hold). Fret & string is a neck you tap, with
  every note named faintly and the pass's other notes showing the lick's shape, on guitar or bass in
  any of the tuner's tunings, chosen for that piece. Mark how you played it: a bend (drawn as an arrow
  to where it lands, and read as the note it reaches), vibrato, and a hammer-on, pull-off or slide from
  the note before, or, when a quick one sounded like one note and you tapped once, inside the note
  itself, a double-stop sliding in as one included, and a slide in from nowhere (ADR 0230). An ⓘ
  beside **Chords** and **Into it** says what each does. Found a note you didn't count, or one that
  isn't there? **Missed a note?** plays the notes either side and you tap the missing one in where you
  hear it; **Take note out** removes one. Either can be undone, and the rest of your names stay put
  (ADR 0231). All of it is written into the tab the usual
  way (`7b9`, `7~`, `5h7`, `8/10`, `/10`). Turn on **Chords**
  to place double-stops, triads and full chords, one note per string; the neck names what you placed (*Am/C*, or *a 4th*). By ear keeps the
  kind you picked, so naming a solo
  is one tap a note, and it asks before replacing a note you placed on the neck. Play your
  answer on your own instrument against **Hear it again** and decide whether they match; Red Moon never
  does, and never plays an answer back (ADR 0227). **Save** keeps the pass on the loop as its
  piece, shown under the section with a line of tab when you've placed frets, and listed in the
  Journal under the new **Pieces** tab: one row per loop, always the current version, that opens the
  loop in *Train your ear* (ADR 0229). **Show beats** adds the song's beat lines and a per-beat
  count, and it stays off until you turn it on, because the lines are only as good as the song's
  tempo and its 1 (ADR 0225). A pass of more than 24 notes gets a suggestion under the rows: loops of
  around 16 notes are easier to transcribe.
- **Record a take that isn't about any drill.** The Journal's ✏️ is now a **＋** holding **Write a
  note** and **Record a take**. A take recorded there belongs to nothing — a riff you want to keep,
  how new strings sound — so it no longer has to be filed under whatever drill was open. One button
  starts it and the same button stops and saves it, and the sheet won't close while it's recording.
  It sits in the timeline with no caption, and under **Show ▸ Just me** beside the notes you wrote
  there (ADR 0224).
- **Add a drill or a loop to a routine from where you found it.** Hold a row in **Exercises** or
  **Loops** and tap **Add to routine…**: pick a routine and the drill goes in as its last block.
  Tap the routine again to take it back out, or tap a second routine to add it there too. For a
  loop, choose whether it goes in as Practice, Ear or Improv. **New routine…** makes a routine with
  it as the first block. Routines are part of Red Moon Pro (ADR 0222).
- **A song to start on, before you decide anything.** Red Moon now arrives with one real track —
  *Binta* by Jack Trader, eighty-one seconds, written and recorded by us — and a **Start here** card
  on the home screen that opens it straight on the practice screen. It arrives with its tempo set,
  its bar lines drawn and two markers — *Chords start* and *Solo start* — either side of the four
  bars most worth looping first, so the metronome works from the first note. You can loop it, slow
  it right down and save that loop **without Red Moon Pro**, because working out whether an app
  suits you should not require buying it first. Nothing is added to your library until you tap the
  card, and the card steps aside the moment you import a song of your own. One song: your own
  library, drills, routines and today's session are still part of Pro (ADR 0219, ADR 0220).
- **Your first song shows you what the practice screen is for.** The first song you bring in — or
  *Binta*, from the Start here card — opens with a small card under the transport and three things
  to do: loop a part, slow it down, keep it. Each one ticks when you do it; there is no Next to
  press. On *Binta*, playback pauses by itself where the chords come in and again where the solo
  begins, so your two Loop taps land right on the bar lines. Once those four bars are going round,
  a ring on the metronome says you can hear the beat under them. After you save the loop, a ring on
  its row says those four bars make a good backing track, and Edit loop opens at that switch. Both
  are pointers, not steps: take them or close them, they don't come back, and nothing waits on them.
  Saving that first loop is marked once, and never again. If you told the opening questions you're comfortable or have been playing a
  while, it is offered rather than started; ✕ closes it for good, and **Help & FAQs ▸ Show the
  first-song guide again** brings it back. Two answers join Help & FAQs with it: *Why loop one part
  of a song?* and *What happens to a loop I save?* (ADR 0149, ADR 0220).
- **The paywall no longer greets you on the way in.** On the first launch after the opening
  questions it stays out of the way, so the first thing you meet is the app rather than the price.
  It appears as usual from the next launch.

- **The manual is on the web.** Every page — getting started, songs and looping, exercises,
  routines and sessions, the journal, the toolkit, and a reference that names every control on
  every screen — at `decooperations.co.uk/redmoon/manual`, rendered from the same pages that are
  checked against the app on every change (ADR 0217). Screenshots arrive page by page, each once it
  has been checked against the current build.
- **A goal now says what it will bring before you build a session.** Under every skill in the goal
  editor — for this session's goals and your long-term ones — is what that skill would actually
  pull from your library: *2 exercises · 1 loop*, *3 loops · the song itself*. A skill that pulls
  nothing says *Nothing in your library yet* where you chose it, instead of leaving a gap in the
  session you only notice later, and offers the kind of exercise that works on it — or says what
  would, when no drill can. Counts only: nothing here is a score.
- **Every skill has an ⓘ.** What the skill is, which kinds of drill and which loops work on it, and
  what comes before it — in the goal editor, in the full skill list, and anywhere a drill or loop
  lists its skills.
- **Drills and loops say which skills they work on — and you can change them.** An exercise's ⓘ
  sheet has a **Works on** section. Its template sets where it starts; **Change skills** narrows it
  to what this drill is really for, or adds skills its template doesn't name, and the goals that can
  bring it into a session follow. **Use its type’s skills** puts it back. A loop's editor has one
  too: add the skills a passage works on, beside any that come from its tags. The ✨ skill
  suggestions under a loop's tags are gone — this replaces them. Until now the only way to find out
  which goals a drill answered was to build a session and see what came up.
- **Skills of your own.** Practice the app never anticipated — live looping, say — can now be a
  skill. Make one with **New skill** in any skill list and write what it is in your own words; that
  is what its ⓘ shows. A goal on it brings whatever drill or loop you mark with it. Swipe it in the
  list to edit or delete it. Your own skills are in your backup, and stay behind when you share a
  routine.
- **Every skill has something to fill it.** A skill no kind of drill works on — songwriting, note
  names, bends — offers **Write your own practice for it**, which makes a Your own practice
  exercise already marked with that skill.
- **Start a chord drill from a progression.** Under **Add chord** is **Use a progression**: choose
  one of eight standard progressions — I – IV – V, the four-chord loop, the 12-bar blues and more —
  in any of twelve keys, and it adds the chords as the shapes a hand reaches for, open where there is
  one and a barre where there isn't. Tap any of them to swap it first, set how long each is held — a
  bar, two beats or one — and add. **Two chords** is for drilling a single change: six common ones,
  kept as the exact shapes shown, or any two of your own. A drill still starts empty, and one that
  already has chords asks whether to replace them or add after them. Nothing counts your changes.
- **Write your own progressions.** **New progression** takes chord names — tap G, C, D and you have
  written I – IV – V — and saves them as numerals, so the progression plays in whatever key you pick
  later. **Use my chords where they fit** lets a chord you've saved stand in for the standard shape.
  Edit and delete them in **Toolkit ▸ My progressions**; they are in your backup like saved chords.

### Changed

- **Slow the loop down without leaving Name the notes.** − and + beside the strip's play button set
  the speed, as in Watch on the neck, and a tapped note plays at that speed too. The note count moves
  to a line of its own under them.
- **Swipe a Journal note or take to delete it** (ADR 0285). Until now the Journal was the one list
  where deleting meant holding a row. Swipe left and a **Delete** button appears; the swipe never
  deletes on its own, so a row brushed while scrolling stays put. Delete still raises **Undo**, and
  nothing is removed, a take's audio included, until it passes. The hold menu keeps its **Delete**.
- **The tempo editor starts with Find the tempo** (ADR 0284). It used to open on a tap pad, with the
  estimate further down, so tapping looked like the way to do it. Now **Find the tempo** comes first
  and the rest follows from what it finds. The tempo shows large, with where it came from and a line
  for the bar and its 1. **Half** and **Double** each show the tempo they'd give, and work on a tapped
  or typed tempo too. Finding a tempo turns the click on, so pressing Play is the check. The section
  for the 1 appears once there's a tempo. **Tap along**, **Type a tempo** and **Tap through the
  song** are listed under it, each saying when to use it, in place of the *Tap* and *Manual*
  segments. Tap along has a page of its own with a bigger pad. Until there's something to click,
  the top of the editor says what's missing instead of showing a switch that does nothing. The
  editor now has the app's own look.
- **Hear the tempo while you set it** (ADR 0283). The tempo editor now has **Play** and a **Click**
  switch at the top, in view whichever part you're on. The click plays what you've set before you
  tap Done: the tempo, the 1 and the bar. **Cancel** puts the song's click back as it was; **Done**
  keeps the switch as you left it. Until now the only switch was the metronome on the speed bar,
  under the editor.
- **Count the bar by ear** (ADR 0283). The section for the 1 asks two questions. **Beats in a bar**:
  3, 4, or **More…** for 2/4, 5/4, 6/8, 7/8 and 12/8, in place of the old *Time signature* picker.
  **Which beat is the 1?**: one button a beat. The click plays the 1 higher, so choosing a beat moves
  that accent; keep the one that sounds like the start of the bar. It's the fix for an estimate that
  puts the 1 a beat off.
- **The tempo editor says what one tempo can't do.** *Works best with songs played to a click. A song
  that speeds up or slows down will drift.*
- **Estimate from audio finds a steady song's exact tempo** (ADR 0282). It used to time a single beat,
  to the nearest hundredth of a second, so a song at 83 BPM could read 83.9, and the grid ended up
  more than a beat early by the last bar. It now times many beats at once, so *Binta* reads 83.00. A
  fill or a break near the end doesn't throw it off. **Done** also keeps the estimate as it was
  found, instead of saving the whole number the field shows. A song already set from an estimate
  keeps its tempo until you run *Estimate from audio* again.
- **Half and Double, under an estimate.** A guitar part that plays every half-beat can make the
  estimate read double time. If the click comes twice a beat, **Half** fixes it, and **Double** does
  the reverse. Both keep the tempo exact and place the 1 again.
- **A song can follow a band that speeds up and slows down** (ADR 0281, the beat map's second
  slice). Until now a song's grid was one tempo drawn as a straight line from the 1, so on a song
  played without a click the bar lines and the click slid off the music. The tempo editor's Tap mode
  now has **Tap through the song**: play it from the top and tap every beat, and each tap becomes a
  beat of the song's own. The grid lines, the bars, the click, snapping and the song map all follow
  them. A tap near a clear hit moves onto it, a beat you miss is filled in, and the tempo shown is
  the middle of the ones you tapped. A song that has its beats says so at the top of the tempo
  editor, with how far its tempo moves, and **Use one tempo** goes back. Typing a tempo also goes back
  to one, and both can be undone. Backups and songs you send carry the beats.
- **Estimate from audio hears new notes, not only drums** (the beat map's first slice). The estimate
  used to listen only for moments where the song got louder, so a song without drums, or a melody at
  an even level, gave no tempo or a wrong one. It now listens for new notes arriving as well, the way
  you would. Drums are still heard. On *Binta*, the song you can add from Home, it now reads 84 BPM
  against the 83 it was measured at, where it used to read 111.

- **Red Moon describes itself as a practice studio that adds up** (ADR 0276). Help & FAQs ▸ *What is
  Red Moon?* (it asked *What is Red Moon Practice?* until the App Store name became *Red Moon
  Practice Studio*, ADR 0278) now opens on *a practice studio that runs on music you already own, built so
  your practice adds up instead of starting over each day*, and says Red Moon doesn't replace the
  lesson, the video or the teacher you learn from but keeps hold of what you took from them. Nothing
  in the app's behaviour changed.
- **Leaving a routine asks first** (ADR 0272). ✕ on a block or a rest, and the exit on the screen
  between blocks, now ask *Leave this routine?* before they close the session, so an accidental tap
  no longer throws away your place. Keep practising carries on where you were; the blocks you have
  finished stay in your log either way.
- **A routine block's Done no longer sits at the top right, where it looked like it ended the
  routine** (ADR 0271). On an ear training, improvise or Your own practice block, Done is now at the
  bottom right, in a bar with the time left in the block, which is larger and bolder than before.
  The bar has a background, so the time left no longer draws over whatever scrolls under it, such as
  Save to Journal. On a song block, Done sits under the play-along speed once the song is playing.
  Done is a small bordered button on all of them, including Your own practice, whose large Done bar
  is gone. While you type a note, Done steps aside so it isn't next to the keyboard's checkmark; the
  time left stays.
- **An exercise's holds now go up to 1,000 bars** (ADR 0270). Hold under Command, and Each step under
  Warm-up, Reach and Back off, used to stop at 48 bars, under two minutes at 100 BPM. They now reach
  1,000 bars: twenty minutes at 200 BPM in 4/4, and longer at slower tempos. The line under the
  staircase still tells you how long the run will take. Loops keep their limit of 32 passes.
- **A long hold no longer squeezes the rest of the staircase to slivers** (ADR 0270). Each bar is still
  as wide as its hold in proportion, but no bar is narrower than a visible step or wider than 70% of
  the row. Beside a long command, the warm-up, reach and back-off steps stay readable and keep their
  labels. Ordinary runs draw as before. This applies on exercises, loops and routine blocks.
- **Tapping a day in the Practice log shows it where you're looking** (ADR 0269). The figures above
  the week chart or month grid change to that day's minutes (and, in the month, any new tempo). A
  chip with the day's date sits just above the chart and takes you back to the whole week or month.
  The other days dim, and the tap gives a light tick when Haptics is on. Before, the only sign beyond
  the cell itself was a small date beside What you played, often below the screen.
- **The month grid in the Practice log reads as a calendar** (ADR 0268). Each square shows its date,
  the columns have weekday initials, today has a ring around it, and the days still to come are
  outlines rather than looking like days off. Tapping a practised day now fills its square in solid,
  since the ring means today.
- **One long day no longer turns the rest of the month pale** (ADR 0268). The month grid shaded every
  day against the month's longest, so a single two-hour day made a month of twenty-minute days the
  palest shade. The darkest shade now starts at a typical day of practice for that month. It is still
  the month's own measure, not a number anyone sets.
- **In the routine editor, Add exercise, loop or song and Insert rest sit right under the blocks.**
  They were at the very bottom, past Progress and References, so a long routine meant a scroll to
  the end every time you added something.
- **On an exercise, song, loop or routine, a reference is removed, not deleted** (ADR 0264 D11). Hold
  or swipe one and choose **Remove**. If nothing else uses it, it moves to *Not filed* in References
  with its note and file; if the same link is on something else too, only this use goes. Deleting
  for good happens in References.
- **Deleting an exercise, song, loop or routine keeps its references, and says so** (ADR 0264 D2).
  They move to *Not filed* in References with their notes and files, and backups carry them. The undo
  toast reads *Its 2 references stay in References* under the name.
- **The metronome's top-right button saves the tempo as a drill** (ADR 0260). The 🔖 **Save as
  exercise** is there whenever the metronome is open, not only while the automator is armed, and
  it takes the tempo at the moment you tap it, so a ramp can keep climbing while you name the drill.
  You pick what kind of drill it is, as you do when you carry a tempo out of the song player
  (ADR 0261): a basic drill, a scale, a chord change, any template. The drill it makes plays that
  tempo and nothing else: no warm-up, reach or back off, which you can switch on in its Practice
  Settings. The metronome no longer writes journal notes. Notes you
  wrote there before still show the click they were written at, and the Journal's **Metronome**
  filter still finds them.
- **The Practice log's All-time section drops the 10/50/100/500-hours row** (ADR 0260). It repeated
  the time played shown directly above it.
- **A loop's automator stays open while the ramp plays** (ADR 0260). **Set ramp** starts the loop
  as before, and the sheet now shows where the ramp is: the step lit on the staircase, the speed
  (and BPM, if the song has a tempo), and the step and pass. **Stop ramp** ends it and pauses the
  song, and **Resume** appears if a call or unplugged headphones paused it. When the ramp finishes
  the sheet says **Done** and offers **Run again**. Leaving the sheet ends the ramp, and pauses the
  song if the ramp was playing. Finishing a ramp now also turns it off, so pressing play again plays
  the loop at the speed it ended on rather than starting the ramp over. The staircase draws a bar
  for each speed the ramp holds, and a long ramp now lights its last bar when it reaches the target.
- **Song details fits on about one screen** (ADR 0258). The top shows the key, tempo and length on
  one line, with the mastery and the slowest loop's speed beside it. Your notes are headed
  **About**, and **Practise** holds Map the song and the drills linked to the song. The rest is a
  row each that says what's behind it: **Progress** (mastery, slowest loop and the counts),
  **References**, **Audio file** (it reads *Missing* when the file won't load, so you can see it
  without opening anything; Replace, Send and Export are inside) and **Collections**.
- **Edit loop leads with the ways to play it** (ADR 0258). **About** holds the name, the star, the
  type and the range; **Practise** holds Practice now, Train your ear, Watch it on the neck and
  Improvise, with the Backing track switch beside Improvise; **Progress** holds mastery, command
  tempo, focus and the journal. References, Works on & tags, and Colour are a row each, and the
  Colour row shows the colour. Cancel still takes back anything you changed on those screens.
- **A drill's ⓘ sheet fits on one screen** (ADR 0258). Your description, headed **About**, is on
  it; **Progress** (showing the mastery dots), **Songs**, **References**, **Folders** and **Feel &
  skills** are a row each that says what's behind it. Rating a drill from here is now two taps.
- **A routine's headings match the other detail screens** (ADR 0258): **About** (was Description),
  **Practise** (was Blocks), **Progress** for its length and history, and **References** (was Where
  you learned it). Nothing moved.
- **The Practice screen shows what you have, not how many.** It is now a card and three shelves
  (ADR 0257). **Today's session** carries the long-term goals that shape it, as chips you can tap to
  edit, and a line back to the last session you started and didn't save. **Routines** come next:
  up to three of yours, favourites first, then the ones you played most recently, each with a play
  button, its length, and its next reminder or how often you've practised it. **Exercises** are a
  tile for each kind of drill you have, in the New exercise list's order; a tile opens just that
  kind, with a **New** that skips choosing the kind. **Loops** are a tile per song. Swipe a shelf
  sideways for more; **All** opens the whole library. The recent-routines row on Home has gone: the
  Routines shelf does its job.
- **The Exercises library lists kinds in the New exercise order**, not A to Z, with each kind's
  icon in teal. The New exercise list loses its *Editor* badges and the note under the list.
- **Hear is gone from the exercise editors, until there are real guitar sounds.** The scale,
  arpeggio, warm-up and picking-run editors, and Draw your own, no longer sound the run with the
  built-in tone. The board still walks the shape, and with **Animate exercises** off, **Watch** walks
  it once. Hear on a saved chord, and the tuner's reference tone, are unchanged. (ADR 0253)
- **In a chord, a hammer-on or pull-off moves one note.** In Name the notes and the tab writer, with
  Chords on, pick Hammer-on or Pull-off and tap the fret the note started on, on its own string. That
  note moves and the rest of the chord is held, so a B string hammered from the barre writes *5h7*
  while the other strings ring. Before, every note moved. The start is the fret you tap, whether
  that's the barre or the middle finger of an m7. *The whole chord moved?* under it moves them all. A
  slide still moves the whole chord. (ADR 0252)
- **↶ ↷ moved up in Name the notes.** They sit at the right of the row over the neck, which no longer
  asks *Where did you play it?*, and beside *What did you hear?* on By ear. *Next unnamed* stays at the
  bottom. The tab writer's neck drops its *Where do you play it?* title too. (ADR 0252)
- **A Legato drill shows its hammer-ons and pull-offs.** The first note on each string is picked,
  and every note after it on that string is hammered on going up or pulled off coming down. As the
  board walks, each one is drawn as a curve under the string marked *h* or *p*, the way Name the notes
  draws them. This works for a run you set up and one you draw yourself, and for Legato drills you
  already have. A new Legato drill, and the Legato drill a new install starts with, now open on a
  hammer-on / pull-off figure, 5h6h8p6 on every string and back, a note a beat so the marks can be
  followed, instead of the chromatic warm-up. Speed it up from **Rhythm** when you're ready. (ADR 0251)
- **Mastery starts again when you move the command tempo.** Rate a drill or loop up to 5, raise its
  command tempo, and it now reads unrated at the new tempo instead of carrying the 5 along. Your old
  rating isn't lost: under the dots it says *Last rated 5 at 70 BPM*. This applies whichever way the
  tempo moves, whether you raise it after a run, settle it lower, or change it in the edit sheet. A
  drill you've just raised now comes round sooner in your sessions, because the new tempo is the one
  to work on. Changing an exercise's rhythm while keeping the same note speed keeps the rating.
  (ADR 0250)
- **A song shows how fast you can play it, beside its mastery.** Under the dots in the song player's
  title, *slowest 60%* is your slowest loop's command tempo, because you can only play the whole song
  as fast as that. Once every loop you've measured is at the record's own speed, it says *full speed*.
  Song details name the loop that sets it, and say how many loops the mastery dots are made of, e.g.
  *2 of 3 loops rated*. Mastery and speed stay two separate facts. (ADR 0250)
- **"Mastered" means a 5 at full speed.** The Practice log's *What you've built* count of mastered
  loops now counts a loop only when it's rated 5 at 100% or faster. A 5 at a slower tempo is the cue
  to raise it. (ADR 0250)
- **A song's mastery is shown as dots.** The song player's title and Song details used stars, while
  every loop row used dots. Now they all use dots.
- **Marking a snag no longer suggests a tighter loop.** The *Tighten to …* offer that replaced Loop
  controls under the speed bar is gone. It was confusing, and it arrived while you were playing. Your
  snags still show on the waveform, in the Snags panel and as a count on each loop. (ADR 0249)

- **The return pill is gone from the speed bar.** It appeared beside the speed after you slowed down
  and took you back to where you started, but on a phone it cut off its own number and squeezed the
  slider. Use **Reset**, a preset, or tap the speed to type one in. (ADR 0245)

- **Today's session no longer fills your routines.** Starting a session from **Today's session** or a
  quick session plays it for today instead of adding a dated routine to your library every time.
  It stays on Home — in **Recent routines**, and in **Jump back in** while it's the last thing you
  played — until you start the next one, which replaces it. To keep one, tap **Save as a routine**
  on **Session complete**, or **Save** on its own screen any time before your next session; it keeps
  its name, its history and your note's link. Your minutes, what you played, your notes and takes
  are kept whether you save it or not. A song's routine, a collection's session and *Put it
  together* keep what they make, as before, and every routine already in your library stays.
  (ADR 0243)
- **Red Moon no longer counts how you use it.** The anonymous usage counts are gone, and with them
  the line about them under the first-run questions, the one-time screen that asked about them after
  a first practice, and **Settings ▸ Privacy**, whose only control they were — Settings now has eight
  rows. The app sends nothing on its own: the only thing that leaves it is a support message you write
  and tap Send on, or a file you send yourself. Help & FAQs' *Does Red Moon listen to or send my
  playing?* says so, and points at the iPhone's own *Share With App Developers* switch, which is how
  Apple's anonymous totals reach us. (ADR 0239)
- **The privacy policy no longer promises the app will never contain advertising software.** It
  contains none today and shows no ads. The permanent promise is now about tracking: Red Moon will
  never use the advertising identifier or the App Tracking Transparency prompt. (ADR 0240)
- **Red Moon Pro is gone, and so is the offer at launch.** No more **PRO** badges, and the full-screen
  offer that came up at launch is gone. Settings no longer has a *Red Moon Pro* row, Help & FAQs drops
  its two subscription questions, and the Toolkit's Tuner row shows its instrument where it used to
  say *Free*. In their place is the one plan described above. Nobody had subscribed to Pro, so nothing
  changes for anyone's data. If a trial reminder was pending from a test, the app clears it on launch.
  The starter song stays, as the first thing to practise on (ADR 0237).
- **Save a pass, then name it.** *Count the notes* ends with **Clear** and **Save**; **Name the notes**
  now opens from the saved piece under *Saved on this loop*, so names are never left on a pass that
  **Clear** would throw away. A small **▶** beside *Show beats* starts and stops the loop, so you can
  count without scrolling back up to the big button (ADR 0234).
- **Naming on the neck moves on by itself.** In *Name the notes*, placing a note on *Fret & string* goes
  straight to the next one, silently: only tapping a note in the strip plays anything, so a long *Hear 8
  notes* no longer plays every time you move. *Into it*, *Bend* and *Vibrato* stay on the note you just
  placed (its chip is outlined, and the line above them names it) until you place the next. *Hear it
  again* and *Next note* are gone, since a tap on a note and placing it do both (ADR 0234).
- **Undo and redo in Name the notes.** ↶ and ↷ sit where those buttons were, beside *Next unnamed*, and
  take back any change made on the visit: a fret, a mark, a name, a note taken out or tapped in, a new
  tuning. With a keyboard, ⌘Z, ⇧⌘Z and ⌘Y work too (ADR 0234).
- **The neck shows the notes around the one you're naming.** The three before it are filled and the
  three after it ringed, fading the further they are, and each carries its note number, so a lick reads
  in order on the neck even where it comes back to the same fret (ADR 0234).
- **The neck plays along the way you played it.** While the strip plays the loop or a phrase, a picked
  note pops in, a bend glides to where it lands, vibrato shakes, a hammer-on or pull-off lights where it
  started and snaps across, and a slide travels along the string. With Reduce Motion each only fades in
  (ADR 0234).
- **Snag a note you're stuck on.** In *Name the notes*, hold a note in the strip to snag it, and hold
  again to take it off; a hold never plays it. It's the same crimson snag the practice screen makes
  while you play, so each shows in both places, and a stumble you snagged while playing sits on the
  note it caught on. Leave a line on a snag for when you come back: it saves to the loop's Journal
  straight away, and shows under the strip on that note. *Saved on this loop* lists the piece's snags,
  and a snag's line in the Journal names its note and opens *Name the notes* there (ADR 0234).
- **A saved piece reads as tab, not a wall of names.** *Saved on this loop* opens with one line — "98
  notes · Guitar · Standard · 6 unnamed" — then the tab in rows that fit the screen, each saying which
  notes it holds, instead of one line that ran off the side. A name given by ear or a chord sits above
  the strings where it falls, an unnamed note is a dot, and four or more unnamed in a row are counted.
  A piece named only by ear is its names in fours. The Journal's Pieces rows show just that first line
  until you tap *See the notes*; the song map's tab sheet draws the same, and a hold still copies the
  tab (ADR 0234).
- **A Journal note opens the loop where it was written.** Tapping the loop's name on an 👂 Ear or 🧩
  Transcribed note opens *Train your ear*, and on a 🎸 Improv note opens *Improvise*, rather than the
  loop's ordinary practice. Other notes open as before (ADR 0228).
- **Train your ear puts *Note what you hear* straight under the loop**, above *Count the notes*, so a
  quick note about what you heard is right there instead of below the tapping and the saved piece.
- **The metronome's time signature sits under the beat dots**, not in the top bar — the same control
  and the same sheet, beside the dots it changes. The title is centred again: the top bar now holds
  the back button and the ✏️, one either side.
- **An exercise's time signature closes the line under its staircase** — *≈ 1 min 5 s · 16 bars ·
  4/4* — rather than sitting in the top bar. Tap it to change the meter, as before.
- **The metronome's Start button steps aside while you type** a tempo or an automator value, so the
  field you are typing into isn't squeezed against it. It comes back when the keyboard goes.
- **The automator's − and + buttons are easier to hit.** They look the same; the area that takes the
  tap is bigger, as is the one on the save-as-exercise bookmark.
- **Chord lengths count the drill's own bar.** A chord in a 3/4 drill held for three beats now reads
  *3 beats · 1 bar* rather than as part of a 4/4 bar, and a one-beat chord says *1 beat*.
- **An exercise's Practice Settings are laid out phase by phase.** Four rows — **Warm-up**,
  **Command**, **Reach** and **Back off** — in the order the run plays them, each saying what its
  phase will do. Tap one to open its tempo, steps and hold; the staircase lights that phase's bars.
  The nested **Steps** panel is gone, and so is command appearing twice: its tempo and its hold now
  sit together. The warm-up floor is called **Start at**, and the back off's floor **Settle at**.
- **Every phase has its own hold**, shown in bars. Before, only command could be lengthened, and it
  showed as a bare count of 4-bar blocks.
- **A run can be command alone.** Warm-up and Reach now have a switch, as Back off already did. A
  phase you switch off keeps its tempo for when you switch it back, and a run with Reach off offers
  no move up when it finishes, because it never went above command.
- **The staircase says how long the run is** — *≈ 1 min 5 s · 16 bars* — under its captions, on the
  run screen and a routine block's preview. It is the length of the run you are about to play,
  fitted to the block where a session sized it, and it does not count down.
- **A loop's Practice Settings are the same phase rows**, on its run screen and a routine block's
  preview, with every tempo a percentage of the song's speed. Everything above comes with them: a
  switch on Warm-up and Reach, a hold for every phase, the lit phase and the length line
  (*≈ 2 min 40 s · 12 passes*). A loop's holds count **passes** through it, and **Reps per step** is
  gone. It used to multiply every hold, so its value has moved into them: a loop at 2 reps a step
  with a command of 4 now shows a command hold of 8 passes and plays exactly what it did. As on an
  exercise, **Steps** reads one more than it used to for the same setting, and a loop with Reach off
  shows its command alone in the Loops library and offers no move up when it finishes.
- **The quick-note ✏️ is on a run screen only while it's running**, or inside a routine. Stopped,
  the **Journal** bar under the staircase writes notes too, so the screen no longer offers two ways
  to the same thing.
- **Exercises and Loops show their search field all the time**, as Routines already did, instead
  of hiding it until you pull the list down.
- **New markers are named M1, M2, M3…** rather than *Marker 1*, so a label floating over the
  waveform takes less of it. Markers you already have keep their names, and the numbering carries on
  from them: a song holding *Marker 1* to *Marker 5* gets *M6* next.
- **A loop's holds go up to 32 passes**, from 12. A short loop — a one-bar lick — wants more
  repetitions than twelve. An exercise's holds still go up to 12 steps of four bars.

### Fixed

- **The Journal opens and answers faster.** It built its whole feed again for every day heading, three
  times over, decoding every saved piece each time, so it got slower with every day you practised: a
  journal of about 40 days built it 277 times to open. It now builds it once, which halves the time to
  open and makes changing All, Notes or Takes about three times quicker.

- **Confirmations point at what asked for them.** On iOS 26 a confirmation is a small pop-up with an
  arrow, and eight of them pointed at the top of the screen or the first row rather than the button you
  tapped: replacing a song's audio, trimming a take, deleting a progression, a chord, a folder or a skill
  of your own, adding chords to a drill that already has some, and clearing this session's goals. Each
  now points at its own button, or at the row it's about.

- **The import card says what it's doing, and can be read.** It was see-through, so the screen behind
  showed under its words, and it counted files finished, so one long file read *Importing 0 of 1…* the
  whole time. It now sits on a solid card and names the song it's reading, with *2 of 5* when there
  are several.
- **More room to write a note.** The note box under a practice run, ear training and improvise opens
  three lines tall, not two, and grows to eight before it scrolls.
- **Deleting an earlier version of a piece asks from its own button.** *Delete this version?* used to
  point at the top of the Versions list; it now comes from the Delete you tapped.
- **A new Apple Account isn't welcomed back.** If you switched App Store accounts while Red Moon was
  open, after an account that had bought the plan, the plan's wall greeted the new account with
  *"Everything you made is still here."* It now asks the App Store again each time, so only an account
  that has bought before sees that.
- **Leaving Red Moon ends a take and lets go of the microphone.** A take left running when you went
  to another app, or locked the phone, kept recording with the microphone indicator lit. Now leaving
  the app ends the take and saves what you played up to then, and so does a call, Siri or an alarm
  taking over the audio. Only the take ends; nothing else about leaving the app changes. This applies
  to every screen that records: practice and exercise runs, freeform blocks, Train your ear,
  Improvise, and **Record a take** in the Journal.
- **The palest shade on the month grid no longer looks like a day off.** It sat so close to the
  colour of an unpractised day that a short session was hard to tell from none. (ADR 0268)
- **Train your ear and Improvise show the plan's wall from the Journal and Map the song when the
  plan is off.** A Journal caption on an ear-training or improvise note or take, and holding a piece
  in **Map the song**, opened the mode itself, though both modes are the plan's. They now open the
  wall titled for the mode, as **Practice now** already did. (ADR 0267)
- **A take opens the mode you recorded it in.** Tapping the caption on a take recorded in **Train
  your ear** or **Improvise** opened the practice ramp whenever the loop had a tempo. It now opens the
  mode the take came from, as a note already did. Takes recorded before this update are matched to
  the session they were recorded in, where the practice log shows one; the rest open as before.
  (ADR 0265)
- **A song block in a routine can be finished.** A looping song had no way to end except **›**, which
  skips and logs nothing. Once it's playing, **Done** (or **Finish** on the last block) logs the time
  you played along and moves on, as Improvise and ear-training blocks do. (ADR 0266)
- **Search in Add to routine no longer disappears.** After you added a block, the *1 block added*
  line covered the search field at the bottom of the screen. Search now sits at the top, always shown,
  as it does in the Exercises, Loops and Routines libraries.
- **Raising a drill no longer takes it out of your sessions.** After you raised the tempo on a 5, the
  next completion screen showed your 5 again and leaned toward another raise. Tapping Continue
  without touching the dots then saved that 5 at the new tempo, and the drill stopped being picked.
  Now the dots open blank at the new tempo, and the tempo offer leans neither way. (ADR 0250)
- **A note written on the Done screen records the run as you played it.** If you also raised the
  tempo, the note used to record the new tempo. Now it records the tempo the run was at and the
  rating you gave it. (ADR 0250)
- **Writing a tab, the + stays in sight.** The strip of notes now follows the + as each note goes in.
  Before, it stayed where it started, so on a tab longer than the screen is wide the + slid off the
  right edge and you were writing note 16 without seeing where it would go.
- **The Practice log no longer says "0 minutes" for a day you did practise.** A day with less than half
  a minute logged now reads **<1 minute**, and *Longest day* appears once a month has two days to
  compare instead of naming the only one.
- **There is a way off the keyboard again, on every screen.** On iOS 26.6 the ✓ above the keyboard
  had stopped appearing anywhere in the app, which left a number pad — the metronome's tempo, an
  automator value, a BPM — with no way to close it. The ✓ is now the app's own and sits above every
  keyboard except a search field's, which has its own Search key.
- **One ✓, not four.** With the metronome's automator on, the keyboard drew a checkmark for the
  screen and one for each number field.
- **A typed tempo replaces the old one.** Tapping the metronome's tempo, an automator value or an
  exercise's tempo left the old number in the field with the cursor wherever the tap landed, so
  typing 120 into 90 could make 12090 — and the tempo jumped to 300. The field now empties as you tap
  it, showing the old value greyed until you type; close it without typing and nothing changes.
- **An exercise's warm-up plays the number of steps it shows.** The warm-up was built by stepping a
  rounded tempo stride, which added and dropped rungs: at 51 → 61 BPM a setting of 2 played four
  rungs and a setting of 6 played ten. It is now spaced by count, like the reach and the back off.
  Loops had the same fault and are fixed with it. An exercise that was hitting it keeps its setting
  and now plays it, so it will play a different number of warm-up rungs than it did.
- **Steps counts the bars the staircase draws**, for every phase. The old counts left out a rung —
  *0 warm-up steps* still played the floor — so each now reads one more than it did for the same
  setting: *0 · straight to command* is now *1*, and a warm-up that read *2* reads *3* and plays three.

- **A progression you write mid-drill is the one selected** — on iOS 18, saving from **New
  progression** handed *Use a progression* back on its default four-chord loop instead of the
  progression just written, so *Add* would have added the wrong chords. Everything else set up in
  the sheet — the key, the hold, any chord swapped by hand — was lost with it. Saving a custom chord
  from inside the same sheet went down the same path. iOS 26 was unaffected.

### Internal

- **The privacy manifest declares the file dates it reads.** Clearing out old exports reads each
  staged folder's creation date (`ExportStaging.sweep`, since ADR 0236), which is one of Apple's
  required-reason APIs, and the manifest didn't say so. It now declares the file timestamp category
  with reason C617.1, for the app's own files. Builds 8 and 9 went without it. Found by
  `/ready-to-ship` before build 10.
- **The manual's figures are reshot for 1.4.** Four shoot tests had fallen behind ADR 0258's
  layouts: *Send this song…* is behind *Audio file* now, the review screen's estimate is below the
  fold, the Add sheet's `Done` was gated on a `Save` its own presenter held, and a Home card at the
  foot of the screen passed `isHittable` while its taps went to the home indicator. Home cards are now
  scrolled until they are whole and 40 pt clear. Three `terms/*` crop rects and four alt texts that
  described the old screens are corrected, and the automator figure is no longer gated on a
  `Start ramp` the transport covers.
- **The App Store screenshots are shot and captioned from the repo** (ADR 0279). `AppStoreShots`
  captures the two frames no manual figure shows: *Binta*'s *Chords* loop playing slowed, and a
  routine built for a gig. The history seed now includes *Open mic, Friday* (Pop Changes, the strumming
  drill, a rest and *Binta*'s two loops), so the manual's routine figures will show four routines when
  they're next shot. `scripts/appstore-frames.swift` puts the verb and headline over each capture at
  three iPhone sizes, with no alpha channel. 6.3" (1206×2622) is the one App Store Connect requires now. The storyboard is in `docs/app-store-listing-copy.md`.
- **The listing is pasted through `scripts/export-listing.py`** (ADR 0279). App Store Connect's fields
  are plain text that keep every line break, so pasting from `docs/app-store-listing-copy.md` would
  carry its `>` and `**` marks and its wrapping into the listing. The script writes each field as plain
  text, checks it against the field's limit, checks the description for the EULA link (the 1.1
  rejection), and with `--copy <field>` puts one field on the clipboard.
- **The store is pinned to the app's own Application Support** (`PocketStore`). The share extension
  needs an App Group, and SwiftData's default configuration (`groupContainer: .automatic`) moves the
  store into the first group the app is entitled to. On the simulator, the first launch with the group
  copied the whole library into the group container and ran from the copy. The configuration now says
  `.none`, and `PocketStoreTests` pins the store's URL. Nothing shipped with the group unpinned.
- **A second target, `PocketShare`** (ADR 0264 D10), embedded in the app, so CI and the pre-push hook
  build it. Its own sources sit under `Pocket/ShareExtension/`, where the lint rule and check-manual
  already look, and it compiles the pure reference rules and the place list from the app. The colours
  moved to `Colors.xcassets`, a catalog both targets include. Entitlements are declared in
  `project.yml`, since `xcodegen generate` rewrites an entitlements file from `properties` and wiped
  the group written only in the file.
- **The share-sheet tests wait for the sheet to fill in, not just for it to open.** The Export tests
  that send Binta failed now and then on CI with *the share sheet opened, but not on the file
  expected*, and passed on retry. The file was right. The sheet's frame is the app's and is up in
  about three seconds, and it had 30 seconds. What fills it is drawn by a system service out of
  process. That usually takes two seconds, but took 11 and 16 on two runs in seven, and it had 10. CI's
  screen recording shows the screen dimmed and empty, then the sheet arriving with *Binta* on it after
  the test had given up. Both waits now get the 30 seconds, through one `assertShareSheetOpens` in
  `UITestCase` that the routine-send test shares. If it fails, it now says whether the sheet never
  filled in or filled in on something else, and what it said.
- **The UI tests run beside the required check, not inside it** (ADR 0255). `Lint · Build · Test` now
  runs the unit tests only, and a second job, `UI tests`, runs the new `PocketUI` plan on its own
  runner. The second job is not required, so a PR can merge in about the time the build and unit
  tests take (6 of the old 28 minutes) instead of waiting on the UI tests. In exchange, **no release
  build until main's UI job is green**: `scripts/main-ui-green.sh` checks it and `/ready-to-ship` runs
  it. Both jobs test on a pinned iPhone 16 Pro on iOS 18.5 rather than the first iPhone listed. Both
  fail if their plan ran no tests. `check-manual.py` C14 now keeps the shoot out of every plan, not
  just `PocketAll`. The README's "TestFlight on merge to `main`" was wrong (the lane is run by hand)
  and now says so.
- **CI gets an hour, not 45 minutes.** Green runs had grown to 33–42 minutes, and `main`'s run after
  #358 was cut off at 45 with its UI tests nearly done and nothing failing. The manual shoot gains
  the figure for *Watch it on the neck*. `shoot-manual.sh` now accepts one test as well as one class
  (`POCKET_SHOOT_ONLY=Class/testMethod`); before, a passing test run that way was refused and filed
  nothing.
- **A song playing to its end no longer crashes CI's build.** The closure `PracticeAudioEngine` gives
  AVFoundation for a song's natural end is now marked `@Sendable`, as the slice player's and the tuner's
  already were. Xcode 26 imports that handler as `@Sendable` itself, so the app built for phones never
  crashed. CI's Xcode 16 doesn't, so there the closure ran as main-actor code, and Swift 6 trapped when
  AVFoundation called it from its own queue. It took down the unit tests on `main` after #356
  (`PracticeAudioEngineTests`, *Test crashed with signal trap*), as a race: the tests stop the player
  first, which usually calls it on the main thread. A new test lets a file play out, which calls it off
  the main thread every time. `report-test-retries.sh` now names a test that crashed, too: it had
  reported that run as *every test passed on its first attempt*.
- **A backup holding a kind of practice this build doesn't know still restores.** A practice-log row
  of an unknown kind is read as *other* — its minutes still count — rather than failing the whole
  archive as corrupt. Protects every build from this one on; a build already released will still call
  a newer backup with a metronome row corrupt (ADR 0242 D8).

- **Aptabase is uninstalled** (ADR 0239). The SDK — the project's only package — and its app key; the
  `Core/Analytics` module (`AnalyticsEvent`, `Analytics`, `AnalyticsPolicy`, the sinks);
  `AnalyticsConsentSheet`, the intake footnote, `PrivacySettingsView` and `PrivacySection`; the
  `analytics_event_no_free_strings` lint rule; the Product Interaction entry in
  `PrivacyInfo.xcprivacy`; all 32 send sites, with the once-only latches that existed only for them;
  and three test suites. `AppSettings` loses the consent seeding, `installDate`, `hasPracticed` and the
  install-age bucket, and their stored keys stay inert on upgraded installs. The Settings hub UI test
  now pushes *Your data* where it pushed *Privacy*, and asserts Privacy is gone; the Privacy figure
  leaves the manual shoot. Usage figures come from App Store Connect, which needs no code.
- **The paywall machinery is deleted, not left dormant** (ADR 0237 D2). StoreKit, `StoreManager`,
  `AccessPolicy`, `PaywallTrigger`, the paywall and its host, the trial reminder and its plan, the
  `.storekit` config and the scheme's reference to it, and their six test suites. UI tests now run the
  same app users get, since `-uiTesting` no longer has anything to unlock. Four analytics events retire
  with their names (`paywall_shown`, `paywall_dismissed`, `purchase_completed`, `restore_completed`)
  — and since ADR 0239, the rest of analytics with them. A received drill on a template this build doesn't know is
  now added instead of refused.
- **CI's job gets 45 minutes, up from 30.** A green run was taking 25–29 minutes, so one slow runner or one
  retry cancelled it before it could report. The limit is a backstop for a hung run, not a budget.
- **Name the notes' neck is shared with the tab writer** (ADR 0235 D9). Its rules moved into a pure
  `NeckEditing` (17 tests pinning what it did) and its view into `NeckNoteEditor`; the undo history became
  a generic `EditHistory`, and a piece's drawing reads its notes without their seconds (`PieceNotes`).
  Nothing a player sees changed: hosted snapshots of the sheet in seven states are byte-identical before
  and after, and a loop's piece draws byte-identically too. **`NameTheNotesUITests`** is the first test to
  open the sheet, through a seeded loop, and checks that a tap on a chip never snags while a hold does,
  the check ADR 0234 left owed.
- **Landscape is a lease**, counted like *Keep screen awake* (ADR 0226 D4). Only the song player
  rotates today, so nothing changes on screen; a second rotating screen can now be added without one
  screen's exit locking the other back to portrait.
- **`AddToRoutineUITests` re-taps a tap that a fast launch swallowed**, and only while the row shows
  the tap did nothing — a second tap on a routine that took the first would take the block back out.

## [1.3] — build 7, cut 2026-09-10

The first App Store submission since 1.1 (build 3, approved 2026-08-12). Everything below landed
while 1.2 was on TestFlight and never reached the store, so this section is a version's worth of
work rather than a point release: takes and moments, trim, the journal redesign, folders, sharing
an exercise and a routine, long-term goals, reference links, the archive, the tuner, carry-tempo
and the practice log's move to Home.

### Added
- **Folders, for exercises and routines.** Group your drills and sessions however you group them —
  by grade, by technique, by student — with folders inside folders as deep as you like. Make one
  with **New folder…** in either library's options control, and file something with **Add to
  folder…** on a held row or from a drill's **ⓘ** sheet. The folders are shared between the two
  libraries, so **Beginner** is one folder holding whichever drills *and* whichever sessions you
  put in it, and each library shows you its own side.

  **You start with none.** A library with no folders shows a single **New folder** row above your
  drills, and nothing else changes until you tap it — no folders are made for you, and none appear
  until you make one.

  A drill can sit in as many folders as you want — the verb is *add*, never *move* — so a warm-up
  can be in **Grade 2** and **Picking** at once. Because of that, a folder's count is what is at or
  below it, and the counts deliberately do not add up to your library total. Search, sort and
  favourites work inside the folder you are standing in, and a search that finds nothing there
  offers **Search all folders**.

  **Deleting a folder never deletes a drill** — the folder goes, the drills stay, and the
  confirmation counts them before you decide. Renaming one carries everything inside it along.
  Where you keep a drill is yours: sharing one hands over the drill, never your folders.
- **Hand a single exercise to somebody else.** A drill's **ⓘ** sheet gains a share control: it writes
  the drill into one small file and hands it to the share sheet, the same way a routine already
  travels. The shape crosses — the drill, its meter, its tempo plan and ramp, its tags and your
  description — and nothing you have done with it does: no mastery rating, no worked-up tempo, no
  last-practised date, no song or reference links. You do not need Pro to send one, and nothing is
  uploaded.
- **Receive one.** Tap a shared exercise wherever it arrived, or fetch it from
  **Exercises ▸ the options control ▸ Receive an exercise…**. Red Moon shows you what is in the file
  — the drill's name, kind, meter, tempo plan, and who sent it when — before anything is written, and
  what lands is your own copy. Either library's picker takes either kind: a drill picked from the
  Routines screen still lands in your exercises, and the app says where it went.
- **The journal hands something back.** At the top of the timeline, a card quotes one entry from a
  year ago — the day itself if you wrote one, otherwise that week or that month, and it says which.
  Tap it to go to that day. It picks purely by date: nothing decides which of your entries mattered.
  Set it to **6 months**, **a year**, **2 years** or **Off** under **⋯ ▸ Look back**, and it stays
  out of the way entirely when there is nothing near the date.
- **The months you have written in, above the timeline.** A row of months you can tap to jump
  straight there. A month you wrote nothing in is simply not listed.
- **Jump to a day you can see.** **Jump to…** now opens a month you can read: days that hold
  something are ringed, and only those can be picked — so you no longer land on a day and find out
  afterwards it was empty. Reach it by tapping the day header at the top of the feed, or from **⋯**.
- **Quick note says what it will keep.** Writing a note on a drill, a loop or the metronome now
  shows the tempo, mastery or click it is about to record with it, before you save.
- **💡 Idea**, a new tag for a note. Something to try — a direction rather than a result, which the
  other tags had no room for. Offered everywhere you can write, including from the journal itself.
- **Filter by tag.** **Show** now holds two lists: what an entry is about, and what it is tagged.
  Tick **Idea** to read only your ideas, or **Loop** and **Idea** together for the ideas you had on
  a loop. 📝 Note appears as **Note or untagged**, because that is honestly what it holds. Takes
  carry no tag, so picking one leaves them out — the sheet and the empty screen both say so.

### Changed
- **Internal: the analytics vocabulary's sample list moved next to the vocabulary.** No behaviour
  change and no new event — the list of "one of every event", used to prove no user-authored text
  can reach telemetry, lived in the test target and had drifted out of step with the enum three
  times running. It now sits beside the cases it samples. A fourth instance of the same drift, found
  while fixing the third, is fixed with it: the check that no free text reaches a payload was reading
  six of the nine paywall triggers from a hand-typed list, and never inspected the other seven.
- **The journal reads like a journal.** Each entry now leads with what you wrote, at a readable
  size, with a slim colour edge for its kind instead of a label taking up the first line. Long notes
  are trimmed to four lines — tap to open one out. Entries written on a drill now show the mastery
  they were written at, which was being recorded and never shown. Takes carry the same shape.
- **Days are grouped under their month**, so a long scroll back says where you are.
- **Show moved out of the ⋯ menu** onto the timeline itself, where it says what it is filtering to
  without being opened.
- **The practice log moved to Home.** Tap the **This week** numbers to open it — the summary and the
  screen it summarises are now one gesture apart. It has left the Journal, where it sat as a row
  above the timeline. The strip only appears once you have practised something, so the way in
  appears with it.

### Added
- **A loop row says how many snags are in it.** The **Loops** panel shows a snag count beside a
  loop's range and mastery, when there are any — so you can see which passage has been giving
  trouble without opening the Snags panel. It counts marks by where they fall, so a mark you made
  under another loop still counts if it sits inside this one. Nothing charts a count over time.
- **Snags and span histories are in the export.** A **Your data ▸ Export** archive now carries your
  snags and every recorded change to a loop's range, and a restore brings them back — so a backup
  keeps the marks on a passage and the record of how a loop got as tight as it is.
- **A loop remembers how it got this narrow.** Hold a loop's row and, under **Range**, **How it got
  here** lists every change to its range — newest first, each with the speed you were playing at.
  Where an earlier range was wider, it offers to **widen back to it**: one step back rather than all
  the way, and it opens that range as a live A / B span so you hear it before `Save changes` commits
  it. It shows the three most recent changes, with **Show all** when there are more, and appears
  once a loop has a history.
- **A way back from slowing down.** Once you drop the song's speed, a small pill beside the readout
  shows the speed you dropped from — tap it to go back. Slow down twice and it offers the speed you
  were on before the second drop rather than the one you started at: one step back at a time. It
  goes when you take it, get back there yourself, or leave the song.
- **Snag — mark the spot that went wrong, without stopping.** While a loop is running, the song
  player's transport carries a single **Snag** button. One tap marks where you are: nothing to name,
  nothing to confirm, so you can keep playing. Each snag shows as a short crimson tick under the
  waveform, and several in the same place read as a cluster. Marks inside the loop you're running are
  drawn full strength and the rest fade back, by where they sit rather than which loop made them.
  The **Snags** panel under the transport lists them in song order, each with the loop you were
  running at the time — tap one to jump there, ✕ to remove it.
- **Tighten the loop to your snags.** When your marks land close together the status line offers a
  shorter loop around them. Taking it opens that range as a live A / B span so you hear it before
  anything changes — `Save changes` commits it. When your snags are spread across the loop nothing
  is offered, because that spread is telling you the trouble isn't in one place. Nothing counts or
  scores your snags.

### Changed
- **The song player's transport is simpler while a loop is running.** `Loop` and `Marker` are
  replaced by `Snag`. `Loop` there used to switch the running loop off as a side effect of being
  pressed, which was never intended; both still sit either side of the transport when no loop is
  running, which is where they're used to make loops in the first place.
- **Loops can be much shorter.** The smallest loop you could set used to be **2% of the song**, so it
  grew with the material — nearly five seconds on a four-minute track and over nine on an
  eight-minute one, which put a single bar out of reach at any normal tempo and made looping a
  couple of beats impossible on anything but a short song. The floor is now **half a second of
  audio**, whatever the song's length, so you can isolate the one move that's actually going wrong.
  Take trimming gets the same floor.

### Added
- **Home shows how much you practised this week.** A `This week` strip below the resume card, with
  three numbers: **Minutes**, **Days** and **Notes** — all covering the same seven days. It appears
  once you have practised something and is invisible until then, so a fresh install still opens on a
  clean screen. It is a readout and nothing more: no goal, no streak, no comparison with last week,
  and no verdict on any of it. The full picture stays where it is, on **Practice log** in the
  Journal.
- **A tuner before a routine, and between its blocks.** Starting a routine now asks
  **Tune up first?** — **Tune up** opens the tuner with **Start practising** waiting at the bottom,
  **Not now** goes straight in, and **Don't ask again** goes straight in and stops asking (the same
  switch as **Settings ▸ Routines ▸ Ask to tune up**, so you can put it back). Between blocks — on
  the rest countdown and on a block's Done screen — a tuning fork in the corner opens the tuner
  without leaving the session. It only ever offers: it never holds up a routine, and it never tells
  you that you are out of tune.
- **Jump back in can be a song, a routine or an exercise — and you choose which.** Home's resume card
  used to offer the last **song** you practised and nothing else, even if everything you had done
  that week was routines. It now offers whatever you last practised of any kind, and you can pin it:
  **hold the card**, or open **Settings ▸ Practice ▸ Jump back in**, and set it to *Most recent*
  (the default, and what it does now), *Song*, *Routine* or *Exercise*. A song still carries its
  artist and mastery, a routine its block count, an exercise its command tempos, and each opens the
  screen it always did. Pin it to something you have never practised and it shows the most recent of
  any kind until you do.
- **`Snap when seeking`** in **Settings ▸ Song player** — and behind a hold on `Loop controls`.
  Tapping the waveform lands on the nearest marker, loop edge or beat so the playhead lines up with
  what you can see; dragging already ignores the beats. **Structure only** drops the beats from a tap
  as well, for a song whose grid is dense enough that every tap lands on a pulse, and **Off** puts the
  playhead exactly where you lifted your finger. Loop edges still line up either way.
- **Show the kinds of journal entry you want.** **⋯ ▸ Show** in the Journal opens a list of the kinds
  the journal holds — **Exercise**, **Loop**, **Session**, **Metronome** and **Just me** (notes
  written from the journal itself) — and you can tick as many as you like. Ticking a second kind
  shows you **more**, not less: *Loop* and *Session* together gives you both. Tap **All** to clear it.
  It takes takes with it: filtering to *Loop* shows a loop's recordings beside its notes, because they
  are one feed. An entry whose loop or exercise has since been deleted appears only when nothing is
  ticked — Red Moon keeps what such a note was *called*, but not which kind of thing it had been, and
  would rather show it everywhere than guess.
- **Jump to a date in your journal.** **⋯ ▸ Jump to…** opens a date picker and scrolls the timeline
  to that day — the nearest one at or before it, since most days have nothing written on them.
  Nothing is filtered, so the days either side stay where they are; that is the difference between
  jumping to a date and searching for one.
- **The Journal remembers how you left it.** The **All / Notes / Takes** control, the sort, **Pinned
  only** and the new **Show** filter all survive leaving the screen. Every one of them is visible
  without opening a menu — the ⋯ fills in while either filter is on — and if a filter empties the
  screen, the screen says which one and how to turn it off, so a narrowed journal never looks like a
  lost one.
- **Pin what matters in your journal.** Hold any row in the Journal — a note or a take — and choose
  **Pin**. Pinned rows carry a small gold pin beside the time, and **⋯ ▸ Pinned only** narrows the
  feed to just those. While it is on, the **⋯** is filled in, so a narrowed feed never looks like an
  empty one; if nothing is pinned yet, the screen says so and says where the gesture is. Pinning
  filters and never reorders — a pinned entry stays in the day it happened in. Red Moon never pins
  anything for you. Pins travel in an export and come back on a restore.
- **Two new analytics events**, `archive_exported` and `archive_restored` — counts only, no titles,
  no file names, no text you wrote (ADR 0120's rule is that no event can carry free text, enforced by
  a lint rule). They answer one question the export/restore pair could not otherwise answer: whether
  a restore lands into an empty library on a new phone, or merges into one that is already there.
  Off unless you turned analytics on.
- **Your archive can come home.** **Settings ▸ Your data ▸ Restore** now reads an archive you
  exported earlier — the loop Export left half-open. Choose the zip and Red Moon opens it and shows
  you what is inside **before anything is written**: a count for each kind of thing, how many of them
  it already has, and which version of Red Moon wrote the archive and when. **Restore** adds what is
  missing; **Cancel** leaves nothing behind. **Nothing is ever changed, merged over or replaced** —
  anything already in your library is left exactly as it is, which means restoring the same archive
  twice changes nothing the second time. Your recordings come back with their audio when the archive
  was made with **Include recordings** on; when it wasn't, everything written about them still comes
  back and the sheet says how many are without sound. **Songs come back with their loops, markers,
  tempo grid and notes, and without their audio** — the files themselves never travel in an archive —
  so you point each song at your own copy again. An archive from a **newer** version of Red Moon is
  refused in a sentence that says to update the app, rather than as an error about a file. An archive
  is a plain zip, so you come to this screen and choose it rather than tapping it in Files.
- **And now you can open one somebody sent you.** Tap a routine file wherever it arrived — Messages,
  Mail, Files, an AirDrop — and Red Moon opens it; or fetch one yourself from Routines ▸ the options
  control ▸ **Receive a routine…**. Either way you see **what is in the file before it lands**: the
  routine's name, how many blocks and how many exercises, which version of Red Moon wrote it and
  when, and a **Won't come across** list if the sender built a block on their own audio. **Add**
  puts it in your library, **Cancel** leaves nothing behind. It becomes your copy the moment you add
  it — nothing already in your library is changed, merged over or replaced, and adding the same file
  twice gives you two routines rather than the app guessing they are the same one. The sender's
  practice stays with the sender: no last-practised date, no star, no mastery ratings and no command
  tempos. Blocks built on their loops and songs arrive as **skipped blocks that still say what they
  were** — *Chorus — Slow Bend*, in the sender's words — so the routine keeps its shape and its
  length and you know what to put there. A block skipped because you deleted its own unit still
  reads *Unit removed*; those are different facts and the rows say so. A file written by a **newer
  version** of Red Moon is refused rather than half-read, and says so.
- **You can hand a routine to somebody else.** Open a saved routine and tap the share control beside
  **Edit**: Red Moon writes the whole session — its name, what it's for, every block in order, the
  rests, the reps — into one small file you can send however you send things. Every exercise the
  routine uses travels **inside** the file, so it arrives complete on a phone that has never seen
  your library. Blocks built on your own loops and songs come across as named placeholders — the
  audio stays on your device, so the person at the other end sees *what* the block was and fills it
  in with their own material, rather than the routine quietly arriving shorter than you sent it.
  **What you have done with the routine does not go with it.** Not when you last practised it, not
  your star, and nothing you have measured: no mastery ratings and no command tempos. Somebody
  else's tempo is not a fact about your playing, so the drill crosses and the achievement doesn't.
  Recordings never cross at all. **Nothing is uploaded** — the file is made on your device and
  handed to the share sheet, and where it goes from there is yours alone.
- **A routine can remind you, and it will never mention the days you missed.** Open a saved routine
  and switch on **Remind me**: pick your days, pick the time, and Red Moon says what is waiting —
  the routine's name and how many blocks it holds. Tap it and that routine opens. The only thing
  that ever makes a reminder fire is a day you chose. **If you miss one, nothing happens**: no
  second reminder, no note of it, no number on the app icon, and nothing anywhere that counts what
  you did or didn't do. Red Moon does not watch for your absence, so there is nothing for it to
  react to — that is a decision about what this app is, not a feature we haven't got round to.
  Deleting a routine takes its reminder with it, even if the app was closed at the time.
  **Settings ▸ Practice** holds two things about reminders, neither of which sends anything:
  **Starting point for new reminders** (the days and time a *new* one begins from, so you set your
  week once rather than on every routine) and **Reminders you've set**, every routine that has one —
  tap it to change its days, its time, or switch it off without going to the routine. If
  notifications are off for Red Moon, nothing claims otherwise: the reminder stays where you set it,
  but the app says **Not being delivered** instead of naming a time it can't keep, and points you at
  iOS Settings. Nothing there arms anything — a reminder is always something you switched on
  for a particular routine.
- **A reference can be a file you keep, not just a link.** *Where you learned it* — on an exercise, a
  song, a loop or a routine — now takes the **picture**, the **PDF**, the **`.txt`** or the **`.md`**
  the material actually came as. **Add a file** offers **Choose a photo** or **Choose a file**, and
  each kind opens the way it is meant to be read: a picture full width, a PDF with all its pages and
  proper zooming, an ASCII tab fixed-width and unwrapped so the strings line up, and your Markdown
  notes wrapped like prose. Red Moon copies whatever you attach, so it stays even if you delete the
  original — pictures are shrunk on the way in, documents are stored exactly as they arrived, and
  anything over 25 MB is turned away with a reason. Tap one and it opens **inside** Red Moon: a file
  is the one kind of reference that doesn't take you out of the app mid-decision. Once you've picked
  one, the same **Name** and **Note** a link gets open over it — with the file itself at the top, so
  you can see what you're naming — and that name is what VoiceOver reads. Both are optional and the
  way out is **Skip**, because the file is already in; if the right words turn up later, hold the row
  and choose **Edit details**. Five files per thing, and links stay uncapped. Nothing is
  scanned, no text is recognised, nothing is uploaded, and Red Moon never asks for camera access.
  Deleting one gives the space straight back, **Settings ▸ Your data ▸ Storage** counts *Reference
  files* as its own line, and your export carries them.
- **You can take a copy of everything out.** A new **Settings ▸ Your data** holds **Export**: one tap
  prepares a zip of everything you have built — songs, loops, markers, exercises, chords, routines,
  goals, your whole journal and your practice history, plus the audio of your recordings — and hands
  it to the share sheet, so you can keep it in Files, iCloud Drive or anywhere else. *Include
  recordings* starts on, because your takes are the one part nothing can rebuild; turned off you get a
  small file that still describes every take, its notes and its moments. The size is shown before you
  start and exactly after it finishes. Nothing is uploaded — the file is written on your device and
  where it goes next is entirely your choice. Red Moon can't read an archive back in yet, so this is a
  copy for you to keep rather than a restore. The **Your data** row also shows how much space your
  songs and recordings are using.
- **You can see what Red Moon is using, and reclaim what it shouldn't be.** **Settings ▸ Your data**
  now shows your songs, recordings and practice data with a total, measured the same way iPhone
  Storage measures it. **Reclaim space** removes audio left behind by songs and takes you already
  deleted, and tells you how much it freed. **Keep songs in backup** is a new switch, on to start
  with — exactly how it has always worked — that you can turn off to make device backups much
  smaller, at the cost of having to point each song at its file again after a restore. Your
  recordings are always backed up.

- **The app can tell you when it crashed, and you can tell us.** iOS has always kept a record of any
  time Red Moon crashed or froze; **Settings ▸ Help & About ▸ Diagnostics** now shows it to you — the
  last five, with the date, what iOS called each one, and the build it happened on. It stays on your
  device and is never sent on its own. One switch, **off unless you turn it on**, adds a single
  readable line about it to your next support message, so a problem you report arrives with something
  to go on. No call stacks and no logs, and the contact form still shows you everything it attaches
  before you send. iOS hands these over about once a day, so something that just happened won't be
  there yet.

### Changed
- **Home is a screen again, not a menu.** The five destinations — **Practice**, **Metronome**,
  **Song library**, **Journal** and **Toolkit** — are now tiles, two to a row, still under the
  headings they were already grouped by. Each keeps its own colour, which is how you
  find it without reading. The one-line descriptions have gone with the full-width rows they sat on:
  they were worth reading the first week and were taking up the room every launch after. VoiceOver
  still reads every one of them, so nothing has been lost from the spoken screen — and before you
  have added a song, the **Song library** tile still says `Add a song to get started`. What you get
  back is height: they take three rows where they took five, and that is what paid for
  the new **This week** strip sitting above them.
- **The Journal tile is easier to pick out in light mode.** Its gold was so pale it was almost the
  background — fine on the old full-width rows, which had edges and two lines of text to give them
  away, and not fine on a tile whose colour is most of what makes it a tile. It is a deeper gold now.
  Dark mode is unchanged.

### Fixed
- **The metronome's automator can be used with VoiceOver.** Its three number rows — how much the
  tempo climbs, how often, and what it climbs to — were built from a pair of unlabelled `−`/`+`
  glyphs either side of an unlabelled field, so a screen-reader user met six buttons that announced
  themselves as "plus" and "minus" and three editable fields that said nothing at all. Every one of
  them now says what it changes: *Increase the interval*, *Decrease the target tempo*, and so on.
- **Naming a loop, a routine, a goal or a session now says what you are naming.** Four text fields —
  loop and marker names, the routine name, the goal name, and a session's description — announced
  only what was already typed in them, with nothing saying what the field was for. The visible
  *Name* beside each one is a separate piece of text and was never attached to the field; the
  placeholder that would have named it disappears the moment you type. They are labelled now.
- **The metronome's TAP buttons keep their word at large text sizes.** At the accessibility text
  sizes the two buttons either side of the tempo slider were rendering as a bare `…` — the label had
  been squeezed out of a fixed-width box, leaving two identical unreadable controls at exactly the
  size where reading matters most. They now grow with the text.
- **The beat-marking hint no longer opens by reading out a symbol's filename.** The small numbered
  glyph beside *Play and tap the 1* was being announced as "one dot circle" ahead of the sentence
  that explains it. It is decorative — the sentence says the whole thing — so it is silent now.
- **The metronome no longer offers the same button twice to VoiceOver.** There are two **TAP**
  buttons, one either side of the tempo slider, so you can tap the beat with whichever thumb is
  free. That is a reason for eyes and hands, not for a screen reader, which simply heard the same
  control announced twice with nothing to choose between them. It is announced once now; both are
  still there, and both still work.
- **The main button on a practice run no longer clips its own words at large text sizes.** The
  filled pill every run screen is built around had a fixed height, so at the larger accessibility
  text sizes its label was cut off — on the one control the screen exists to offer. It grows with
  the text now. Nothing moves at the default sizes.
- **An archive written by an older build still opens.** One field in the export format — the name of
  a picture attached to a reference — was written in a way that would have made a backup taken before
  it existed fail to load *in full*, rather than just loading without that one detail. Nobody has
  such an archive, because export has not shipped, and now nobody can get one.
- **The Loop controls cheatsheet no longer cuts off its last line.** Tapping `Loop controls` on the
  song player opens a nine-row summary of the gestures, and the bottom row — **Follow** — was being
  sliced through the middle by the edge of the panel, with nothing on screen to say there was more.
  It scrolls now, so every row is reachable however long the list gets and however large you have set
  your text size.
- **Search in the Journal now finds accented words.** Searching *Andalusian* found nothing if you
  had written it *Andalusían* — the Journal was one of two screens that matched letters exactly
  while the rest of the app ignored accents. Every search field in Red Moon now answers the same
  way, so what you type finds what you meant on whichever screen you happen to be standing on. The
  Journal's search still narrows with each word you add, and adding a block to a routine still shows
  nothing until you type something.
- **Turning on the trial reminder no longer switches itself back off.** iOS asks about
  notifications **once, ever, for the whole app** — so if you had already said no to it anywhere,
  the paywall's *Remind me before the trial ends* toggle flipped straight back off, silently, with
  nothing said about why. It now stays where you put it, tells you notifications are off for Red
  Moon, and offers a way through to iOS Settings. The in-app trial countdown was never affected and
  still isn't.
- **A picking pattern can start on any finger now.** The finger row would never let you delete the
  first finger, so every generated run in the app began on your index finger — a descending
  G♯-G-F♯-F could only be typed as 1-4-3-2-1. Backspace now clears the row completely, and a new
  **⇄** flips the whole pattern end-for-end in one tap. *Coming back* explains itself in your own
  fingers instead of always saying "4-3-2-1".
- **Deleting a song now deletes its audio too.** Until now the copy Red Moon keeps was left behind
  forever, so a library could take up far more space than it appeared to. *Reclaim space* clears out
  anything left behind by earlier deletions.
- **A song with missing audio now says which of the two things happened** — an old song whose link to
  your file broke, or a copy that has gone from the device — instead of always claiming the first.
  The Audio line in a song's details had the mirror problem and could report a file that wasn't
  there; it now says *Missing*.

### Changed
- **The transport's skip buttons work inside a loop now, and mean one thing everywhere.** The two
  buttons either side of play used to change jobs depending on whether a loop was running: on the
  full song they moved you back and forward by a few seconds, but the moment you armed a loop they
  became loop navigation — rewind restarted it, a second tap on rewind left for the previous loop,
  forward left for the next one. So the move you make most while working a passage, nudging back a
  few seconds to take the run-in again, was missing from the one place you do it, and an impatient
  second tap threw you out of the loop entirely. They are now **−N / +N seconds in both states**,
  and inside a loop they move you around **inside that loop** — a skip toward the end stops at the
  end and keeps looping, so nothing you tap can disarm the loop by accident. Hold either button to
  change how far it jumps, as before. Moving between loops is a tap on the loop's row in the **Loops**
  panel, which is where loops are; restarting one is a tap on where it starts.
- **Across now shows you the strings.** Choosing how far a picking run travels was two dropdowns and
  an arrow that never moved. It is now the neck itself: tap a string to move the nearer end of the
  run, tap an end again to narrow it to that one string, and **⇄** sends the run the other way. The
  span you have chosen is filled in, so you can see how much of the neck a run crosses instead of
  reading it off two labels.
- **"Progress" is now the "Practice log", and it is no longer hidden in a menu.** The screen counting
  up your minutes, days and tempos is renamed: *progress* names a direction, and this screen is built
  never to say one — a quiet week is drawn as a quiet week, and a title promising progress turned that
  into a verdict. It is a record of the work, not a mark for it, so it is called a log.
  It also moved out of the journal's **⋯** menu onto a **Practice log** row above the timeline, one tap
  in instead of two. It stays free, like the rest of the journal.

### Fixed
- **A routine you were only reading could be rearranged by accident.** Holding a block on a saved
  routine's read-only screen and letting the finger drift reordered it — permanently, with no Edit
  session to cancel out of and nothing on screen to say it had happened. Reordering now answers to
  the same gate as removing a block: **Edit**, where the drag handles are. A generated session you
  are still reviewing is unchanged, since that screen is editable by design.

### Added
- **A routine block can record you.** Turn on **Record this block** — **swipe a block right** in the
  routine's list, or open it and use the switch — and the take starts when the block does and ends
  with it. The block's finish screen offers it back with a **Listen** button. It is per-block on
  purpose: one drill is worth hearing again, the warm-up before it usually isn't, and a whole session
  recorded is a folder nobody opens. Blocks set to record carry a small waveform badge in the list.
  **Ear-training and improvise blocks can be marked too** — they could always record from their own
  screens, but only if you remembered to arm them mid-session; marked, the take starts with the
  backing track, and their record ring is still there if you change your mind. **Your own practice**
  blocks are the one kind that stays live-only: there is no start for a take to begin with, so they
  keep their start/stop button. The take is saved against the exercise or loop you played, not the
  routine, so it survives if the routine is deleted.
- **Routines can be sorted and searched.** The one library in the app still stuck in a fixed order
  now sorts four ways — **Recently Added** (where it starts, and where it stays until you change
  it), **Name**, **Last Practised** and **Length** — with **Order** to flip any of them. A routine
  you have never run sorts to the *end* of Last Practised rather than the front: it has no date, and
  treating "never" as "longest ago" would be claiming something about practice that never happened.
  There is no *times practised* key, deliberately: the count is a fact worth reading on a row, and
  ranking your library by it would be a league table of your own habits.
  **Search** matches a routine's name **and** its description, so a word you only ever wrote in the
  prose — the week of a course, who a session is for — still finds it.
  Each row now also states **roughly how long the routine runs**, off to the right — because a list
  you can order by length should be a list you can *read* the lengths off. It is the same estimate
  the routine states on its own screen.
- **A routine can say what it is for.** Routines gain a **Description** — the thing that never fitted
  in the name. *"Ten minutes before a lesson."* *"The bits of the week 3 sheet that actually needed
  work."* *"Warm up cold, and don't skip the rests."* It sits above **Where you learned it**, which
  says where the session came *from*, and behind the same **Edit** gate as everything else on that
  screen: read it any time, change it with Edit, keep it with **Save**. A routine you haven't
  described shows nothing at all rather than a standing note about a field you haven't filled in.
  The starter **Morning Routine** arrives with one, so the field shows up as something routines have
  rather than something you have to find.
- **A take is something you can move around in now.** Tap a recording anywhere but its **▶** and it
  opens on a screen of its own: the take drawn as a waveform you can drag to move the playhead or
  tap to jump to a point, ten-second skips either side of play/pause, and what the take runs to and
  what it is costing you on disk.
  **Trim** cuts it down to the part worth keeping — drag a handle to each end, press play to hear
  just that part, then commit. Trimming rewrites the recording and gives the space back, so it
  cannot be undone: it asks first and tells you how much is going, and it refuses when you have not
  actually moved a handle. If it fails for any reason the take is left exactly as it was.
  **A note** goes on the take too — what the playing was like, what to change next time. Takes that
  have one show a small marker in the list. The note lives with the take and is not a Journal entry:
  it does not appear in the timeline and Journal search does not match its words.
- **Notes you can pin to a moment in a take.** The take's own note says what the whole thing was
  like; a **moment** says what happened *there*. Play to the bit worth remembering, press **Add note
  here**, and it lands on the spot the playhead was at — a gold pin on the waveform and a row in a
  **Moments** list underneath. Tap a row's timecode to play from that point, tap the rest of it to
  edit the words, hold it for play/edit/delete.
  Trimming keeps them honest: moments inside the range you keep **move with the audio** and go on
  pointing at the same playing, and moments outside it are removed with the part you cut — their
  pins dim while you drag the handles, and the confirmation now says how many are going as well as
  how much audio. Like the take's own note, a moment stays on the take's screen: it is not a Journal
  entry and Journal search does not match its words. A take with a note, a moment or both shows the
  small marker in the list.
- **A routine now remembers.** Open a saved routine and it tells you three things it never used to:
  roughly **how long** it is, **when you last practised** it, and **how many times**. All three come
  from the practice log you were already building by running it — nothing new is recorded, and
  nothing about it is scored. There is no target, no percentage and nothing that notices a gap: a
  routine you have never run says **Not yet** and leaves it there.
  A run counts as **one practice**, however many blocks it has — a routine of six exercises done in
  one sitting is one, not six. Two runs in the same half hour also count as one; a morning and an
  evening count as two.
  The **estimated length** used to disappear the moment you saved a routine, which meant the one
  number you'd want when choosing between them was missing from every routine you'd kept. It stays
  now.
  The **Routines list** carries it too: *4 blocks · 2 rests* on one line, and *Practised 11 times ·
  3 days ago* underneath, so you can compare without opening each one. A routine you haven't run
  simply doesn't carry that second line. The row also stops calling them *units* — the rest of the
  app has always called them blocks.
- **A note on a link.** **Where you learned it** links gain an optional **Note** — what you actually
  took from the source, rather than what the source is. *"The down-up bit starts about four minutes
  in"*, *"only the chorus voicings are useful"*. It shows under the site on the link's own row, so
  you see it while you're deciding what to practise, and it works on exercises, songs, loops and
  routines alike.
- **Hold a saved link for Edit and Delete.** Editing one used to be reachable only by swiping the
  row, which nothing told you about — so a link you'd named badly, or wanted to add a note to, was
  effectively stuck. Holding it now gives you the same menu every other list in the app does.
  Swiping still works. Deleting a link is immediate rather than undoable, and takes nothing with it.
- **Long-term goals.** A second kind of goal, in **Practice ▸ Long-term goals**: a standing outcome
  you're working toward — playing a particular song end to end, getting your picking faster — that
  keeps steering sessions until you mark it met, instead of being re-stated every time you plan.
  The list is **ranked**, and the rank does real work: the higher a goal sits, the harder it pulls
  when a session is built, and because a short session only has room for a few things, moving a
  goal up changes what you are actually handed. Goals you set for *today* still come first. You can
  keep ten.
  **There is no deadline, and nothing counts down.** A long-term goal has no date on it at all, so
  there is nothing you can be late for — that is the point of it, not an omission.
  Progress carries a read-only echo of the list, showing each goal's skills and when you last
  practised something serving it. No bars, no percentages, no "3 of 5 covered".
- **You choose which goals build a session.** Today's session gains a **Build from** control —
  **Both**, **This session** or **Long-term** — and shows your ranked long-term list underneath, so
  the screen accounts for everything Generate is using instead of quietly consulting a list you
  can't see from there. Picking one kind hides the other, so you are only ever looking at the goals
  in play. It resets each time, like *Away from your instrument*.
- **Clear this session's goals** — one action to empty the short list, with a confirmation. It
  leaves your long-term goals, your met goals and your practice history alone.
- **Six more starting points for a goal**, covering ground the original four didn't: tightening your
  timing, cleaning up chord changes, training your ear, learning the fretboard, strengthening your
  fretting hand, and writing your own music. And a **Something else** row that skips the starting
  points and opens the full skill catalogue, for when none of them is quite what you mean.

### Changed
- **The demo song is now *Slow Bend* by *Jack Trader*.** The song behind **Try the demo** on an empty
  library used to present itself as *Little Wing* by Jimi Hendrix, from *Axis: Bold as Love*. Its
  audio was always a generated arpeggio — nothing was ever reproduced — but a real musician's name
  and album carried as demo content in a released build is a claim we should not be making. Its
  loops (**Verse riff**, **Chorus bend**) and markers are unchanged. A demo song already added to
  your library keeps the name it was given.
- **The planner's `Goals` section is now `This session`.** With two kinds of goal, the old heading
  no longer said which one it meant. Adding one reads **Add a goal for this session**.

### Fixed
- **The Add a link sheet's address field had no way off the keyboard.** It accepts multiple lines,
  so Return added one instead of dismissing. Every other text surface in the app carries a checkmark
  for exactly this; this one had been missing since the feature shipped.
- **Editing a chord progression no longer forgets the key you set.** Every edit — adding a chord,
  removing one, swapping one, changing how long it is held — rebuilt the progression without its
  key, so the Roman-numeral badges silently went back to reading against whatever chord happened to
  be first. A progression you had set to G major re-lettered itself the moment you touched it. The
  key now survives every edit, so those badges may read differently from today on a drill whose key
  was set and then edited — differently, and correctly.
- **Raising your command tempo no longer quietly retires a drill.** Rating something **5** on the
  completion screen and accepting the offer to raise your command tempo used to do two things at
  once: record the 5, and move the drill to a faster tempo it had never been rated at. The 5 then
  sent the drill to the back of the queue for planned sessions, so it stopped coming round. Now a
  rating remembers the tempo it was given at, so a raise leaves the drill competing for a slot
  again — and your rating is never rewritten, only marked as describing a speed you have moved
  past. Rating something 5 and *declining* the raise still parks it, as before.
- **A journal note on an exercise now records your mastery rating.** It always recorded the command
  tempo; the rating beside it was dropped, so an exercise entry was a less complete record than a
  loop entry written the same minute. Notes written before this fix are left as they are rather than
  back-filled with a rating from today.

### Added
- **Chords in a progression can be moved.** Every chord row now carries an up and a down arrow, so a
  progression you built in the wrong order is a couple of taps to fix instead of a delete and a
  rebuild. The arrows sit on the row rather than behind an edit mode — reordering is usually a
  repair, and a repair wants the control already there. ADR 0172.
- **The exercises and songs you've linked are now something you can follow.** Both sides listed the
  link and then left you to go and find the other thing by name. Tapping a drill under **Exercises
  for this song** now opens its run screen, and comes back to the song when you're done. Tapping a
  song under **Songs** on a drill's ⓘ sheet opens it in the player. That one waits until leaving is
  safe: it is there while you are setting a drill up, and stands down once the drill is running or
  when it is a block inside a routine, where opening a song would strand what you were in the
  middle of. ADR 0172.
- **Hold the BPM in the song player to take that tempo with you.** The number on the speed bar used
  to be something you could only read. Hold it now and it goes where you need it: to the metronome,
  which opens already set to it, or into a new exercise, which starts at it and arrives linked to
  the song you took it from — in the song's own time signature. What it carries is what you can
  see, which is the song's tempo *at the speed you have set* — so a 200 BPM solo at quarter speed
  carries 50, the tempo you are actually playing. The tempo editor is unaffected but now has one
  handle instead of two: hold the metronome button beside the number, which is the one that badges
  itself when a song has no tempo yet. ADR 0170.
- **A mastery rating now shows the tempo you gave it at** — *Rated at 85%* under the rating in the
  loop edit sheet, *Rated at 90 BPM · 8ths* on an exercise. Move the command tempo past it and the
  line says so, so an old 5 can't be mistaken for a claim about where you are now.
- **The metronome's BPM can be typed.** Tap the big number and a keypad opens: 96 to 138 is one
  entry rather than 42 taps of **+** or a slider you can't land a specific number on. The other
  three ways in — the steppers, the slider and TAP — are unchanged, and a value outside 30–300
  snaps back to the nearest end of the range rather than being refused. The same field the tempo
  automator and the practice run setup already used.
- **Exercises, songs, loops and routines can now say where you learned them.** A **Where you
  learned it** section on each one holds links out to the lesson, tab page, course or teacher's
  write-up the thing came from — paste an address, name it if you want, tap it to open it in its
  own app. Routines get this too, which is the point: a course belongs to a *session*, not to a
  single drill, and until now a routine built around week 3 of something had nowhere to say so.
  Links never appear on a run screen — a link you tap mid-session is a session you've left — and
  Red Moon never fetches anything from them: no titles, no thumbnails, no requests. Deleting the
  exercise, song, loop or routine deletes its links with it (unlike notes and takes, which
  outlive what they were about). ADR 0167.

### Changed
- **Help now describes both halves of the app, not just the loop.** "What is Red Moon Practice?"
  and "Where do I start?" both ended by saying the loop was the whole app in miniature and
  everything else was a way of doing more of it. It isn't: the loops you save become blocks in a
  routine you press play on, and that session half is half the reason the app exists. The looping
  answer still comes first — it's what you do on day one — but it now says what happens to a loop
  tomorrow instead of implying there is nothing else. The manual's opening page and the App Store
  promotional text say the same thing; the reasoning is in `docs/positioning.md`.

### Fixed
- **Ear training and improvising outside a routine now count towards your practice stats.** Both
  modes have always logged their minutes when played as a block inside a routine — but the same
  screens reached on their own, from a loop's settings sheet or from the Loops library, recorded
  nothing at all. Time spent humming a line back or jamming over a section went missing from
  Progress: no minutes, no run, and no day marked as practised. The writer call now lives on the
  part of the screen both routes share, so every way in logs the same way. Runs already recorded
  are unaffected; nothing lost before this can be recovered.
- **Closed-beta testers were meeting the paywall instead of the app.** TestFlight builds grant Pro
  outright so the round can study practice rather than a purchase decision, but the grant asked
  `AppTransaction` for the environment — an `async` read that needs the network when nothing is
  cached, which is exactly the first launch after an install. Three failures came out of one
  cause: the Home gates painted locked until it landed, the read was awaited *ahead of* the
  ordinary entitlement scan so a stall delayed the whole app's answer, and a single failure
  latched the grant off for the rest of the launch with no foreground refresh able to recover it.
  The grant now resolves synchronously from the receipt path before the first paint, needing no
  network, no App Store sign-in and no verification; the `AppTransaction` read stays as a second
  opinion that can only grant, off the critical path, and latches only on a conclusive answer.
  Settings ▸ Red Moon Pro carries a one-line beta diagnostic for the rest of the round.
  Unreachable from an App Store build, which carries a receipt named `receipt`, not
  `sandboxReceipt`.
- **Two more places the app called itself Pocket, and a lint so there is no third time.** The
  reference-link editor's footer and its rejection message both used the internal name. The footer
  was caught by opening a screenshot; the rejection message only appears after a failed save, so
  nothing would have shown it. A SwiftLint rule (`internal_name_in_user_copy`) now fails the build
  on the word *Pocket* inside any user-facing string literal in the app target — the check the two
  earlier fixes needed and did not have.
- **The app calls itself Red Moon in the two places it used to call itself Pocket.** *Pocket* is the
  internal name — the Xcode target and the bundle id — and it had leaked into two pieces of shipped
  copy, both on the freeform drill: the template picker's one-liner ("anything Pocket doesn't
  cover") and the footer under the instructions field. Found while writing the user manual, whose
  rule is to quote the app's own words; a manual cannot quote a name the product does not go by.
- **Tap tempo now reads your last few taps instead of every tap since you started.** It averaged
  the whole tapping run, which failed three ways on hand-played material: tapping a passage that
  drifts from 89 to 93 BPM returned about 91 — right at neither end — the shaky taps you make
  while finding the pulse never left the average, and the longer you tapped the less each new tap
  could move the number, so "keep tapping until it settles" froze it instead. The reading is now
  taken from the last twelve gaps, with a fumbled tap (a double-tap, a missed beat, or just a
  mistimed one) dropped rather than averaged in, so it follows the section you're actually
  tapping and re-converges if
  you change tempo mid-run. Applies both to setting a song's BPM and to the metronome's TAP
  buttons. On a perfectly steady track the reading is fractionally noisier than before — the
  trade that buys the rest (ADR 0166).
- **All-time on Progress can no longer read as less than the month above it.** Time played was
  rounded to the nearest minute for the week and month, but the all-time headline floored the raw
  seconds into whole hours and dropped the remainder — so a first month totalling 1h59m50s showed
  "120 minutes" for August and "1 hour" for all-time, on the same runs. All three tiers now speak the
  same rounded minutes, and past an hour the headline keeps the remainder ("2 hours 55 minutes")
  instead of discarding up to 59 of them. The screen still never claims an hour that wasn't
  practised; it can now round up by at most half a minute, which is what the other two tiers have
  always done.

### Internal
- **The closed-beta Pro grant is gone.** Through the 2026-08 TestFlight round a build running in the
  StoreKit sandbox was entitled to Red Moon Pro outright, so invited testers could study the practice
  loop rather than a purchase decision. That path is now removed in full — the receipt probe, the
  `AppTransaction` confirmation, the diagnostic line in **Settings ▸ Red Moon Pro**, and `betaGrant`
  as an input to the entitlement decision — ahead of the next App Store submission. Nothing but a
  real StoreKit entitlement (or a Debug override, which cannot exist in a shipping build) unlocks Pro.
  Side effect worth naming: this removed the app's only use of `AppTransaction`, a **network read
  that ran on every production launch** for the sake of a beta convenience.

## [1.2] — build 4, cut 2026-08-12 for the closed beta

Distributed to the eight invited testers via TestFlight, not to the App Store. Two things
are true of this build and no other: it grants Red Moon Pro outright in the StoreKit
sandbox (see **Internal**, and the `TODO(beta)` that must come out before the next
submission), and it ships without the paywall-cadence rules of ADR 0156 or the guided
walkthrough of ADR 0149 — both deferred past v1.2, so the round studies the practice loop
rather than either of those. See `docs/plans/beta-testing-plan.md`.

### Changed
- **The song player's settings are now a hold away from the song player.** Which side the loop button
  sits on, whether the whole-song strip and the marker labels show, and what pinch-to-zoom holds
  still — all four describe the screen you're looking at, and all four used to mean leaving that
  screen, crossing the app to Settings, flipping a switch you could no longer see the effect of, and
  coming back. **Hold "Loop controls"** — the line just under the speed bar, beside Follow and Grid —
  and the same four switches open over the waveform, so you can watch the minimap appear as you turn it
  on. Tapping it still shows the gesture cheatsheet it always did. They're still in **Settings ▸ Song
  player** too — the hold is a shortcut, not a hiding place — and it's one set of switches either way:
  change them from any song and every song follows. Nothing moved, nothing was reset.
  See `docs/decisions/0163-settings-where-you-are-using-them.md`.
- **Settings is now a short list you can read, not a scroll you have to hunt through.** It had grown
  to thirteen sections in one flat page, in the order the features happened to land — Appearance near
  the top and the single animation toggle nine sections below it, Privacy wedged in the middle of the
  practice settings, five separate sections carrying one row each, and the subscription tucked
  thirteenth, below the exercise animation. It's now nine rows that each open their own screen: **You**
  (your name and what you play, previously split across two sections), **Red Moon Pro**, then
  **Appearance**, **Sound & feel**, **Practice**, **Routines**, **Song player**, and finally
  **Privacy** and **Help & About**. Each row shows what it's currently set to — *Appearance · System*,
  *Sound & feel · Wood block* — so most of the time you can see the answer without opening anything.
  **"Transport" is now "Song player"**, which is what it actually is. Nothing was added, removed or
  reset: every setting keeps its value and its behaviour, and you'll find them all where the name says
  they are. See `docs/decisions/0162-a-setting-you-can-find.md`.
- **Choosing a metronome click now plays it.** The sound list had a play button at one end of each row
  and a tick at the other, and tapping the row itself — the obvious thing to do — silently selected a
  sound without letting you hear it. Now one tap does both: it picks the click and plays two bars of
  it, so you always hear what you just chose. The row you've chosen is washed in the metronome's own
  colour rather than marked with a small tick, and the play control no longer renders in a stray
  system blue that belonged to no part of this app.

### Added
- **Contact Support now writes to us from inside the app.** The row in Settings ▸ About used to be a
  `mailto:` link, which on a device with no Mail account configured did *nothing at all* — no error,
  no sheet, no sign it had failed. It now opens a form: your email, your message, Send. It works
  whether or not Mail is set up, and when it can't send it says so instead of failing in silence,
  keeping every character you typed so a dropped connection doesn't cost you the message. Three
  details go with it — the app version, your iOS version and your device model — and they are
  **printed in the sheet above the Send button** rather than attached out of sight, because the only
  honest way to send something is to say you're sending it. Nothing from your library ever goes:
  not your songs, your recordings, your notes or your artist name. The support address still sits as
  plain, copyable text in the Help & FAQs answer, and matters more than before: if a send is refused
  outright, that's where the error points you. See
  `docs/decisions/0161-a-message-you-can-actually-send.md`.
- **A journal note written at the metronome now records the metronome.** The pencil in the
  metronome's toolbar used to write the same blank standalone note the Journal space's ＋ does, so
  "finally clean here" came back weeks later without saying what it was clean *at*. The note now
  carries the click it was written to — tempo, time signature, subdivision and any click
  withdrawal — and reads it back on the feed as `96 BPM · 4/4 · ♫ · gentle withdrawal`, captioned
  **Metronome** so it can be found by searching for one. The snapshot is taken the moment the pencil
  is tapped, so a ramp climbing behind the sheet doesn't change what the note says, and the
  withdrawal recorded is the one actually sounding rather than the one selected. Notes written at
  the metronome before this stay as they were — nothing recorded where they came from, so there is
  nothing to recover. See `docs/decisions/0160-a-note-at-the-metronome-records-the-click.md`.

### Internal
- **Closed-beta builds grant Red Moon Pro without a purchase.** TestFlight builds run against the
  StoreKit sandbox, and are Release builds — so the DEBUG-only entitlement override doesn't apply
  and every invited tester would otherwise meet the launch paywall on each cold launch, with
  Practice, the library and the planner locked. Builds in the sandbox environment are now entitled
  outright, so the beta studies the practice loop rather than a purchase decision. An App Store
  download reports the production environment and is unaffected. **This is temporary and must be
  removed before the next submission** — `TODO(beta)` in `StoreManager` is the grep target. The
  `fastlane beta` lane now distributes externally to the "Closed Beta" group.
  See `docs/plans/beta-testing-plan.md` and `docs/beta/user-guide.md`.

### Added
- **Chord drills work on bass.** A Chords exercise created for bass now draws a **four-string** chord
  box and offers shapes a bassist actually plays — root and fifth, root and octave, the major and
  minor tenth, and two three-note shells for further up the neck — each slid to any root you pick. The
  guitar catalogue stands down when you're on bass: no barre forms, no triads, no six-string open
  shapes, and your saved chords are filtered to the instrument you're writing for. Note names, root
  markers and Hear all read in bass tuning rather than a guitar's. Strumming and Chords & Strum aren't
  offered for a bass drill — a down/up strum lane isn't a bass technique — and anything you already
  made under them is untouched and still runs. See ADR 0164.

### Fixed
- **The "My song stopped playing" answer in Help described the old behaviour.** It said Red Moon links
  to your audio file where it lives rather than copying it, and told you to re-import — but importing
  has copied the audio into the app since 1.1, and re-importing would make a *second* song and leave
  your loops and markers on the first. It now says what actually happens: the copy is yours, moving or
  deleting the original doesn't affect it, and a song that does go missing is fixed with Find the
  file, which keeps everything attached to it.
- **Choosing Bass when you create an exercise now actually gives you a bass neck.** The Guitar/Bass
  control on the New exercise screen was being ignored: whichever instrument was set in Settings ▸ You
  won every time, in both directions — set to Guitar, a drill you created as Bass still drew six
  strings; set to Bass, one you created as Guitar drew four. It affected every fretboard drill —
  scales, arpeggios, warm-up, picking, legato, and the draw-your-own canvas — and the drill was saved
  against the wrong instrument too, so its notes and root markers were named in the wrong tuning
  afterwards. The control now decides the drill, and Settings does what it always claimed to: sets the
  one the screen *opens* on. Exercises you already made are untouched. See ADR 0116.
- **Play at the very end of a song plays it again instead of nothing.** With the playhead parked on
  the last frame — scrub to the far-right edge of the waveform, or skip forward inside the last few
  seconds — pressing play lit the transport and ran the playhead over silence, because there was no
  audio left ahead of it to play. It now rewinds and plays from the top, the same thing that happens
  when a song reaches its end on its own. Looping was never affected.
- **Filtering by two collections no longer shows nothing.** Ticking a second collection used to
  *narrow* the list to songs filed in both at once — which, since you generally put a song in one
  collection, meant an empty library. Ticking two now shows you both, which is what picking two
  things has always meant everywhere else. See ADR 0159.

### Changed
- **Exercises now animate by default.** The walking highlight — the one that walks a scale along the
  fretboard, or the strokes along the strum lane, in time — shipped switched off, so a new player
  built a drill, ran it, and watched a static board with no reason to suspect it could move. It is
  on out of the box now. Reduce Motion still turns it off everywhere, and the Settings toggle is
  where it always was, so anyone who wants the board still has one tap. **If you have already
  turned it off yourself, it stays off** — only players who never touched the row move. One
  knock-on: "Watch", the play-it-once button, now hides by default, because the board it exists to
  substitute for is already walking. See ADR 0157.
- **The Toolkit card on Home now mentions the tuner.** It said "Your chords & a music glossary",
  which stopped being true when the tuner moved in — so the most useful thing in there, free forever
  and needing no song or library, was sitting behind a card that didn't name it. Now reads
  "Tuner, your chords & a glossary".
- **The metronome's ramp button says "Start ramp".** With the tempo automator switched on the screen
  showed two ▶ Start buttons, and nothing on screen said which was which. They do different things —
  one starts the ramp, one starts the plain click — and now the labels say so.

### Added
- **You can write a note that isn't about anything in particular.** Every note you could write used
  to belong to something — a loop, a drill, a session — so a thought like *"strings are dead,
  restring before Thursday"* or *"ten minutes tonight, that's all there was"* had nowhere to go. You
  either lost it or filed it under whatever drill happened to be on screen, where it sat next to a
  tempo it had nothing to do with. Now there's a **＋** in the Journal that writes a note straight to
  your journal, attached to nothing. It's also in the **Metronome**, since practising to a click
  isn't a drill either. These notes save no tempo and no mastery — there's nothing for them to be
  about — and they're free forever, like the rest of the Journal. Progress and the sort order have
  moved into the **⋯** menu to make room. See ADR 0155.

### Added
- **You can point a song at a different file whenever you like.** Song details now has an **Audio**
  section showing what the song is playing and a **Replace audio file…** button. Previously this
  repair only appeared when a song's audio was missing — which meant that if you ever linked a song
  to the *wrong* file, it played happily and there was no way back, short of deleting it and losing
  every loop, marker, take and note attached to it. Now you can just point it at the right file.
  Everything you've built on the song stays with it, and you'll still be warned if the new file is a
  different length from the old one. Reachable from the library (hold a song → Details) and while
  practising (hold the song title). See ADR 0152.

### Added
- **You can correct the 1 partway through a song.** A song has one tempo and one starting point,
  and the beat grid is drawn evenly from them — which fits anything played to a click, and doesn't
  fit a band or a producer who played to feel. On those tracks the grid is right on average and
  wrong locally, so the metronome slides out of time with the music and then back in again. Now,
  when it drifts, you can set the 1 again at the point where it's wrong: the grid re-locks from
  there, the bar lines restart with it, and the 1 you set earlier stays where it was. Set as many
  as the song needs. The downbeat bar shows how many corrections a song is carrying and lets you
  clear them (undoably), and **Move the 1** is still there for when the original was simply in the
  wrong place. This doesn't make one tempo per song correct — a track that speeds up throughout
  will still want marking as you work through it — so the tempo sheet and Help now say so. See ADR 0154.

### Fixed
- **The practice screen no longer bogs down when you open settings while a song is playing.** Opening
  loop settings or song details mid-playback made the whole screen sluggish, and the tempo sheet was
  the worst of it — switching from **Tap** to **Manual** fought the keyboard on its way in. The cause
  was the practice screen redrawing itself in full on every single frame of the playhead's travel,
  which meant every open sheet was being rebuilt 120 times a second along with it. Now only the two
  things that actually show a moving playhead — the waveform and the minimap — redraw at that rate.
  The beat grid is worked out once when the tempo or the 1 changes rather than continuously, and the
  edit sheets no longer read your entire library of loops, songs or exercises just to appear.
  Playback keeps running while you edit, as before; scrubbing and the transport should feel lighter
  too, since they were paying the same cost.

### Changed
- **Your recordings and notes now survive the thing they were made against.** Deleting a loop used
  to delete every take you'd recorded over it and every note you'd written about it, without saying
  so — and the Undo toast only ever named the loop. That was backwards: a loop is two points on a
  waveform and an exercise is a set of instructions, both of which you can recreate in a minute,
  while a recording of you playing on a particular evening can't be made again at all. Deleting a
  loop, exercise or song now leaves your takes and notes exactly where they are, in the Journal,
  still labelled with what they were recorded against — the caption just stops being a link once
  there's nothing left to open. Deleting a take or a note is now something only you can do, by
  holding it in the Journal as before. See ADR 0151.

## [1.1] — build 3, submitted 2026-08-07 (rejected 3.1.2, resubmission pending)

> Rejected on **metadata alone** — guideline 3.1.2, a missing EULA link — with build 3
> itself unfaulted. The ASC "1.1" record still holds build 3 and goes back for review with
> corrected metadata on its own track; 1.2 below is the TestFlight beta and does not
> supersede it. Note the app is currently **off sale**: availability has to be re-enabled
> at approval or 1.1 ships invisibly.

### Added
- **Songs you import now belong to Red Moon, so they survive a new phone.** Until now the app kept a
  *reference* to your file wherever you keep it, which sounds tidy and fails badly: the reference is
  granted to one installation, so restoring your phone from an iCloud or Finder backup brought back
  every song, loop, marker and note — and played none of them. The library looked perfectly intact
  and was completely silent. Imports are now copied into the app's own storage, which rides along in
  your device backup, so a restored phone practises straight away. Songs imported before this update
  quietly adopt themselves the next time you open them. Moving, renaming or deleting the original in
  Files no longer breaks anything either. Your original is never moved or altered. See ADR 0148.
- **A song that can't find its audio can be pointed at the file again.** If a song does come up
  silent — one added before this update, after a reinstall, or because the file genuinely moved —
  the message now says what happened in plain words and offers **Find the file** right there. Pick
  it, and the song keeps everything: its loops, markers, takes, notes and practice history. Until
  now the only option was importing the file as a *new* song and losing all of that. If you pick a
  file of a noticeably different length, Red Moon says so — your loops were drawn against the old
  one — but it never deletes them for you. See ADR 0148 §6.

- **Help & FAQs, and a way to reach us from inside the app.** The Toolkit gains a fourth section:
  sixteen questions with answers that expand where you tapped them, searchable — and the search
  looks inside the answers, not just the questions, so hunting "Spotify" or "iCloud" finds the
  answer even when the question doesn't say it. Settings ▸ About opens the same screen, and gains a
  **Contact Support** row that writes us an email with your version number already filled in. Until
  now the app carried no support address at all; it was only ever on the website. The address is
  also printed in plain, selectable text inside the "how do I get help" answer, because a mail link
  does nothing on a phone with no mail account set up. Help lives in the Toolkit, so it's **free
  whether or not you subscribe** — help that arrives after the paywall is help that arrives too
  late. See ADR 0145.

### Changed
- **The microphone prompt now says "Red Moon", and mentions the tuner.** The permission sheet iOS
  shows the first time the app listens quoted us verbatim — and what it quoted was "Pocket uses the
  microphone…", an app name you have never seen, describing only practice recordings. The tuner
  listens too, and for most people it is the *first* thing that asks. The prompt now names the app
  you actually installed, covers both reasons, and says plainly that nothing the microphone hears
  is uploaded.

- **Red Moon now tells you it counts which features get used, instead of asking — unless you're in
  the EEA, where it still asks.** UK law changed in February 2026: first-party analytics used purely
  to improve the app no longer needs an up-front consent prompt, provided you're told clearly and
  can object just as easily. So outside the EEA and Switzerland the counting starts on, and the
  first-run setup says so in plain words on every screen — including the one you can Skip from,
  which is the point. **In the EEA and Switzerland nothing changes at all**: it's still off until
  you say yes. Either way it's the same one switch in Settings ▸ Privacy, it takes effect on the
  very next event, and **what is counted has not widened by a single thing** — no account, no
  advertising ID, and your playing, recordings, notes and song names still never leave your device.
  **If you already said "no thanks", you stay off. Permanently.** See ADR 0147.
- **One app, one price.** The free tier is gone. Red Moon Practice was going to launch with four
  exercises and one routine you could keep for free, and a paywall in front of most other taps —
  which is a lot of machinery to build a poor first impression with. Instead: **the Toolkit and the
  Journal are free forever** — tuner, metronome, chord and theory tools, the glossary, and your own
  notes, takes and progress, with no account, no trial and no expiry — and everything else is
  Red Moon Pro, which you try for a month before paying anything. **What you wrote and what you
  recorded is yours, and a lapsed subscription doesn't take it back.** Practice and your song
  library now show as locked rather than disappearing, so you can see what's there before deciding. Nothing about what the app *does* has changed, and nothing you
  make is ever held hostage: the entitlement is read live, so a lapsed subscription re-locks and
  re-subscribing unlocks instantly, with all your work intact. See ADR 0144.
- **The trial is a month, and the app reads the length from the App Store instead of claiming one.**
  The paywall used to say "14-day" in copy that had no way of knowing — if the real offer ever
  differed, the app would promise the wrong thing to a real buyer. It now says whatever the product
  actually offers, and checks eligibility for the plan you have selected rather than always the
  annual one.
- **The paywall wears the real Red Moon PRO wordmark.** The header used to be the crescent seal with
  "Red Moon Pro" set in Futura underneath — close to the brand, but not it: the tier word is meant to
  sit *quieter* than the name, and no font weight does that. It is now the designer's artwork, in a
  light and a dark colourway. The seal hasn't gone anywhere else — it still leads Settings, the
  artist-name prompt and the app icon.
- **The paywall leads with loops.** Its three value lines used to open on the exercise catalog and
  spend the middle one on "Draw your own" — which is a feature of a feature, sold before you know
  what it draws on. Looping and slowing down your own tracks is the thing Red Moon does that a free
  metronome app doesn't, so it goes first, the catalog second, and Today's session third.
- **"Jump back in" and the recent-routines tiles on Home show a lock when you don't have Pro**, like
  every other gated card on the screen. Tapping either has always led to the paywall — they were the
  two doors on Home that looked open while they weren't.

### Fixed
- **A subscription that ran out while the app was in the background now re-locks when you come back
  to it**, instead of staying unlocked until the next time you launch the app from cold. Found in
  sandbox testing: the App Store reports nothing at all when a subscription simply expires — there's
  no renewal, so there's no event — and the app only re-checked at launch, after a purchase, or after
  a restore. The visible result was contradictory: the trial countdown disappeared on schedule,
  announcing the trial was over, while every Pro screen stayed open. Since iOS can keep an app
  suspended for days, that gap wasn't momentary. Red Moon now re-checks every time it comes forward,
  which needs no network — the App Store answers from its own cache offline.

### Removed
- **The app no longer asks for access to your music library.** It never used it: Red Moon practises
  against DRM-free files you import from Files or iCloud Drive, and has no way to play Apple Music
  or Spotify streaming audio. The permission request was a leftover from an earlier plan, so it is
  gone — one less thing to be asked for, and one less thing we can reach that we never should.

- **The demo song is gone.** New installs used to arrive with one track already in the library —
  *Binta* by Jack Trader, bundled with the rights holder's permission. It was the only piece of
  someone else's material in the app, it added 2.6 MB to every download, and it handed every player
  the same song none of them chose, in an app built around practising the music *you* are working on.
  Your library now starts empty and fills with your own music. The practice exercises and routines
  still arrive as before — those are ours. **If you already have the demo song, it stays put**; it's
  yours to keep or delete like any other. See ADR 0148 §7.

### Internal
- **CI stopped failing for reasons unrelated to the change under test** (ADR 0146). The UI tests all
  wait on first-launch seeding, which is a `.task` with no completion signal, so each one covered it
  with a hardcoded 20-second guess about how slow the runner is — and a guess is what flakes; `main`
  went red once on a PR that touched nothing in the failing path. CI now boots and settles the
  simulator *before* the timed run rather than inside it, retries only what failed
  (`-retry-tests-on-failure -test-iterations 3`), and disables animations under `-uiTesting`, since
  XCUITest spends every transition's duration itself. Because retries hide flakes,
  `scripts/report-test-retries.sh` names every test that needed one as a PR annotation: **a green run
  with retries in it is not a clean run.** No app behaviour changed outside UI test runs.
- **And then the guessing was removed altogether** (ADR 0146, pass 2). Home now says when first-run
  seeding has actually *finished*, rather than leaving the tests to infer it from whether some cell
  they wanted has turned up yet — the two moments are seconds apart on a cold simulator, and that
  gap was the flake. Every UI test launches through one shared `UITestCase.launchApp()`, which
  carries the single generous wait, so a new test can't forget it and every assertion after it runs
  against a settled app at a 10-second budget instead of 20. When something does break, the failure
  now reads *"first-launch seeding never completed"* rather than *"no seeded exercise to tap"* —
  the cause rather than a symptom three screens away. The blind `swipeUp()` loops were replaced
  with a helper that stops when the element is reachable or the list stops moving, and the five
  copies of the "are we under test?" check became one. With the cause fixed, CI's retry allowance
  drops from three attempts to two. The readiness signal exists only under `-uiTesting`.
- **`scripts/derive-brand-svgs.py --pro-wordmark`.** The Pro wordmark ships as a pair of transparent
  PNG exports rather than a lockup SVG, so it has no path ids to crop by; it is cropped by its
  **alpha channel** instead — tight to the ink, then area-resampled on premultiplied colour so the
  glyphs don't pick up a dark fringe against the paywall's cream. Same rule as the rest of the brand
  artwork: generated, never hand-trimmed, and re-runnable on the next logo revision.

### Fixed
- **The screen went to sleep during a routine, with "Keep screen awake" switched on.** The hold was released by whichever practice screen left last, so every block change handed it back — and on an ear, improvise or freeform block it was never taken in the first place. The whole session now holds the screen awake, and those screens hold it too, so the setting does what it says wherever you are in a routine.
- **Practice takes could be destroyed the moment you stopped them.** Stopping the thing a take was
  recorded over — silencing a click, stopping a backing track, ending a run — could pull the audio
  session out from under the recorder. The take then measured as zero seconds long, was treated as an
  accidental tap, and its file was deleted. Recordings now hold the audio session for as long as
  they're rolling, and a take whose length can't be measured is read back off the file itself rather
  than assumed empty. **A recording that holds real playing is never discarded for looking empty.**
  This affected loop and exercise takes too, not only the new surfaces.
- **Auditioning a take could break the next one.** Playing a recording back reset the audio session
  for playback only, so a take started straight afterwards captured nothing.

### Added
- **You get told before the free trial charges you.** A month is long enough to forget, and an
  accidental charge is a bad way to meet a practice app. While the trial runs, Home and Settings
  carry a "Trial ends in N days" row that goes straight to Apple's manage-subscription sheet — no
  permission needed, so it's always there. On the paywall, before you buy anything, you can also ask
  for **one** notification 24 hours before the trial converts. It won't be sent if you've already
  cancelled: you made your decision, and nagging you about it isn't a reminder, it's a sales pitch.

- **Record your ear training.** Humming or singing a line back is the one thing you can't judge while
  you're doing it. Ear training now records like everything else, so you can hear what actually came
  out. Nothing listens and nothing scores it — it just gets kept.
- **Hear your takes without leaving what you're playing.** On improvise and ear training the take
  count under the record button is now a way in: tap it to play any take back, rename or delete one,
  and carry on. It stops the loop first, since a take under the audio it was recorded over isn't
  audible. Previously a take recorded on those screens could only be played from the Journal tab.
- **A session note leads to its routine.** Tapping the routine's name on a session entry opens that
  routine, the same way a drill note opens its drill. The units you practised were already tappable;
  the sitting itself wasn't. A note about a routine you've since deleted keeps its name and stops
  being a link.
- **Name your takes.** A recording used to be listed as "Take" and a timestamp, which made a list of
  them unreadable. Swipe a take — in the Journal or on a unit's Takes list — to give it a name, and
  search finds it by that name afterwards. Notes and session entries are already in your own words,
  so this is takes only.
- **Delete anything in the Journal.** Notes, takes and session entries can all be removed now, with
  the same Undo you get everywhere else — a deleted take's audio isn't actually removed until the
  Undo disappears. Editing a note still happens where it always did, on the exercise or loop itself.
  **Deleting is a press-and-hold, not a swipe** — here and on a unit's Takes list. A swipe is easy to
  trigger by accident while scrolling, and a note about how a session went, or a recording of you
  playing, can't be rebuilt the way an exercise can. Renaming a take is still a swipe; it destroys
  nothing.
- **Deleting a take can be undone.** A unit's Takes list used to delete the recording, audio and all,
  the instant you swiped — with no way back. It now behaves like every other list in the app: the
  take disappears, an Undo appears, and the audio is only really gone once that Undo does.
- **The record button says it's recording.** It pulses slowly while a take is rolling instead of
  going quiet, and tells you when a take was saved and how many that unit now has. On improvise you
  can end a take without stopping the backing track.
- **Icons on the Exercises categories.** Each section header carries its template's symbol, so you
  can find Scales or Warm-up without reading. Strumming has a new symbol — it used to share one with
  Improvise.
- **Record the practice that leaves no other trace.** Improvising over a backing track and your own
  freeform blocks — sight-reading, transcribing, a teacher's assignment — can now be recorded, on
  their own and inside a routine. Neither has a ramp or a tempo to log, so a take is the only record
  of what actually came out. On improvise it works the way it always has: arm the red button, and it
  starts recording when the backing track does. A freeform block has no Start to arm against, so it
  gets a plain Record a take / Stop recording control you tap while you work, next to the click. Your
  takes are on the block's ⋯ menu under Takes, and in the Journal tab as always. Nothing listens to
  them — as ever, the app records, it never grades.
- **Every library list folds up.** Tap a section header — a template in Exercises, a song in Loops,
  whatever key the song Library is grouped by — and it collapses to a header and a count; tap it
  again to open it. What you closed stays closed after a relaunch, and a section that appears later
  (a first scales drill, a song imported tomorrow) always arrives open. Searching temporarily opens
  everything, so a query can't match rows inside a folded section and look like it found nothing.
- **The Loops library is grouped by song.** It used to be one flat run of every measured loop
  regardless of where it came from; loops now sit under their song, as they do everywhere else in
  the app, with detached loops under "No song" at the bottom. Your chosen sort orders the loops
  inside each song.
- **Write a note about the whole session, not just one drill.** Finish a routine and the summary
  screen now has a place to say how the hour actually went — shoulders tight, changes only came good
  at the end, hands cold until the third block. Until now every journal entry belonged to a single
  exercise or loop, so a thought about the *sitting* had to be filed under one of the blocks it
  wasn't about. Session notes are tagged 🎬 and carry the list of what you practised, and each unit
  in that list takes you back to it. They survive everything they name: delete the routine, delete
  the exercises, and the note you wrote about that Tuesday is still there.

### Fixed
- **A freeform block's journal actually saves now.** Its Journal sheet was wired up with nothing
  behind it, so Add entry, editing an entry and swiping one away all appeared to work and did
  nothing. It writes through the same path as every other unit.
- **Finishing a loop inside a routine now offers to move its tempo.** Run a loop on its own and the
  Done screen has always asked whether to raise or settle the speed you own it at. Run the *same*
  loop as a block in a routine and the offer silently wasn't there — you got the rating and the note
  and nothing else. Two completion screens that looked identical and behaved differently. The routine
  one now carries the offer too, reading in **%** as loop tempos always do.
- **The note field no longer disappears under the keyboard.** Every note field in the app grows as
  you type, and the first line break used to push what you were writing down behind the keyboard.
  They now follow the caret as they grow — on the Done screen, in the Journal, on a song's notes, and
  in the improvise, ear-training and freeform note fields.

### Changed
- **You can see whether Follow is on.** The waveform's Follow button — which decides whether
  pinch-zoom chases the playhead or holds the spot under your fingers — signalled its state with
  nothing but slightly brighter text, and its effect doesn't show until your next pinch. It read as a
  dead button. Follow and **Grid** are now both filled chips when they're on, in the same green as
  the speed presets above them.
- **Choosing a song's key is two choices again.** It was one menu of twenty-five entries, so finding
  E♭ minor meant reading past E♭ major and twenty-two others. Now you pick **major or minor**, then
  the **root**, from twelve buttons you can see at once. The roots re-spell when you switch tonality —
  the same pitch is E♭ in major and D♯ in minor — because a note is spelled by the key it's in.
- **The command-tempo offer shows the move, not just the destination.** The stepper after a run read
  "New command 94"; it now reads "100 → 94", with where you're coming from dimmed beside it. On a
  settle, what you're moving away from is exactly the thing being reconsidered.
- **Pickers that had outgrown their popup menus.** Three places asked you to choose from a list
  crammed into a pop-up: the metronome's meter button, which had reached fifteen options across three
  groups and scrolled — clipping its top row, wrapping "12/8 · Slow blues · doo-wop (in 4)" onto two
  lines, and hiding the newest group at the bottom; the run screen's time-signature control, with the
  same truncation; and a goal's **target song**, which listed your entire library with no search and
  got worse with every song you added.

  The metronome button now opens a proper **Metronome** sheet — time signature, subdivision and click
  withdrawal, each with a line under it saying what it does. The run screen's meter opens the same
  kind of list. And a goal's target song is now a **searchable** list you push into, which searches
  the artist as well as the title, because which one you remember is a coin toss.

### Added
- **You can write a journal note without stopping.** The journal used to be reachable only from a
  stopped run screen, on its own — so there was nowhere to write while the ramp was climbing, and
  nowhere at all inside a routine, which is where most practice happens. Every run screen now carries
  a ✎ in the nav bar that opens a small note: one field, a tag, Save. **It doesn't touch the
  audio** — the drill keeps running behind it. Where a screen has genuine room the field is right
  there on it: on a freeform block, and under the live readout while a loop trains, alongside the
  ones ear training and improvise already had.
- **The Journal now takes you to what you wrote about.** Every note and take in the Journal names its
  unit — "Little Wing · Verse riff", "Spider · exercise" — and that name was plain text. Tap it and
  you land on that exercise or loop. A loop opens in the mode it qualifies for, so an unmeasured loop
  you were training your ear on opens ear training rather than a tempo ramp with nothing to anchor it.

- **The click can now withdraw itself.** A metronome that's there for every beat of every bar is a
  worse practice tool than it looks — you end up correcting against it continuously instead of
  carrying time yourself. So it can now step back on a fixed eight-bar cycle: a couple of bars where
  it keeps only the downbeat, or drops out entirely, and then it comes back. The moment it returns is
  the whole point. If you drifted, you'll hear it. If you didn't, you'll hear that too.

  Nothing is measured, shown or scored — the app takes its own signal away and then declines to look.
  Three levels, in the **Metronome** screen's settings sheet next to the time signature: *Gentle* takes
  the last bar of each eight down to its downbeat; *Standard* thins bars 5–6 and silences 7–8; *Deep* goes
  furthest. Every cycle starts with a full click, because you can't withdraw a pulse that was never
  established, and the return always lands in the same place so you can anticipate it rather than
  being ambushed.

  It's **off by default** — a metronome that stops clicking looks broken if you haven't asked for it.
  It's also **only** on the metronome, and only while the click is steady: if you set a tempo ramp
  climbing, the click stays put for the climb. Withdrawing it while the tempo moves takes the
  reference away exactly as the thing you're measuring against changes, which tells you nothing. The
  beat dots go dark exactly in step with the click, so it can't quietly become a metronome you read
  off the screen instead.
- **Practice we don't cover can now live here too.** Sight-reading, transcribing, working a piece by
  hand, something your teacher set, singing while you play — real practice that Pocket has no screen
  for, so as far as the app was concerned it never happened. **Your own practice** is a new kind of
  exercise: you write the instructions, and that's the whole thing. No tempo, no click, no ramp —
  most of what belongs in one has no BPM anyway. It runs as a block like any other: your words on
  screen, a clock, and Done when you're finished, then the usual "how did that go?".

  It counts. Your minutes, your days and your practice history stop describing only the parts we
  modelled, and the block comes back round on its own like every other exercise — sooner if you rated
  it low, later once you've got it. What it won't do is claim to serve one of your goals: the app
  can't read what you wrote and won't pretend otherwise. It also isn't a place to put things that
  deserve a real screen — if something belongs in Pocket properly, tell us.

  Tap one inside a routine and you get its instructions to edit, not a tempo staircase it was never
  going to play — and it doesn't claim a "command tempo" anywhere, because it hasn't got one. And if you *do* want a pulse behind it — reading, comping, working a piece in time —
  there's a **metronome** you can switch on with a tempo and a time signature. That's all it is: a
  click to work against. Nothing climbs it, nothing grades it, and the block still doesn't record a
  speed, because you didn't set one as a target.

  And if the practice you wrote down doesn't need the guitar — transcribing, naming notes, writing,
  a listening assignment — tick **I can do this without my instrument** and it'll turn up in an
  "Away from your instrument" session. That box is yours to tick: we can't tell from what you wrote,
  and we're not going to guess.
- **A session for when you're away from your instrument.** A commute, a lunch break, a hotel room, a
  flat that's gone to sleep — fifteen minutes where practising is possible but playing isn't. Flip
  **Away from your instrument** on the session screen and Generate builds one out of listening work
  on your own loops: no warm-up, no drills, nothing to hold. It's the same planner with a smaller
  pool, so your goals still steer it — a "learn this song" goal contributes that song's sections,
  handed to you as ear work instead of as a tempo ramp you can't run on a train.

  It's only as good as your loops, and it says so: with none set, it tells you to loop a section of
  a song rather than sending you off to write an exercise it can't use.
- **Ear training can be planned now.** It has been runnable since it shipped, but the planner could
  never hand it to you — the three ear skills quietly resolved to nothing, so a goal built on them
  looked like it worked and produced no ear practice. Any loop you can hear now counts as material
  for them, no tagging required.
- **"Improvise in a style" goals actually produce something to improvise over.** That goal's
  improv-specific skill had never once surfaced a unit; it worked only through its two scale skills,
  which is why nobody noticed. Your backing tracks are what it was missing. A generated session can
  now end on a jam over one — placed as a play-through, so it doesn't eat one of the session's
  focused blocks or stretch the time you asked for.
- **Improvise and ear training can be blocks in a routine — with a length.** Both used to run until
  you tapped Done, which is right on their own but makes a nonsense of a routine: a four-block session
  whose third block has no end isn't a 40-minute session. Now they take a length like every other
  block — whatever the session gave them, or a sensible default when you built the routine yourself.

  It's a budget, not a buzzer. The audio is never cut mid-phrase — the block waits for the loop to
  come round and *then* moves on — Done is live the whole time so you can finish early, and there's a
  quiet countdown if you want it. And if you'd rather it didn't end at all, **No time limit** in the
  block's settings gives you exactly the old behaviour back.
- **Any loop can be a backing track.** You've probably already done this: loop the intro or the outro,
  no vocal over it, and play something over the top. The app just didn't know that's what you were
  doing. Open a loop's settings and turn on **Backing track** — it's a note to yourself about what the
  section is good for, and nothing checks it. Sections that sit over a whole number of bars, with no
  vocal, make the best beds.

  Flagged loops get an **Improvise** button on their row and a **Backing tracks only** filter in the
  loops menu, so "what can I jam over?" is one shelf instead of a hunt through every song. Improvise
  plays the section on repeat at one tempo you can move while it's going — no ramp, no rep count, no
  end. It doesn't tell you to stop, and nothing is listening: no mic, no analysis, no verdict on what
  you played. Anything worth keeping goes in the loop's Journal, tagged 🎸.

  **Improvise** also sits in every loop's settings next to **Train your ear**, flag or no flag — the
  flag decides where a loop *turns up*, not whether you're allowed to play over the one in front of
  you. Neither needs a command tempo. And a backing track can go **in a routine**: there's an
  Improvise bucket when you add blocks, listing your flagged loops.
- **Command tempo can now move down, not just up.** Finishing a drill has always offered to bump its
  command tempo — but the ramp finishes on a timer whether or not you played it clean, so that offer
  turned up after bad runs too, right under the question "how clean did that feel?". Now your answer
  shapes the offer: rate it low and it offers to **settle or reduce** the tempo instead, opening at
  the speed the run's own back-off just played. Rate it high and it offers to increase. Rate it three
  and it doesn't ask. Say nothing and it stays neutral — "change the command tempo", open in both
  directions, starting exactly where you already are.

  The prompt never names a number; that part is always yours, on the stepper. It's opt-in, it never
  moves a tempo on its own, and the step back can go as far as you need rather than one notch.
  Progress isn't a straight line, and dropping back to a tempo you actually own is the technique, not
  a setback.
- **Red Moon now remembers your practice.** Every drill you finish is recorded — when it was, how long
  it ran, and the tempo it ran at. It happens quietly in the background; there is nothing to turn on and
  nothing to fill in. A run you stop part-way isn't recorded, because it has no honest length to claim.
  This stays on your device like everything else.
- **A Progress screen.** Open **Journal** and tap the chart icon. **This week** draws seven bars, so you
  see the shape of it — four short days looks different from one long one, and no total can tell you
  that. **This month** is a calendar that darkens on the days you played, with your longest day and any
  tempos you took past where they'd been. **All-time** is hours, sessions, the date you started, and a
  quiet wall of hour marks. There is no goal, no streak, no "4 of 7", and nothing compares you to
  anyone else. On a fresh install it says so plainly rather than showing you a screen of zeroes.
- **Ear training and play-alongs count too.** Finishing an ear-training block or playing a song all the way through earns its minutes and its day on the calendar, the same as a drill. A play-along set to loop doesn't — it has no end, and the app would rather log nothing than guess how long you were really playing.
- **Your drills now show where their tempo has been.** Open an exercise's details and, once you've
  finished it twice, there's a line under Progress: where it started, where it is now, and the shape
  between — "76 → 104 BPM · 16ths". It counts only runs at the same rhythm, so switching from eighths to
  sixteenths never reads as a sudden collapse, and it says how many runs it set aside. A line that goes
  down is drawn exactly as calmly as one that goes up. It's a record of what you played, not a mark for
  how you played it.
- **The ramp tells you before it changes tempo.** A climbing exercise used to just speed up, and you
  found out by being a beat behind. Now the last part of each step warns you: the caption under the
  tempo names what's coming ("Speeding up to 96", "Backing off to 84", "Last bar"), the staircase
  lights the step you're about to move to, and the drill itself takes a soft outline. It's notice, not
  a verdict — nothing is being measured. **Settings ▸ Tempo changes** turns it off if you'd rather the
  ramp kept you honest.

- **Red Moon can now learn what to improve — if you let it.** After your first practice, the app
  asks once whether it can count which features get used. It's **off unless you say yes**, and
  declining is one tap with no nagging afterwards. There's a switch in **Settings ▸ Privacy** either
  way, and turning it off takes effect immediately.
- **What that means in practice.** If you opt in, Red Moon counts things like "a loop was made" or
  "an exercise was created" — anonymously, with no account, no advertising ID, and nothing that
  joins your sessions together. Your playing never leaves your device: not your recordings, your
  notes, your song names, or your artist name. There is no way for it to, by design — the list of
  what can be sent is a fixed set that has no room for your words in it.

- **Tell Red Moon what you play.** **Settings ▸ Your sound** now has an **Instrument** row — Guitar or
  Bass. New exercises open on it, so a bass player stops flipping the Guitar/Bass control on every
  drill they make, and a drill saved out of the metronome (which has no such control) follows it too.
  Each exercise still keeps its own instrument, fixed when you create it, so changing this never
  rewrites anything you've already made.

- **Say which songs a drill is for while you're making it.** New exercises now offer a **Songs**
  section on the create sheet, so a drill you're building for a particular song gets tied to it there
  and then instead of after the fact from the drill's ⓘ sheet. Optional, and you can still change it
  later. The section only appears once you have songs in your library.

- **A session block tells you when it changed your exercise's length — and you can say no.** Open a
  block in a generated session and, where the session has resized it, it now says so in a line:
  *"Runs ~3 min in this session · your saved setting is ~2 min."* Next to it is **Keep my length** —
  turn it on and that block runs exactly as you set it up, fit ignored. The routine's estimated
  length updates on the spot, so you can see what the choice costs before you start. It's per block,
  it's reversible, and it changes nothing about the exercise itself. Blocks the session didn't resize
  say nothing at all.

- **Loop blocks now have Practice Settings, like exercise blocks do.** Tap a loop in a routine and you
  can set its working and command speeds, its reach, its back-off and its steps — in % of original,
  the units a loop trains in — instead of having to leave and open the loop on its own. Ear-training
  blocks don't have this: there's no ramp there to tune.

### Changed
- **Slowed-down audio sounds substantially better.** Apple ships two time-stretchers and we'd always
  used the cheaper one. The other is genuinely better, so the app now uses it — the difference is
  most obvious where it matters most, down at quarter speed, which is where the old one struggled.
  Nothing to turn on and nothing to choose: it's just what slowing down sounds like now.

### Fixed
- **A loud track and a loud click can't distort each other any more.** The song and the metronome
  land in the same place on the way out, and a track mastered near the top of the scale plus an
  accented click on the same instant had nowhere left to go — the result crackles, and it crackles
  most when you slow down, which is exactly when it's easiest to blame the slowdown for it. There's
  now a little room set aside for both. The whole mix sits slightly quieter as a result; the balance
  between the track and the click is untouched.
- **The click no longer runs ahead of the song.** Slowing a track down puts it through a processor
  that takes a moment to do its work — about 90 milliseconds at full speed, growing to around 140 as
  you slow down. The metronome deliberately skips that processing so it stays crisp, and nothing was
  accounting for the difference, so the click was firing *before* the beat it was marking, and the
  gap widened the more you slowed down: at 120 BPM that's most of a sixteenth note, arriving exactly
  when you're listening hardest for it. The playhead had the same lean — the cursor sat slightly
  ahead of what your ears were getting. Both now report where the music *is*, not where it's been
  sent. Tapping in a tempo or a downbeat is measured from the same corrected position, so grids you
  tap from now on land where you meant them; a tempo you tapped in previously may sit a hair late,
  and re-tapping it will settle it.
- **Ear training no longer waits until you've played the passage.** Training your ear with a loop
  needed a command tempo first — and a command tempo is a measurement you can only make by playing
  the thing on your instrument. So the one practice you can do *away* from the guitar — on a bus, in
  bed, with no instrument in hand — was the one hidden until you'd already practised it.

  Every mode now asks for what it actually needs. The trainer still wants a command tempo, because
  its ramp is built around one. Ear training wants audio it can play, and nothing else: if you can
  hear it, you can sing it back. So the **Ear training** section when building a routine now offers
  every loop you've captured, not just the measured ones — expect a longer list there than under
  Loops, which is the honest difference between the two. In the Loops library, **Show all loops** in
  the options menu reveals the unmeasured ones, and each row offers exactly the modes that loop
  qualifies for.
- **Generated sessions now notice when you last played a loop.** A loop you worked on this morning
  was being treated exactly like one you hadn't touched in a year: loops were the only thing in the
  library with no sense of time, so a generated session ranked them on your own mastery rating alone
  and nothing you practised ever changed the order. They now take their recency from your practice
  history, so a loop you've just played steps back and lets a neglected one come round.

  It reads what's already recorded, so it works from your existing history straight away — no
  waiting, nothing to switch on. Ear-training counts too: a passage you sang back yesterday isn't
  "untouched". A loop you've rated 5 stays retired regardless; this changes only the timing half,
  never a rating you set.
- **Skipping a block no longer leaves the next one stuck on "Counting in".** Skip past an exercise
  mid-session and the block that came up would sit on its count-in forever — silent, but with the
  screen still responding, so it looked like it was about to start and never did. Two blocks briefly
  overlap during a hand-over, and the one on its way out was switching the audio off underneath the
  one just starting. This was there before generated sessions and affects any routine, not just a
  generated one.
- **Every goal you've set gets a look in.** With two goals, a Quick session could be drawn entirely
  from one of them and never touch the other — it only became obvious once Quick came down to three
  exercises. Goals now take turns, with the one you most need still going first and taking the odd
  slot. A goal with little material in it is skipped rather than holding a place, so you never lose an
  exercise to it.
- **A session block no longer rewrites how long your exercise is meant to run.** Fitting an exercise
  to its block could stretch the time at your command tempo to five times what you'd set, which is not
  an adjustment — it's an override. A block may now stretch it a little (or shorten it a little), and
  when your exercise simply won't fill the slot, the session says so: the estimate drops to what will
  really be played instead of promising minutes you'd never spend.
- **The block preview and the run agree.** Tapping a block in a generated session showed one staircase
  and then played a different one. It now shows exactly what you're about to practise.
- **Loops belong to a generated session properly now.** A loop dropped into a session was given a
  slot and ignored it, and its staircase was missing its warm-up and its wind-down — it went straight
  in at your command speed. Loops now warm up, fit their block, and read the same as exercises do.
- **The staircase labels stop landing on top of each other** when one part of the ramp is much longer
  than the rest.

### Changed
- **Slowed-down audio sounds better.** The speed control was set up to favour attack over smoothness,
  on the reasoning that a practising guitarist wants the pick to cut through. The setting it used to do
  that turned out to be the wrong one — it was pinned to the value that produces the *most* artifacts,
  while the thing that actually preserves attacks was already switched on and doing its job. Slowing
  down now brings in as much smoothing as the stretch needs and no more: none at all at full speed,
  progressively more the further you slow, and most at 25% where the audio is worked hardest. Sustained
  material — vocals, ringing chords, cymbals — should sound noticeably less watery when slowed.
- **Generated sessions are the right size now.** Asking for a Quick session used to hand you a wall of
  one-minute drills with a three-minute break wedged between every one of them — a "Quick 15" could
  run past an hour, and it got worse the more exercises you'd made. Sessions are now built from proper
  practice blocks: **Quick** is three exercises in one block, **Focused** six across two, **Full**
  twelve across four, with a break between blocks rather than between every item. The three exercises
  inside a block run back to back on purpose — moving between related things beats grinding one.
- **The length on the picker means one thing now.** It used to be a budget for the drilling only in
  one place and a cap on the whole sitting in another. Everywhere you see it, it's now an estimate of
  how long the whole session will take you, marked with a **~**. A Quick session also stops scheduling
  a full play-through at the end — the one length you pick *because* you're short on time shouldn't be
  the longest thing on the list. Nothing stops you playing for as long as you like.
- **Length estimates for routines are honest about exercises you haven't measured yet.** A drill with
  no command tempo set was counted as about a minute, however long it actually takes to run — so a
  routine full of new exercises looked far shorter than it was. The estimate now matches the run.
- **Adding to a routine no longer closes the picker.** Tap a drill and it goes in there and then —
  the row ticks, a count appears at the bottom, and you can carry on browsing and add five more
  without reopening the sheet and walking back down to where you were. Tap a ticked row to take it
  back out again. **Done** closes when you're finished.
- **"All exercises" when you don't remember the template.** Exercises, Loops and Ear training in the
  add-to-routine picker still open grouped — by template, by song — but each now offers **All …** at
  the top, every unit in one flat A–Z list. Exercises there show their template on the row, so you
  can still tell two similarly-named drills apart. Songs already worked this way.
- **Rests go where you want them.** **Insert rest** still adds one at the end, but **hold** it and
  the block list opens up: a tappable gap appears between every block, so you can drop rests exactly
  where they belong instead of adding one at the bottom and dragging it up. If a rest is already
  there, the gap says so rather than giving you two breaks in a row.
- **The practice libraries' titles sit straight.** "Exercises" used to sit right of centre and shift
  sideways whenever you changed the sort order. Sort, sort direction and the favourites filter now
  live together under one **⋯** button at the top right of Exercises, Routines and Loops, so the
  heading stays put. On Routines, the wand that builds a quick session moved into that menu too,
  where it finally has a name instead of being an unlabelled icon.
- **The Red Moon logo is now drawn, not photographed.** The mark on the Settings screen, the wordmark
  at the top of Home, and the crescent on the paywall and the artist-name prompt are all vector
  artwork now — crisp at any size, in light and dark.
- **A new app icon**: the same simplified crescent and stars on the same near-black square, so it
  matches the mark inside the app. Same size and position on the home screen as before.

### Internal
- **Documentation-only changes no longer pay for a build** (ADR 0133). A push or PR touching only
  `**/*.md`, `docs/**` or `LICENSE` skips lint, build and test — ~20s on a Linux runner instead of
  ~7min on a macOS one, with the required check still reporting so branch protection is satisfied
  honestly. The rule lives in `scripts/docs-only.sh` and is shared by CI and the pre-push hook, which
  previously disagreed: the hook's old denylist also skipped the build for `.xctestplan` and asset-
  catalog edits, which it should not have. No app behaviour changed.

### Added
- **Hold the Loops or Markers heading to select several at once.** The rows grow selection circles,
  the per-row Automator and adjust controls step aside, and the heading turns into a bar that can
  delete the lot under one undo, star or unstar them, and — where the collapse chevron sat — set
  **type, focus and tags across every selected loop in one go**. That editor only writes what you
  actually change: fields the selection disagrees on read "Multiple" and stay untouched, and tags are
  added to each loop's own rather than replacing them. Markers select the same way, with delete. The
  selection bar stays pinned above the list, so the actions don't scroll away from you.
- **A Favourite toggle on the loop edit sheet.** Starring a loop used to mean going out to the Loops
  library to do it.
- **A loop's colour now shows on its row.** The play button carries the same identity colour the loop
  has on the waveform and the minimap — dimmed for the loops that aren't armed, full strength for the
  one that is — so five saved loops finally read as five distinct things in the list.

- **Notes are spelled the way the music writes them.** A scale, an arpeggio or a song in a flat key
  now reads "B♭" instead of "A♯" — on the board, in the title, in the position label and in the song
  key picker. Where nothing states a key — the tuner, a chord you build by hand, a drill with no
  root — a new **Settings → Note names** picker chooses sharps or flats. It's a tiebreaker, not an
  override: the fourth degree of F major reads B♭ whichever way you set it.
- **Every movable shape is now in the chord picker's Insert tab.** All twelve barres — major, minor,
  dominant 7, minor 7, major 7 and the power chord on both the E-shape and A-shape roots — plus a new
  **Sus, 6ths & 9ths** section at the bottom for the rest. Half of these used to be hidden behind
  Build → Movable shape even though they were already there. Both sections collapse if you want the
  grid short, and searching opens whichever one holds a match.
- **Change a drill's rhythm and it asks what should happen to your command tempo.** Moving eighths →
  sixteenths doubles what every beat asks of you, so the tempo you earned no longer means what it
  meant. Rather than quietly leaving the number (inflating what you own) or quietly halving it
  (rewriting it), you choose: **keep the same note speed** — 80 BPM in eighths becomes 40 in
  sixteenths, the same 160 notes a minute, with your warm-up floor and goals moved to match — or
  **re-measure**, which clears the command so you can earn it again at the new rhythm. Journal
  entries now record the rhythm alongside the tempo, so an old note stays readable after the drill
  changes.
- **Drawing a run past the end of the last bar adds a bar instead of writing over the start.**
  Nothing on the fretboard told you you'd reached the end, so the cursor used to loop back to slot 1
  and your next taps quietly replaced the notes you'd just placed. Now the run grows (up to 8 bars),
  with a firmer tap to tell you it happened — and undo takes back the note and the bar together.
- **The slot strip shows bar lines, and fits two bars of quarter notes on one row.** Bars are
  separated by a drawn bar line the way a stave reads, so you can see which slot belongs to which
  bar without counting. Denser rhythms still wrap onto more rows, but never mid-beat.
- **New drills start at quarter notes.** Scales, arpeggios, picking runs and the draw-your-own canvas
  all used to open at eighths, which assumed a rhythm you hadn't chosen. They now open at quarters —
  the plainest reading of a beat — and you raise it deliberately in Advanced → Rhythm. Drills you've
  already saved keep the rhythm they were authored with.
- **One word for rhythm.** The exercise "Subdivision" setting is gone. It was never connected to the
  metronome — it stated a rhythm the drill didn't play, and could contradict the Rhythm you'd
  actually set. Drills that used it keep their rhythm; nothing you hear changes.
- **A tempo now says what it's counting.** Exercise rows, routine blocks and the live BPM on the run
  screen show the rhythm alongside the tempo — *Command 80 → 96 BPM · 16ths* — because 80 BPM means
  four different things at quarters, eighths, triplets or sixteenths. Drills that state no rhythm
  (a chord-changing drill on a plain click) show none, rather than being labelled a guess. The
  exercise detail sheet's **Feel** section now lists the played **Rhythm** as well as the metronome's
  **Subdivision**, since they're separate settings and can differ.
- **Sorting exercises by Command now compares note speed, not just BPM.** A sixteenth-note drill at
  80 sits above an eighth-note drill at 80 — four notes a beat against two — where before they read
  as a tie. Two drills at the same note speed still order by the tempo on screen. It's a way to line
  drills up honestly, not a score: nothing here says which drill is harder, or how well you play it.
- **Every list works the same way now.** Holding a row — an exercise, a routine, a loop, a song —
  opens the same menu, in the same order: the item's own actions, then Favourite, then Delete.
  Swiping still works too (favourite one way, delete the other). Previously only the song library had
  the full set; exercises, routines and loops each had part of it.
- **Deleting anything from a list can be undone.** A *Deleted X · Undo* toast appears for a few
  seconds and the row is only really removed once it goes — so a mis-swiped song doesn't take its
  loops, markers and notes with it. Undo is instant and complete, because nothing is destroyed until
  the toast expires.
- **Duplicate an exercise or a routine.** From the row's hold menu — the copy carries the drill's
  whole shape (template, content, meter, every tempo and the ramp recipe) or the session's whole
  block list, and starts fresh on history: unrated, unpractised, unpinned. Named "Spider copy", then
  "Spider copy 2". Part of Red Moon Pro, like the creation it's a shortcut for.
- **Details for an exercise without starting a run.** The reference sheet that used to be behind the
  ⓘ on the run screen is now on the exercise row's hold menu.
- **Scales and arpeggios can start on the root note.** A new *Start from the lowest root note* toggle
  (Advanced) opens the run on the tonic the box is named for, instead of on whichever note happens to
  sit lowest in the shape — the way the box is normally practised. On by default for runs created from
  now on; **anything already saved keeps the order it was authored with**, since the setting lives on
  the run rather than being applied at render time. Box layouts only — the diagonal and
  3-notes-per-string patterns are defined by their string-by-string fingering. The position label still
  reports where the *hand* sits, so turning this on never renames the box.
- **The step strip and the neck are now linked in the draw-your-own editor.** Tapping a step scrolls its
  fret into view *and* pulses the dot itself, so it's clear which of the dots on screen that step meant.
  A note the run hits more than once carries a small count pip **outside** the circle, and while a run
  walks (Watch / Hear) a faint trail connects the note just played to the one lit now — so a sequenced
  run's jumps read as direction rather than as dots blinking in an arbitrary order. Dot sizes are
  unchanged.

- **A "Follow" toggle on the waveform, above the playhead.** What pinch-zoom anchors to (the spot under
  your fingers, or the playhead) was already a setting; it now sits on the same row as the ⓘ and the
  Grid toggle, since it's a per-moment choice — inspecting a spot, or chasing a moving playhead —
  rather than something you set once and forget. The Settings toggle is the same switch, in sync.

### Changed
- **Undoing a deleted loop now brings back everything that was attached to it.** Its journal entries,
  recorded takes and routine links used to be gone for good even when you tapped Undo, because the
  loop was rebuilt from a copy of its numbers. Deleting now hides the row and only destroys it once
  the undo window closes, so Undo restores the loop itself.
- **The transport's outer buttons skip through the song.** With no loop armed, rewind and forward
  are now **−10 / +10 seconds** — the nudge back to take the run-in again, without hunting for the
  spot on a zoomed waveform. Hold either one to change the jump: 5s, 10s, 15s, 30s or a minute, and
  it sticks for every song. Forward used to do nothing at all in this state, and rewind restarted the
  song — which is still a tap on the start of the waveform. With a loop armed the buttons are
  unchanged: restart the loop, or step to the previous / next one.
- **Repeat the song.** A new toggle on the speed bar plays the song again instead of stopping at the
  end. It's off while a loop is armed — that loop is already repeating.
- **The tempo lives on the metronome now.** Holding the metronome icon opens tap-tempo and manual
  BPM entry, from any state; the "Set BPM" button that used to sit on the speed bar is gone, and
  repeat took its place. A song with no tempo yet shows a **+** on the metronome and opens the tempo
  editor on a plain tap — a fresh import has no gridlines, no beat snapping and no click until you
  set one, and that shouldn't depend on finding a hidden hold.
- **Playback tops out at 1.5×, and you can type an exact speed.** Above ~1.5× the time-stretch smears
  the pick attack you're listening for, so that range was slider travel spent on speeds nobody could
  use — the same ceiling now applies to loop practice, the speed trainer's ramp and song play-along,
  which used to reach 200%. Tapping the speed readout lets you type a value; out-of-range says so
  rather than quietly rounding you down.
- **Build is one button now: it goes straight to placing a chord by hand.** It used to offer a choice
  between "Movable shape" and "Custom chord" — and with every movable shape now browsable under Insert
  (in two taps rather than four), that choice had one real option left. The movable builder is gone;
  nothing it could make is out of reach.
- **The A-shape barres now sound their top string.** Major, minor, dominant 7, minor 7 and major 7 on
  the A-shape root were drawn with the high e muted; that string sits on the fret your index finger is
  already barring, and it sounds the 5th — the top note of every chart you've seen. All five now play
  it, and the library's Bm barre moves with them.
- **New exercises and single-song imports open straight away.** Creating an exercise now pushes its run
  screen when the create sheet closes, and importing **one** song opens its waveform instead of leaving
  you to find it in the list — creating and playing are one move. A multi-file import still lands in the
  library, and a run with skipped files still shows its summary first.
- **Slide arrows on extended shapes are no longer drawn permanently.** The extended pentatonic's seams
  carried an arrow at all times, so a static board showed a full set of them whatever the sequence —
  clutter on a diagram, which is the opposite of what the cue was for. A seam now draws its arrowhead
  **only while it's the step being played**, riding the same connector trail sequenced runs use, so the
  arrow appears exactly when "slide into this one" is actionable. Amends ADR 0083 S8; the technique is
  still read per note by VoiceOver when nothing is moving.

### Fixed
- **A drill saved out of the metronome is filed under the instrument you play.** Saving your
  breakdown tempo as an exercise always filed it as *guitar*, so it went missing when a bass player
  narrowed the library to Bass. It now follows your instrument the way the Exercises **+** does. (A
  drill saved this way is a plain tempo drill, so this is about where it files, not how it draws —
  only scale, arpeggio and fretboard drills render a neck.)
- **Setting a BPM but no "1" no longer looks like a broken grid.** The beat grid needs both a tempo
  *and* a downbeat — the tempo fixes the spacing, the 1 fixes where the bars fall, and Pocket won't
  guess the second one. Committing a BPM alone therefore drew no gridlines and showed no Grid toggle,
  with nothing explaining the gap. That slot now offers **Set the 1**, which drops you straight into
  placing the downbeat on the waveform.
- **Train your ear no longer plays over the song.** Opening ear training from a loop's settings left the
  waveform playing underneath its own looping audio — two streams at once. The waveform now pauses as
  the sheet opens, so closing it leaves the transport showing **Play**, which is the state the screen
  was actually left in.
- **Picking a sequence no longer greys out some dots on the board.** A sequenced run (thirds, fourths,
  groups of 3/4) plays the same fretboard position several times, and the board was drawing one
  translucent dot **per played note** — so the alpha stacked. A position the rolling window happened to
  include four times reached near-solid white while one it included twice stayed grey, which read as
  arbitrary notes being dimmed. The board now plots each distinct **position** once, so brightness
  stops tracking how often the sequence revisits a note. Slide arrows were stacking the same way and
  are deduped with it. ADR 0083's pass focus is unchanged — a position stays lit if *any* of its slots
  belongs to the pass being played.

### Changed
- **The draw-your-own board and the chord placer now reach fret 24** (both stopped at 15). The models
  already allowed it; only the editors capped it. Both boards already scrolled, and both now carry the
  standard neck inlays — singles at 3·5·7·9·15·17·19·21 and doubles at 12 **and** 24, so the octave
  marker finally has the partner that tells the two apart. No new scale or arpeggio shapes come with
  this: positions come from the shape catalogue and repeat at the 12th fret, so a longer neck simply
  reaches the same shapes higher up.
- **"Advanced" now means one thing in every fretboard editor.** Scale · Root · Layout · Position (and
  the picking editor's Finger pattern · Starts on fret · Across) stay above the fold; everything that
  shapes how the box is *played* — Rhythm, Octaves, Sequence, Up-and-back, and the new starting-note
  toggle — sits in a single Advanced disclosure, which now carries a one-line summary of whatever
  differs from the defaults so a run stays legible closed (the first two spelled out, the rest as a
  `+N` count, so the row always fits rather than truncating mid-word). **Subdivision is renamed *Rhythm*** and is a
  dropdown rather than a four-segment control. The picking editor's *Movement* group keeps its own name
  rather than becoming a second thing called "Advanced", and both disclosure titles now match the
  weight and colour of the setting labels around them.
- **The position stepper reads as ‹ › chevrons, not − / +** — it moves through neck positions rather
  than adding and removing anything. The position itself is now set in Futura, sentence-capitalised
  ("Root on low E · Fret 10"); it was rendering in monospace, which made a place on the neck read like
  code. Shared by all four fretboard editors, so the base-fret and shift counts change with it.
- **Interval captions are hidden where they can't work.** The Display menu's *Interval* mode needs a
  tonal centre, which generated scale and arpeggio runs carry but hand-drawn drills, warm-ups and
  picking runs don't — so it silently drew nothing on those. It's now dropped from the menu there, and a
  preference inherited from a scale editor reads as *Off* rather than as a mode that does nothing. The
  stored preference is untouched: going back to a scale restores Interval.
- **Guide tones read as a shape again.** With the tracing guide on, notes *outside* the chosen scale or
  chord now fade back further instead of sitting at the same weight as the tones being traced, and the
  guide's root wears the same amber ring the practice board gives roots.
- **Undo in the draw-your-own editor wears the ⌫ backspace glyph** (the u-turn arrow read as "revert
  everything") and **puts the cursor back on the step that changed** — usually the box to the left.
  Placing a note auto-advances, so undo used to restore the note but leave the cursor one box past it,
  and the next tap landed in the wrong step.
- **A fresh install now opens with six exercises, one routine and one song.** Previously a new player
  landed in a library of 19 seeded drills and 3 curated routines. The first-run set is now the *union*
  of the four free-taste freebies and the four exercises **Morning Routine** needs — Spider Walk,
  Chromatic Warm-up, Alternate Picking, A Minor Pentatonic, Pop Changes, Legato — which is the smallest
  set where both stay whole (routine blocks resolve **by name at seed time**, so seeding only the
  freebies would have shipped the demo routine with two blocks silently missing). Every one of the six
  is runnable by a free player, so a new install has nothing locked in it and nothing broken. The rest
  of the catalog is **retired from seeding, not deleted**: it still backs the provenance back-fill, and
  an existing player keeps every drill and routine they were already given — the seed flags on their
  device are set, so nothing re-runs and nothing is removed.
- **One demo song ships with the app: *Binta* by Jack Trader**, used with the rights holder's
  permission, so a new install has real audio to loop against before importing anything. Copied out of
  the bundle into `Documents/` on first launch (a bookmark into the bundle would dangle after an app
  update, since the bundle path carries a per-install UUID) and decoded off the main actor so first
  paint never waits on it. One-time flag, so a deleted demo stays deleted.
  ⚠️ **This is the app's first bundled third-party content — the App Store Connect *Content Rights*
  answer must change from "no third-party content" before the next submission.**

### Internal
- **Groundwork for Red Moon Pro (ADR 0112).** Added a pure, unit-tested entitlement axis —
  `ExerciseTemplate.authoringTier` (free = Basic/Strumming/Warm-up; Pro = the structured technique
  catalog) and an `AccessPolicy` (`canAuthor` / `canRun`) that all future paywall gates route
  through. No StoreKit, no UI, no behaviour change yet — this is the free/Pro rule in one testable
  place, ahead of the `StoreManager` and paywall slices.
- **Preset provenance for the free taste (ADR 0112).** Seeded presets now carry a stable
  `presetSlug` (a new optional `String` on `Exercise` — additive, non-lossy migration), stamped by
  the seeder and back-filled once onto pre-existing installs. `AccessPolicy.freeTasteSlugs` names the
  four run-free-forever presets (pentatonic box, open chords G·D·Em·C, picking warm-up, legato); a
  free player can *run* those even on a Pro template but still can't *edit* them. Still dormant — no
  gate consumes it yet.
- **StoreKit 2 entitlement layer (ADR 0112).** Added `StoreManager` (`@MainActor @Observable`) — the
  single source of truth for `isPro`, resolved from `Transaction.currentEntitlements` with a
  `Transaction.updates` listener, plus `loadProducts` / `purchase` / `restore`, injected at the app
  root. Ships a local `Configuration/RedMoonPro.storekit` (Annual £49.99 / Monthly £5.99, both with a
  14-day free intro offer) wired into the run scheme, so the flow is testable with no App Store
  Connect dependency; a DEBUG `isPro` override lets the upcoming gates be exercised before sandbox
  exists.
- **The Red Moon Pro paywall + its first gates (ADR 0112).** A single `PaywallView` (crescent seal ·
  Futura · theme-aware) — contextual headline, three value lines, **Annual pre-selected** (£49.99/yr ·
  "≈ £4.17/mo · best value") over Monthly (£5.99/mo), a trial-aware CTA, **Restore Purchases**, and the
  App-Review-required auto-renew disclosure with Terms/Privacy links; prices live from StoreKit. One
  shared `.presentPaywall` action raises it from any gate. Gates: **Today's session** (Home + Practice),
  **creating a new exercise from a Pro template** (the picker badges + locks Pro templates), the
  **"Draw your own"** canvas — a shared `AuthoringModePicker` whose Draw segment is greyed with a **PRO**
  badge for free players (Pro even on a free-tier family like Warm-up), **opening a locked Pro exercise**
  in the library (Pro rows stay visible with a **PRO + lock** badge and tap to the paywall — "locked, not
  hidden"), and **editing a free-taste preset** (a free player can *run* the pentatonic / open-chord /
  picking / legato freebies, but "Edit shape" opens the paywall — editing is authoring). **Settings**
  gains a **Red Moon Pro** section: subscribers get **Manage Subscription** (Apple's native sheet — no
  in-app billing UI), free players an **Upgrade** entry into the paywall, and **Restore Purchases** either
  way. A DEBUG Settings control flips Free/Pro to exercise it all. Ships in the paywall build, **not v1**
  (v1 stays free).
- **Routines are Red Moon Pro, with one curated routine free forever (ADR 0112, amended).** Replaces the
  ADR's original "build one manual routine free" allowance — a count needed a rule for *which* routine
  was free and an answer for the rest at trial lapse. Now: authoring any routine is Pro, and a free
  player may **run** (never edit) the curated **Morning Warm-up**, whose every block is a free-tier
  template or a free-taste preset — warm-ups, alternate picking, and the A-minor-pentatonic box. This
  also **closes a bypass**: the routine player embeds the real exercise run screen per block with no
  per-block check, so a free player could previously add a Pro drill to a routine and run it there,
  around the library's per-row lock. All five routine producers now gate — the library `+`, the
  Quick-session wand, "Today's session", the collection→session builder, and "Build a routine for this
  song" — and locked routines stay **visible but badged**, the free one unbadged and playable. Adds
  `Routine.presetSlug` provenance (additive optional, non-lossy migration, one-time back-fill by name so
  an existing install's copy isn't locked).
- **The free routine is a demo you can rearrange (ADR 0112).** Renamed **Morning Warm-up → Morning
  Routine** (the slug is frozen, so the rename is cosmetic; a legacy-name table keeps the back-fill
  matching installs seeded under the old name). A free player can now **open** it and **drag its blocks
  into a new order** — seeing how a routine fits together — while **adding** blocks stays Pro, which is
  also what keeps the demo's contents curated and verified free of Pro drills. Deleting blocks is barred
  inside the demo: the curated routines seed once ever, so an emptied demo could never be rebuilt. A
  footer names the limit rather than leaving a missing Add button unexplained.

### Changed
- **Collection-session length tabs now show an estimated time, and each preset is a real cap.** On the
  *Build a session* screen the Quick / Focused / Full tabs read as "Quick · ~10m", "Focused · ~30m",
  "Full · ~60m" — a rough estimate of the *whole* sitting (the focused work plus its rests and a
  play-through or two). The generator now budgets the entire session against these ceilings, so a Quick
  session really is no more than about 10 minutes, Focused no more than 30, and Full about an hour —
  play-throughs can take at most half the sitting so the focus work always keeps the majority. The
  estimate is drawn from what the collection actually holds and stays the same whatever order you pick;
  the exact length still shows on the review screen (ADR 0118).
- **Swipe to delete a goal.** On the Today's session (planner) screen you can now **swipe a goal** to
  remove it outright — no need to open the editor just to delete. Works on active and met goals alike.
- **Navigation titles now in Futura.** Every screen's title bar renders in **Futura-Bold** instead of
  the system font, matching the rest of the app's type. Inline and large titles both, app-wide; only the
  title text changes — bar backgrounds and layout are unchanged.

### Added
- **Build a practice session from a collection.** Filter the Library to a single **collection** and a
  **Build a session from these songs** button appears above the list. Pick a **length** (Quick / Focused /
  Full) and an **order** — *Structured* (drills → passages → play-throughs), *Mixed* (grouped but shuffled),
  or *Shuffled* (everything random) — and Pocket assembles a right-sized session drawing on every song in
  the set: their linked exercises and loops as focused blocks (a drill shared across songs appears **once**),
  capped play-throughs to finish. The configurator shows a **tally** of what the collection holds
  (exercises · loops · songs) so you can see it depends on how much you've linked. The generated session
  is a **starting template**: on the review screen you can **add more exercises, loops or songs — even
  from outside the collection — reorder, trim or rename before you save**; nothing persists until you
  Save (ADR 0118).
- **Favourites.** Star the exercises, routines and loops you keep coming back to. Each of the three
  Practice libraries has a **star** in its toolbar to show favourites only, and a **leading swipe** on any
  row to pin or unpin it; favourited rows show a small star. The loops filter, in particular, gives a
  "my key passages" view across every song. A favourite is just a bookmark: it never grades your playing
  or changes the planner (ADR 0119).
- **Bass guitar drills.** Scales, arpeggios and warm-up/picking runs can now be built for **bass**. When
  you create an exercise, a **Guitar / Bass** control sits at the top of the drill-type picker (defaulted
  from your profile's instrument); pick Bass and the box generates and draws on a **four-string neck**
  (E A D G) — a real
  2-octave bass shape, not a truncated guitar box. The choice is fixed per drill, like the template, so a
  bass drill always renders on the right neck. Guitar drills are unchanged (ADR 0116).
- **Filter the exercise library by instrument.** Once your Exercises library holds more than one
  instrument's drills, an **All / Guitar / Bass** filter appears above the list to narrow it. It stays
  hidden until you have a second instrument, so a guitar-only library looks exactly as before (ADR 0116).

### Fixed
- **Bass fretboard drills now render correctly.** A bass warm-up/picking drill draws on a four-string
  neck (was a six-string guitar neck); note names, intervals and the root marker read in **bass tuning**
  (an open-E root no longer reads as "D"); boxes rooted on an open string frame from the nut so the open
  root isn't stranded; and the string names line up with their strings (ADR 0116).
- **Guitar tuner.** The Toolkit has a new **Tuner** — a free, live-mic tuner. Play a string and it shows
  the note, how many cents sharp or flat you are on an arc-needle gauge, and which string you're closest
  to; **tap any string** to hear its reference pitch (the mic pauses so it isn't heard back). A **Tune
  Settings** sheet (the ⚙︎ top-right) picks
  your **instrument** (Guitar or Bass), **mode** (**Guided** — names the string and which way to turn,
  or **Chromatic** — names any note), the **tuning** (Standard, Drop D, Open G, DADGAD… for guitar;
  Standard/Drop D/half-step for bass), the **reference pitch** (A432–A446, free), and whether a **chime**
  sounds when a string lands in tune. It listens only while the screen is open, and never grades your
  playing (ADR 0115).
- **Choose your metronome sound.** Settings has a new **Metronome sound** section with four click
  voices — **Click** (the classic tick), **Wood block**, **Rim**, and **Beep** — each with a ▶ button to
  hear it at 90 BPM before you pick. Your choice applies to both the standalone metronome and the
  in-song click. All voices are free; the default is unchanged, so nothing sounds different unless you
  switch (ADR 0114).
- **Draw your own arpeggios.** The Arpeggios drill now has the same **Generate / Draw your own** toggle
  scales and warm-ups already carry. Generate keeps the pick-a-quality-and-box editor; **Draw your own**
  hands you the fretboard canvas to tap out any arpeggio shape by hand — with an optional guide that
  ghosts the **chord tones** (Major, Minor, Maj7, Min7, Dom7) to trace — the escape hatch for shapes the
  box picker can't place. Available both when creating a new Arpeggios drill and when editing an existing
  one's shape (ADR 0107).
- **The app can offer you an artist name.** When the "earn your name" moment arrives, sign your own
  name — or tap **Spin a name** and one is offered in the Red Moon register: *Vega*, *Velvet Wolf*,
  *Midnight Ash*. The first suggestion is seeded from your setup answers so it feels like yours; spin
  again for another, or type your own over it. It's a spark, never an imposition — the field starts
  blank and nothing is filled in for you — and everything stays on this device (ADR 0113).
- **"Today's session" now leans toward your taste.** The planner reads the **genres** and **dream** you
  set in setup and gently emphasises matching work when it builds a session — a blues player sees more
  bends, pentatonics and blues-scale drills surface first; "get properly good" nudges technique up;
  "write my own music" leans toward theory. It's a *nudge*, never a filter: nothing you'd otherwise
  practise is dropped, and a goal you've marked **High** always outranks the taste tilt. Skip the setup
  and the planner behaves exactly as before (ADR 0113).
- **A short, skippable first-launch setup — so the app can fit you.** On first launch Red Moon now asks
  four quick, one-per-card questions — where you are with the guitar, what you want to play, the dream,
  and how long you practise most days — then gets out of the way. Every question is optional and the
  whole thing is skippable; nothing is a wall, and no demographics or personal data are collected. What
  you answer *does* something today: your **experience** seeds the starting tempo of a new exercise, and
  your **time most days** seeds the length of a generated session — both still fully adjustable. It all
  stays on this device and is editable any time under **Settings → Your sound** (ADR 0113).
- **A personalised home greeting, if you want one.** You can now give yourself an **artist name**,
  and the home screen greets you by it — "Evening, Vega" — shifting with the time of day. It's
  entirely optional and never asked for at the door: once you've earned it — after you finish an
  exercise or capture your first loop — a quiet full-screen moment offers once to name you (you can
  decline), and the name is always set or changed in **Settings → You**. No account, no sign-up —
  it stays on this device and is never treated as personal data (ADR 0113). Leave it unset and the
  greeting reads exactly as before.
- **Privacy Policy & Terms of Use links in Settings.** The **About** section now links out to
  Red Moon Practice's privacy policy and to Apple's standard End User License Agreement — the licence
  that governs the app while we ship no custom terms. Together these pre-satisfy the "Terms of Use
  (EULA)" and privacy-policy disclosures Apple requires once paid subscriptions ship.
- **Link exercises to the songs they're for.** An exercise and a song can now be associated as
  repertoire — "this drill is *for* that song" — as a reusable, two-way link that outlives any routine
  (ADR 0111). Author it from **either side**: the exercise's ⓘ detail sheet gains a **Songs** section,
  and a song's details sheet gains an **Exercises for this song** section — each with a searchable
  multi-select picker to link, and swipe-to-unlink. A link made on one side shows on the other. The
  song details sheet is now reachable straight from the Library (long-press a song → **Details**), not
  only via the waveform screen. Existing data is untouched.
- **Build a practice routine for a song, in one tap.** The song details sheet's *Exercises for this
  song* section gains **Build a routine for this song** — it strings the song's linked exercises, its
  saved loops (the passages you've isolated on the waveform), and a full play-through into a fresh
  routine, opened in the routine editor to review, reorder, and save. Nothing is saved until you tap
  **Save**. Disabled until the song has at least one linked exercise or loop to work with.
- **Draw your own warm-up, picking & legato runs.** The **Generate / Draw your own** switch — until now
  only on Scales — is now on every run-family template (**Warm-up, Picking, Legato, Fingerstyle**), at
  both create and Edit shape. "Draw your own" opens the same tap-to-place fretboard (with the optional
  scale **Guide**) so you can hand-shape a run the generator can't declare, instead of only picking a
  finger pattern. No format change — a drawn run is stored like any custom drill.
- **Triad shapes in the chord picker.** The Insert grid has a new **Triads** category — major and minor
  triads on the three upper string sets (**G‑B‑e**, **D‑G‑B**, **A‑D‑G**), in **all three inversions**
  (root · 1st · 2nd), each sliding to any root like the movable barres (18 shapes; the chip subtitle names
  the set + inversion). And the Insert categories (My chords · Movable · Triads · Open) are now
  **collapsible** — tap a section header to fold it away, so the picker isn't a wall of diagrams (a search
  still expands everything so nothing hides).
- **Strum preset picker.** The strumming editor (Strumming and Strum & Chords) has a new **Presets**
  menu — drop in a curated groove (Folk, Down-Up Eighths, Reggae Offbeat, Boom-Chick, Syncopated Mute) as
  a one-tap starting point, adapted to the exercise's meter, instead of building every pattern from
  scratch or hunting for the seeded example exercises.
- **Longer custom drills + a scrollable neck.** The tap-to-place fretboard editor (custom scales/drills)
  gained a **Bars** stepper — build a run across up to **8 bars**, not just one. Slots-per-bar follow the
  time signature and subdivision, so a wider meter naturally holds more. The neck itself is now
  **horizontally scrollable** across the full fretboard (frets 0–15) instead of paging a 5-fret window,
  and selecting a placed note scrolls its fret into view.
- **Power chords in the everyday Insert grid.** The chord picker's quick **Insert** shapes now offer the
  movable **power chord** on both the E-shape and A-shape (replacing dom7, which moves to Build → Movable
  shape) — the root-and-5th pop/rock shape sits alongside the plain major and minor barres. Its label no
  longer calls it a "barre" (it isn't one).
- **Undo and clear on the fretboard editor.** The tap-to-place fretboard (custom scales, custom drills)
  gained **Undo** (step back your last tap) and **Clear taps** (wipe every placed note). Both leave a
  chosen scale **Guide** untouched, so you can reset your notes without losing your tracing reference.
- **Power chords are named when you build one.** Placing a root + 5th in the custom-chord placer now
  reads "Looks like **G5**" — the identifier recognises power chords (previously it needed three notes).
- **Draw your own scale — now at creation too.** The **Generate / Draw your own** switch (and its scale
  guide) is available when you first create a Scales exercise, not only under Edit shape.
- **Play scales in patterns.** A generated Scales exercise has a new **Sequence** control: **Straight**
  (as before), **In 3rds**, **In 4ths**, **Groups of 3**, or **Groups of 4**. Pick one and the run is
  reordered into that classic pattern (e.g. a major scale in thirds — 1‑3‑2‑4‑3‑5) automatically, no
  hand-placement. Ships with a "G Major — in 3rds" starter drill.
- **Draw your own scale.** A Scales exercise now has a **Generate / Draw your own** switch. "Draw your
  own" opens a tap-to-place fretboard where you build a scale or run by hand — the escape hatch for
  shapes the box picker can't generate (whole-tone, diminished) and any sequenced or invented pattern.
  Turn on a **Guide** to ghost a chosen scale + key's notes on the board (whole-tone and both diminished
  scales included) and just tap them up the neck. It plays and animates like any other scale drill.
- **Power chords in the movable chord builder.** Building a chord (Build → Movable shape) now offers a
  **Power chord** quality on both the E-shape and A-shape — the root-and-5th shape you slide to any root
  (E5, A5, …), no third, neither major nor minor. It sits in the default set alongside the barre triads
  and 7ths.
- **Train your ear from the Loops library too.** Every loop in the Practice → **Loops** library now has an
  **Ear** button beside it, so you can open a loop straight into ear training — not just the speed-ramp
  trainer. Tapping the row still opens the ramp; the Ear button opens the same hum-and-sing mode as the
  loop edit sheet.
- **Three more strumming patterns.** The seeded strumming exercises now include **Down-Up Eighths**
  (continuous alternating eighths), **Reggae Offbeat** (the up-stroke "skank"), and **Boom-Chick** (a
  downstroke answered by a muted chuck) — a fuller starter set for the animated strumming lane.
- **More glossary terms.** The Toolkit **Glossary** gained ~30 new entries across chords, scales,
  intervals, technique and general terms — including whole-tone and diminished scales, three-notes-per-string,
  shell voicings, downstroke/upstroke, syncopation and transpose.

## [1.0] — build `1.0.0(2)`, approved 2026-07-28

Went live 2026-08-07, took **zero downloads**, and was removed from sale the same day —
it predates the paywall, ADR 0148's imported-song custody and the Apple Music permission
fix, so nobody should be left on it.

### Added
- **Train your ear on any loop.** A loop's edit sheet has a new **Train your ear** option — an
  away-from-the-guitar exercise: it plays the loop's own audio cycling continuously so you can **hum or
  sing it back**, then listen again and compare. The loop and the song it's from are shown up top, and a
  **tempo control** lets you slow the phrase right down (or nudge it back up) while it plays. Jot **what
  you hear** and it saves to that loop's **Journal** tagged 👂, on the same timeline as your practice
  notes. No score and no right/wrong — you're the judge.
- **Add ear training to a routine.** The **Add to routine** picker has a new **Ear training** bucket:
  pick a loop and it becomes an ears-only block in your routine. During the session it plays the loop for
  you to hum/sing back; tap **Done** when you've got it to move on (no scoring — it's self-paced).
- **Preview loops while building a routine.** Loop and Ear-training rows in the **Add to routine** picker
  now have a play button that **auditions the loop's audio** in place — handy when loops share a name
  like "Loop 5" / "Loop 8".
- **Search the Add-to-routine picker.** A search field filters across everything you can add —
  exercises, loops, songs, and ear-training — so you don't have to drill through buckets to find a unit.

### Changed
- **Toolkit card subtitle now matches what's inside.** The Home **Toolkit** card reads "Your chords & a
  music glossary" instead of "Chords, scales & theory reference" — the scales/identifier/ear sections are
  still to come, so the card no longer promises them.
- **Removed the "Coming Soon" Ear Training and Theory rows** from the New Exercise sheet. Ear training now
  lives on loops (see above) rather than as an exercise type.
- **The chord picker is search-first.** Adding or swapping a chord in a progression now opens a picker
  you can **search** ("maj9", "minor", "e-shape") instead of scrolling one long menu. It splits **Insert**
  (browse existing chords) from **Build** (make a new one), and shows chords as **mini diagrams** in three
  groups — **My chords** first, then **Movable shapes** (common barre grips — tap one and pick any root),
  then **Open shapes**. Managing saved chords lives in **Toolkit → My chords**.
- **The Home screen is grouped into sections.** Instead of one long list of destinations, Home now sorts
  them under headings — **Practice** (Practice · Metronome) and **Your stuff** (Song library · Journal ·
  Toolkit) — so it stays easy to scan as more places are added.
- **Pinch-to-zoom holds the spot under your fingers.** Zooming the practice waveform now anchors to
  where you pinch instead of jumping to the playhead, so the passage you're inspecting stays put as you
  zoom in and out. A new **Zoom follows playhead** toggle (Settings → Transport, off by default) brings
  back the old playhead-anchored behaviour if you prefer it.
- **Placing loops that sit close together is easier.** When you drag a loop's edge near a neighbouring
  loop, the snap-to-edge magnet now eases off in a tight gap, so you can leave a deliberate small space
  instead of the two loops slamming flush. And holding the edge still for a moment mid-drag turns
  snapping off entirely for that drag (a little buzz confirms it) — for placing an edge exactly where
  you want, anywhere.

### Fixed
- **Empty box in the Strum & Chords editor.** The divider between the strum lane and the chord list used
  to sit in its own tall list row, reading as a mysterious empty box between two separators. The strum
  and chord editors now share one row with an inline hairline, so the phantom box is gone (both the New
  and Edit sheets).

### Added
- **Movable 9th chords.** The movable-shape sheet now offers **dominant 9, major 9 and minor 9** grips on
  both the E-shape and A-shape — the funk "9 chord", jazzy maj9 and moody min9 — sliding to any root just
  like the barre and 7th shapes. Because a 9th's shape reaches below the root fret, at a low root it lands
  an octave up the neck rather than off the nut, and the preview names it for you (e.g. "C9", "Fm9").
- **A Journal, all in one place.** A new **Journal** space — the fourth card on Home, in its own warm
  gold — gathers everything you've written and recorded across your loops *and* exercises onto one
  timeline: notes and practice takes together, grouped by day, newest first. Each item says what it's
  about, and you can filter to just **Notes** or just **Takes**, **search** by song, exercise, template
  or date, and flip the order **newest- or oldest-first**. It's a place to look back (takes play right
  there); you still write and edit entries where you always have, on the loop or exercise itself.
- **Tag your note right after a run.** The "Nice work" screen at the end of an exercise or routine block
  now lets you tag the note — 🎯 Goal, ⚡️ Breakthrough, 🧗 Struggle, 📝 Note, 🎬 Session — instead of
  only a plain note, so the way a run *felt* is captured at the truest moment and shows up, filterable,
  in your Journal.
- **A Red Moon cover on the lock screen.** Practising a song now shows the Red Moon crescent as its
  artwork on the lock screen and in Control Center, instead of a blank tile — your songs are your own
  local files with no cover art, so this gives every one a consistent home at that touchpoint.
- **Turn the practice back-off on or off, and set its tempo.** Practice Settings — for both **exercises**
  and **loops** — now has a **Back off** switch (on by default): leave it on to finish each run eased
  *below* command tempo — on clean control, not the edge — or turn it off to end at command. With it on,
  the **Back-off** tempo is editable (with a **Reset to auto** to return to the derived floor), just like
  the reach. When it's off, the back-up step control tidies itself away.
- **Hear your saved chords.** A saved chord's detail screen now has a **Hear** button that sounds the
  voicing so you can check it by ear — a clean synthesized pitch reference (no downloads, all on-device).
  This is the first slice of app-wide *Hear*; sounding scales, arpeggios and intervals rides the same
  new audio engine and follows in later slices.
- **Hear a chord as you build it.** The custom-chord placer and the movable-shape sheet now have a
  **Hear** button that sounds the shape you're forming. On the placer it lights up as soon as one string
  sounds — before you've named it — so you can find the name by ear; on the movable sheet it plays the
  generated chord as you slide it up the neck. Same on-device pitch reference as saved-chord Hear.
- **Hear a scale or arpeggio.** The Scales and Arpeggios editors now have a **Hear** button beside
  **Watch**. Hear plays the box note by note (up, then back down when "Up and back" is on) **and lights
  up each note on the neck in time with the tone** — the highlight and the sound stay locked together,
  including while "Animate exercises" is on. It follows whatever you've picked live: change the root,
  position or octaves and Hear sounds the new box. Tap **Stop** (or leave the screen) to silence it. Same
  on-device tone as the chord previews.
- **Hear picking runs and custom fretboard drills.** The **Hear** button now also rides the picking-run
  editor and the custom note-grid editor, locked to the walking highlight the same way — empty cells in a
  custom drill sound as rests, so the tone stays lined up with the neck.
- **New "Toolkit" space — a home for chords, scales & theory reference.** A fourth card on the home
  screen (in a new indigo/violet accent) opens **Toolkit**, a reference destination separate from your
  practice content. Slice 1 carries two sections: **My chords** — your saved custom voicings now get a
  full screen of their own (a grid of every chord you've kept; tap one for a big diagram with **Hear**,
  **Rename** and **Delete**; **+** builds a new one) — and a searchable **Glossary** of guitar and theory
  terms (sus4, tritone, CAGED, pentatonic, and more). Saving chords from inside a chord exercise still
  works exactly as before — the Toolkit is where the collection is now managed.
- **Chords now tell you what they are on the movable-shape sheet.** The "Looks like…" reading from the
  custom-chord board (ADR 0093) now also appears on the **movable-shape sheet** — confirming that, say, an
  E-shape rooted at G spells **G7**. Purely informational, on-device, never a judgement.
- **Save your custom chords and reuse them.** Built a bespoke voicing you like? Tap **Save to My
  chords** in the custom-chord placer to keep it. Saved chords show up as a **My chords** section at the
  top of the Add-chord (and swap) menu in any progression — one tap to drop one in — and a **Manage…**
  item opens a list where you can swipe to delete. No more rebuilding the same shape for every exercise.
- **The custom-chord board now tells you what you built.** As you place a bespoke voicing, a row under
  the board shows what the shape looks like it's called — "Looks like **Cmaj7**" — with alternate
  readings beside it. **Inversions are recognised and labelled** — a 2nd-inversion B major reads
  "**B/F♯ · 2nd inv**" alongside the plain "**B**", and the board's degree dots line up with the chord's
  root. **Tap a suggestion to use it as the name.** It's purely informational: it never blocks anything and never says a shape is "wrong"; a
  shape that isn't a common chord simply reads "No common name," and you name it yourself. The naming is
  done on-device from music theory (no key assumed, sharp-spelled to match the board).
- **The custom-chord board now scrolls the whole neck.** Building a bespoke voicing, the fret grid
  scrolls up the neck (frets 1–15) with the mute/open row and string names pinned, and inlay dots
  mark frets 3·5·7·9·12·15 for reference — replacing the old paged "Frets 1–5" window. A new
  **Display** menu (matching the scale boards, and sharing their preference) labels each sounded
  string with its **note name**, its **scale degree**, or nothing.
- **Record your practice takes, and listen back.** A **loop or exercise training run** now has a
  record toggle beside **Start training** (off by default). Arm it and a **mic-only** recording of your
  own playing captures automatically for the session — it starts with the run and saves when you stop.
  It records *you*, never the backing track: on headphones you get a clean take by construction, and on
  the phone speaker a hint nudges you toward headphones (the room's audio would otherwise be captured).
  Your takes are reachable from a **Takes** pill on the unit's setup screen — play them back, or swipe
  to delete. Everything stays on your device. (Recording is for standalone practice runs; routine
  sessions stay focused.)
- **Journal & Takes now share one compact row.** On a loop's or exercise's setup screen, the journal
  and your takes are two count pills side by side (each opening its own list) instead of stacked
  previews — so they stay one tap away without crowding the screen as they fill up.
- **Loops now get a count-in too.** Starting a loop training run plays the same 3-2-1 count-in exercises
  already had (respecting your **Count-in** setting), so you're not caught mid-reach at the downbeat.

### Fixed
- **Hearing a saved chord now gives the same tap feedback as everywhere else.** The **Hear** button on
  a saved chord's detail was missing the light haptic the other Hear buttons fire; all Hear buttons now
  behave identically (they share one implementation).
- **Edit sheets no longer close themselves while you're editing.** Opening **Edit** on a song you'd
  just imported, a planner goal you'd just added, or the reps editor on a freshly generated routine
  could dismiss the sheet mid-edit when the app auto-saved — the same defect the loop editor had. All
  of these now stay put through a save.
- **The loop editor no longer closes itself while you're editing.** Opening the edit sheet on a loop (or
  marker) you'd just created could dismiss it mid-edit when the app auto-saved — losing your place. The
  sheet is now anchored to the loop's stable id, so it stays put through a save.
- **Switching loops no longer carries the wrong tempo.** Arming a loop that has no command tempo set now
  plays at 100% instead of inheriting the tempo of the loop you were just on. A loop *with* a command
  tempo arms at that tempo. (Previously a loop with no command tempo could keep the previous loop's
  reduced speed.)

### Changed
- **Cleaner library song cards.** A song card's third line now shows just its **loops and markers**
  (e.g. "8 loops · 1 marker"); the key and BPM moved off the card — they still live in the song details
  sheet. Keeps the card scannable at a glance, with the artist and collection tags unchanged.
- **Less clutter on chord-progression rows.** Removed the secondary "Looks like…" caption from each row
  of a chord progression — the row now reads its name and length only. The same reverse-lookup reading is
  still there when you're building a shape (the custom-chord board and the movable-shape sheet).
- **Internal:** the custom-chord placer's tappable fret board is now a standalone `ChordBoardEditor`
  view, extracted from `CustomChordSheet` (no behaviour change) — keeps the sheet under the file-length
  ceiling and makes the editable board reusable.
- **iPhone-only for v1.** The app now targets iPhone (`TARGETED_DEVICE_FAMILY = 1`) rather than the
  universal iPhone + iPad default. Red Moon is a portrait, phone-first app and was never designed for
  iPad; scoping it to iPhone matches the design, avoids the iPad-multitasking orientation requirement,
  and keeps the store listing to the iPhone screenshots we ship. It still runs on iPad in
  iPhone-compatibility mode; native iPad support can come later as a feature update.
- **Settings explanations now live on each row, a tap away.** Every setting carries a small ⓘ that
  reveals what it does in a popover — the same pattern as the loop editor's practice fields — instead
  of a paragraph under each section. The list reads at a glance while the detail stays reachable.
- **Scale & arpeggio boxes now read by where your hand goes, and open on the shape you know.** The
  position control for Scales and Arpeggios no longer labels boxes with a bare CAGED letter ("E shape",
  "D shape", …) — which, for a minor or modal scale, was the letter of the *relative major* and rarely
  the shape you'd name. Each box is now named by its root — **"root on low E · fret 5"** — with the CAGED
  letter kept as a small caption. A new drill also opens on the **flagship box**: the root-position
  6th-string shape a player learns first (for the minor pentatonic that's the famous 5th-fret box —
  position 5, not 1), flagged **"Most common."** All five positions stay reachable.
- **New-exercise picker reordered, and two drills changed.** The create list is now **Basic, Warm-up,
  Strumming, Picking, Scales, Chords, Chords & Strum, Arpeggios, Legato, Ear Training, Theory**.
  **Fingerstyle** and **Rhythm** are no longer offered (fingerstyle is out of scope; rhythm is already
  covered by Strumming and Chords) — exercises you already made under them are untouched. **Ear Training**
  and **Theory** appear as **Coming Soon** (listed but not yet buildable). **Strum & Chords** is renamed
  **Chords & Strum**.
- **Journal a song loop straight from the loop editor.** The loop edit sheet's **Journal** row (renamed
  from "View entries", tally kept) now opens a full journal you can **write** in — add, edit, and delete
  entries without launching a practice run. Each entry still snapshots the loop's mastery and command
  tempo at the moment you write it.
- **Chord drills start empty and lost the key selector.** Creating a **Chords** exercise now opens on a
  clean **Add chord** button instead of a default G–D–Em–C turnaround you had to clear out first (Create
  stays disabled until you add at least one chord). **Strum & Chords** starts blank the same way — an
  empty groove over no chords, both built from scratch. The **Key** picker and the **Roman-numeral badges**
  (I, V, vi …) are gone from the chord editor and the live practice screen — the chord name identifies
  each chord, and the key added little for its screen cost.

### Added
- **Movable chord shapes.** Building a chord progression (the **Chords** and **Strum & Chords** drills),
  the chord menu — both **Add chord** and the per-chord swap — gained a **Movable shape…** option: pick
  an **E-shape** or **A-shape** barre grip and a **quality** (major, minor, dominant 7, minor 7, major 7,
  sus2, sus4, 6th), choose a **root note**, and it lands as that chord — the same fingering slid up the
  neck. A live diagram shows the result at its fret (e.g. *E-shape · fret 3 → G7*), so a slid barre reads
  as "the open shape moved up." Slid shapes mix freely with the open-shape library in one progression.
  Voicings match how the shapes are **actually played**, not just the theory: the E-shape major 7 is the
  playable shell (A + high e muted, no six-string stretch), and A-shape barres are the common 4-string
  A-D-G-B form (high e muted). *Sixth* is offered on the E-shape only (the A-shape 6 voices its 6th on
  the muted high e). The library **Bm** now shows the same 4-string A-shape barre.
- **Custom chord placer.** The same chord menus gained a **Custom chord…** option for any voicing the
  curated shapes can't express — jazz shells, extensions, altered dominants, D-root shapes, anything
  bespoke. It opens a **full-screen, tappable chord box**: tap a fret to place it on that string, tap the
  same fret again to clear it, and tap the **✕ / ○ above a string** to mute or open it. A position control
  slides the window up the neck, so a shape can sit anywhere. Each sounded string shows its **degree** from
  the lowest note (R, 3, 5, ♭7 …), so you can see the intervals as you build. Name it and it lands in the
  progression like any other, mixing freely with open shapes and slid grips.
- **Seven more scales in the scale library.** The **Scale** picker now offers the five remaining modes of
  the major scale — **Dorian, Phrygian, Lydian, Mixolydian, Locrian** (Ionian and Aeolian already ship as
  *Major* and *Natural Minor*) — plus the two **bebop** scales, **Bebop Major** (the major with a chromatic
  ♯5) and **Bebop Dominant** (Mixolydian with a chromatic ♮7). Every one is a real CAGED box in your chosen
  key and position, correct by construction, with the modes also available as **3 Notes / String** runs.
- **Scales can now span the neck, not just sit in one box.** A scale drill gained a **Layout** choice.
  Pentatonics offer **Extended** — one long diagonal run that links three boxes up the neck with a
  same-string slide into each new box, with the board following the climb and dimming the boxes you're
  not currently on. There are the **two** canonical extended fingerings (the *A shape*, sliding on the A
  and G strings, and the *D shape*, sliding on the D and B strings); both slide by a clean whole-step,
  and **Up and back** retraces the diagonal on the way down. Major and minor scales offer **3 Notes /
  String** — three tones on every string from the low E to the high e, the even,
  alternate-picking-friendly shape that covers the whole neck. Every existing scale stays a single-box
  run exactly as before, and two new starters ship: *A Minor Pentatonic — Extended* and *G Major — 3
  Notes Per String*.
- **Scale and arpeggio positions now read as CAGED shapes.** The Position control in the scale and
  arpeggio editors shows the shape letter you actually recognise — *E / D / C / A / G shape* — instead
  of a bare "Position 1…5".
- **A climbing run now highlights the position you're on.** When a warm-up or picking run climbs the
  neck in several passes, the board keeps the pass you're currently playing at full strength and gently
  fades the other passes back — so your eye locks onto the hand position that matters right now while the
  rest of the run's shape stays visible as context. A single-pass run, and every scale or custom drill,
  looks exactly as before.
- **The fretboard now follows your hand up the neck.** When a warm-up or picking run climbs past a
  comfortable board (about eight frets), the board no longer crams the whole neck into a sliver — while
  the run walks, it shows a hand-width window that *follows* the sounding note. It only ever scrolls
  when the note actually reaches the edge, and when it does it favours showing the frets *coming up* over
  the ones behind — so it shifts rarely (just a couple of times over a whole neck-climb) and stays easy to
  track. A gentler climb that already fits the board, and every short run, stays a full static diagram.
- **Warm-up and picking runs can climb the neck and go diagonal.** A fretboard run (the generative
  warm-up / picking / legato editor) gained a **Movement** section, tucked under a disclosure so a
  plain warm-up is still four taps. Inside: **Shift up after each run** climbs the pattern a few frets
  each pass over a **Passes** count (a chromatic-climb-up-the-neck), **Stagger per string** lands the
  pattern higher or lower on each successive string (a diagonal), and — when a run comes back —
  **Coming back** picks how the descent is fingered: *Retrace* (today's strict path reversal, each
  string 4-3-2-1) or *Restate* (re-state the ascending 1-2-3-4 on each string walking back). A shift
  that walks the hand up one string is drawn as a **slide arrow** on the board — a static teaching cue
  that also reads under Reduce Motion. All controls default off, so every existing run is unchanged.
- **Finishing a loop practice run now asks how it went — and offers to bump it up.** When a loop's
  training run reaches the top and finishes on its own, you land on the same completion screen as an
  exercise: rate how clean it felt (optional), jot a note (optional), and — if you summited above the
  tempo you own — an opt-in **"I own this now — move command up"** toggle, all saved together. Before,
  a finished loop run just dropped you back on the setup screen with nothing recorded.
- **Practice a loop straight from its edit sheet.** Once a loop has a command tempo set, its edit sheet
  (hold a loop on the waveform) shows a **Practice now** button that takes you straight into the loop's
  training run; finishing or backing out returns you to the waveform where you started.
- **Set how long you hold at command tempo.** The command plateau — the flat top of the practice
  staircase where you consolidate at the fastest tempo you own — used to be a fixed length. There's now
  a **Command** control in the Steps panel (on both exercises and loops), so you can make the hold shorter
  or longer: an exercise holds in bars ("≈ 16 bars"), a loop in passes through the region ("≈ 4 passes").
  It appears everywhere the other step controls do — the standalone run screens and inside a routine. (The
  phase is labelled **command** throughout — on the staircase chart, the step control, and the summary —
  rather than the earlier "dwell" jargon.)
- **Repeat a routine block.** In the routine editor, tap a block while editing to set how many times
  it repeats (1–9), so you can say "run this warm-up three times before moving on." A repeated block
  shows a small `×N` badge in the routine, and the estimated length accounts for it. In the player, a
  repeated block runs back-to-back with a **"Rep 2 of 3"** counter on the progress strip; the Done
  screen (mastery + note) appears only after the last rep, and **Skip** jumps past any remaining reps
  to the next block.
- **Set your own target tempo.** The **Reach** — the goal speed above the command tempo you own — used
  to be fixed at an automatic "a little faster." Now you can edit it directly, on both exercises and
  loops: nudge or type the Reach in the run setup (Practice Settings) or the exercise's Tempo section,
  and it sticks. A **Reset to auto** button appears whenever you've set a custom goal, and the caption
  switches from "auto · +X" to "custom goal" so you can tell at a glance. A target always sits above the
  tempo you already own — promoting your command up to (or past) a custom target automatically hands the
  reach back to auto above your new command.
- **Import a whole batch of songs at once.** The library's **+** now lets you pick several audio files in
  one go instead of one at a time. Each file's waveform is decoded off the main thread with an
  "Importing N of M…" progress card, so the app stays responsive, and files that can't be read (empty,
  DRM-protected, unsupported) are skipped without aborting the batch — the good ones still import, and a
  short summary tells you which were skipped. A confirmation alert reports what imported ("Songs added —
  Imported 3 songs"), and importing from the **home screen** also drops you into the song library
  afterwards so you can see what landed; importing from the library stays put.
- **A tighter practice screen — more room for the waveform.** The song header is now a compact
  title / artist stack with the mastery stars beside it, and the empty navigation band above it is gone
  (a compact back button now sits inline with the title), so the whole cockpit rises toward the top of
  the screen; the song length (which duplicated the ruler/minimap) is dropped from the header, and the
  transport bar is a touch shorter. A new **Show minimap** setting (Settings → Transport, default on)
  hides the full-song overview strip under the waveform to give the waveform and loops even more room.
- **Marker labels surface as you play up to them.** As the playhead nears a marker, that marker's
  label floats as a small chip just below its triangle at the top of the waveform — one active label at
  a time (the nearest marker), so you read what a section is without opening the Markers panel. A new
  **Show marker labels** setting (Settings → Transport, default on) turns this off, keeping labels in
  the Markers panel only. When you're zoomed out far enough that marker triangles would overlap, they
  collapse into a single count chip (e.g. "3") instead of smearing together.
- **The Journal's "Add entry" is now a clear full-width button.** The composer's Add-entry control is a
  full-width primary pill, greyed out until you've actually typed something and filled in once there's
  text — so it reads plainly as the button to press rather than a faint list row.
- **Strumming exercises now sound their pattern.** A strumming or Strum & Chords drill's metronome —
  both in the block preview's **Hear the strum** button and **during the actual run** — follows the
  pattern's down / up / accent / mute rhythm (rests stay silent) instead of a plain click, so the audio
  matches the animated lane. The count-in stays a steady pulse so you can still count in. It's a rhythm
  reference, not the chord tone (the metronome click has no pitch). A **Strumming click follows the
  pattern** setting (Settings → Practice, default on) switches the run back to a plain steady
  metronome you strum the rhythm against; the preview's Hear the strum button always plays the pattern.
- **A routine block now finishes on a Done screen — manual advance by default.** When a block
  completes on its own it no longer jumps straight to the next one; it lands on a single Done screen
  with the completion beat, an *optional* mastery tap (pre-filled from the drill), an *optional*
  inline note, and one **Continue / Finish** that commits both in a single action. This collapses the
  old separate two-step reflection sheet. A new **Advance automatically** setting (Settings → Routines,
  default off) restores the old auto-advance; a deliberate Skip always bypasses the gate, and
  songs/rests (no journal) advance without an empty screen. Replaces the previous *Reflect after each
  block* setting.
- **Preview every routine block before you start.** Tapping an **exercise or loop** block in a routine
  (read-only mode) opens a read-only preview so you know exactly what you'll play and how: an exercise
  shows its content (fretboard / strum / chords) + tempo anchors + the training staircase and a short
  **command-tempo metronome preview**; a loop shows its source + speed + staircase and plays a few
  seconds of the **loop's actual audio**. Deeper tuning (nudging the command tempo) stays behind the
  exercise preview's **Details** button, committed through the same setter the run screen uses.
- **The Done screen shows what's up next.** After a block, the Done screen now previews the next
  exercise/loop (skipping past rests) so you know what you're continuing into.
- **Routines play straight through.** Because every block is previewable up front, tapping **Start** now
  runs straight into the first exercise (after the count-in) instead of waiting on a per-block preview.
  Turning *Auto-start blocks* off still makes every block wait for a manual start.

### Changed
- **The loop run's pre-run "promote" button is gone.** Promotion now happens *after* a run you actually
  completed (see the completion screen, above), not as a claim you tap beforehand — matching how
  exercises already work.
- **The home screen now leads with the brand colour.** Practice — the app's most-used space and the big
  "Start today's session" button — wears the brand **teal**, the Metronome moves to **plum**, and the
  Song library takes a warm **terracotta**, for a teal · plum · terracotta home. Mastery dots follow the
  brand teal. (Groundwork for a selectable "Blood Moon" terracotta theme, coming next.)
- **The exercise ⓘ info sheet is now purely for reading.** It's been reordered so the **description**
  comes first, then your **progress** (mastery, last practised), the **feel** (meter/subdivision), and
  the **training-routine shape**, with the template chip moved to the bottom. Tempo is **no longer
  edited here** — you tune the command and reach on the run screen (and, inside a routine, on the block
  itself) — and neither is the drill's **shape**: the finger pattern, scale, chords or strum lane now
  live behind an **Edit shape** button on the run screen (see below), so the info sheet only shows and
  lightly annotates what an exercise is.
- **Edit an exercise's shape right next to the board.** The per-template content editor — the finger
  pattern and reach of a run, the scale or arpeggio and its root, the chord progression, the strum
  lane, or a hand-placed fretboard grid — used to be buried inside the ⓘ info sheet. It's now a
  compact **Edit shape** control in the top-right of the board preview on the exercise run screen,
  opening a focused editor with its own live walk-through. It appears **only in the library**; inside
  a routine an exercise stays tempo-only.
- **The exercise ⓘ info sheet is leaner.** The redundant "Training routine" staircase preview is gone
  (you tune that staircase on the run screen, where it already lives), and the template row is tighter,
  so the sheet reads as description → progress → feel → template.
- **Reopen a recent routine to look before you leap.** Tapping a card in the home screen's **Recent
  routines** rail now opens that routine's **detail screen** (its blocks, with Edit and Start) instead
  of dropping you straight into the player. You can glance at what's in the session or tweak it first;
  the routine library's ▶ still starts a replay directly.
- **The one-shot "Watch" preview only shows when it's actually needed.** On the fretboard editors,
  Watch (a single walk-through of the shape) used to always be present. Now it **hides when
  "Animate exercises" is on** — the board is already walking continuously, so the one-shot is
  redundant — and **shows when animation is off or Reduce Motion is on**, where it's the only way to
  see the shape move. The motion-averse escape hatch stays exactly where it matters.
- **Inside a routine, an exercise no longer looks like the library editor.** Opening an exercise from a
  routine — whether previewing a block before you start or reaching it mid-session — used to show the
  *same* full run editor as the library (promote, Save, the journal, the meter picker, "Start
  training"), which made "the exercise in my routine" hard to tell apart from "the exercise in my
  library." Now the routine surfaces keep only the **Practice Settings** panel — the tempos and step
  granularity you'd actually tune per routine, collapsed by default — and drop the library-only
  affordances (promote, Save, journal, meter). The block preview writes changes straight through; a
  live-session block still runs its full ramp, count-in and staircase and commits any tweak when you hit
  Start. Promoting, saving and journaling still live in the library run screen, the one full editor.
- **The practice transport bar no longer shows a duplicate timecode.** When no loop was active, the
  transport bar's centre displayed the playback time — the same value already shown by the time bubble
  that rides the playhead on the waveform. The redundant readout is gone; the row keeps its height, so
  nothing shifts, and the playhead's time bubble still tracks as before.
- **"Promote" now comes after a run, not before it.** The pre-run "I own X now — promote" button on the
  exercise setup screen is gone. Instead, when a training run **finishes on its own** — you held the
  command tempo and summited the reach — you land on the **same finish screen a routine block uses**: a
  completion beat, an optional "how clean did that feel?" rating and note, and an optional **"Move
  command to {reach}"** toggle. Flip it and tap **Finish** and the drill steps up (saved right away);
  leave it off to keep the tempo where it is. The bumped-to value **defaults to the reach but is
  editable** — a −/+ stepper lets you set a custom command you feel you own (anywhere above your current
  command, up to the max). If there's nothing above your command to move to, there's no toggle — just
  the completion. It's an offer, never a score — the app still never grades how you played. Inside a
  **routine** the same toggle rides that Done screen (which now also has a top-left chevron to leave the
  routine); with auto-advance on (no Done screen) nothing is bumped.
- **One consistent way off the keyboard everywhere.** Every text field that the keyboard's Return key
  can't dismiss — the multiline note fields (finish-screen note, journal composer and editor, exercise
  description, song notes) and the number pads (tempo entry, metronome BPM, the automator's fields, the
  waveform BPM sheet) — now carries the **same checkmark button** in its keyboard bar to close it. The
  couple of fields that previously showed a text "Done" were switched to the checkmark so the affordance
  reads identically across the app.

### Removed
- **The greyed-out "Sound soon" button is gone.** The fretboard editors carried a disabled
  `speaker.slash` "Sound soon" button that advertised an audio preview with no backend — it did
  nothing. It's been removed. A real pitch audition is still planned; the underlying audio boundary is
  kept in place so it can slot in later without touching these editors.

### Fixed
- **The add-song button on the home screen is now a clean solid green.** It used to show a faint pale
  ring/edge (the iOS 26 nav-bar glass sitting behind it); that background is now suppressed so the green
  disc reads flush.
- **A scrub on the waveform lands where you let go, not on the nearest beat.** Dragging the playhead to a
  point *between* beats used to get yanked onto the pulse — with a dense beat grid, the playhead felt
  magnetized and you couldn't land it where you meant. A **scrub** now catches only the sparse landmarks
  (markers and saved-loop edges), dropping the beat grid, so a deliberate scrub between beats stays put
  while still catching a marker or loop edge you were aiming at. A quick **tap** is unchanged — it still
  jumps to the nearest structure, beats included — so "take me to that beat" stays one tap. This is the
  same rule the minimap already used; the two seek surfaces now share it. (ADR 0080)
- **The practice staircase's labels line up with their steps.** The `<n> BPM` signpost is meant to mark
  the command tempo (the wide dwell bar); when the **Dwell** was set to a single interval, the command
  bar was no longer the widest, so the label jumped to the warm-up bar and showed the warm-up tempo.
  It's now pinned to the command step by tempo, whatever the dwell length. The phase captions
  underneath were likewise on an even three-way split, floating off their unequal-width bars; each now
  sits **centred under the bars it names** — "warm-up" over the climb, "dwell" over the command bar, and
  "reach" and "back off" as **two separate captions** over the ascent and the descent (each omitted when
  that phase has no bars). The dwell caption is also shortened from "dwell at command" to just "dwell".
- **A loop's Focus and Type now actually change in its edit sheet.** On the waveform, opening a loop's
  settings and picking a **Focus** (Backburner / Active / Sharpening) or **Type** (Lick / Riff / Chords /
  Passage) did nothing — the dropdown needed several taps to even register and the choice never stuck, so
  those fields felt frozen. They were the only two fields built on an interactive picker inside the row's
  value slot, which is unreliable at the sheet's partial height; both are now a tap that opens a simple
  options sheet and writes the choice immediately.
- **The screen no longer sleeps during a routine session's rest or completion screens.** The
  keep-awake modifier (ADR 0050) was on every block run screen (exercise/loop/song) but not on the
  routine player's between-blocks **rest** countdown or its end-of-session summary. Leaving a block
  re-enables the idle timer, so a long enough rest — or lingering on the finished screen — could let
  the phone lock mid-session. Both phases now hold the screen awake like the run screens do.
- **Count-in now counts a full bar and the exercise starts on the downbeat.** The count-in was
  off by one beat in every meter: it captured its start beat as the pre-start `-1` (the beat before
  the first click), so a one-bar count-in in 4/4 showed only **3·2·1** and engaged on the *last* beat
  of the bar rather than the downbeat — the first note (and the climb) landed a beat early, out of
  step with the click's own downbeat accent. It now anchors to the first *heard* beat, so 4/4 counts
  **4·3·2·1** and the exercise begins on the next downbeat; the engage beat is now a bar downbeat in
  every meter (3/4, 6/8, …), locked in by a unit test on the pure boundary math. This is the deeper
  cause behind the fretboard walk starting on the wrong beat, and it corrects the free-play automator
  count-in too.
- **Scales and arpeggios now always start their walk on the low E, and the board no longer pops in
  after the count-in.** Two related fixes on the live practice fretboard:
  - *Right note.* The generated box always put the lowest-pitched note first in the data (`CAGEDShape`
    sorts ascending) — the bug was in playback. `FretboardView` read the engine's raw absolute beat,
    and a run's length rarely divides evenly into the count-in (unlike a strum pattern, always
    re-gridded to exactly one bar), so the walk could enter mid-shape (sometimes on the high e). It
    now pins its origin to the beat the **count-in clears** (the first musical downbeat), so note 0
    always lands there.
  - *No pop-in.* The board used to be **replaced by the count-in beat dots** and then reappear when
    the music started, so the walk and the whole board arrived at once as an abrupt pop. The fretboard
    surface is now shown **throughout the count-in**, sitting fully plotted but static; only the walk
    begins, one bar in, on that first downbeat.
- **Strum, chord and Strum & Chords surfaces no longer pop in after the count-in either.** The
  follow-up to the fretboard fix above: the three remaining template surfaces were still *replaced by
  the beat dots* during the count-in and cross-dissolved in when it cleared. They now get the fretboard's
  treatment — shown **throughout the count-in**, fully plotted but static (the strum lane un-lit, chord 1
  on "Get ready"), engaging only on the first musical downbeat. Each now anchors its pattern/progression
  to the beat the **count-in clears** rather than to when it appears (the engine's `currentBeat` counts
  *through* the count-in, so `StrummingLaneView` gained the same `originBeat` anchor `ChordChangeView` /
  `StrumChordsView` already used). With nothing swapping mid-count, the `ZStack`/cross-dissolve in
  `ExerciseTemplateSurface` is retired for a plain conditional. Every exercise template now behaves
  identically across the count-in.
  - The creation-time preview (`FretboardDrillPreview`) had the wrong-note issue too in its
    free-running (non-Watch) animation, phased off raw wall-clock time — it now anchors to its own
    appearance instead, and moved to its own file in the split.

### Added
- **A generated session now shows how long it'll actually take, against your chosen length (planner
  review R3).** The review screen carries an **Estimated length** readout with a soft over/under-budget
  hint (e.g. "About right for your 30 min" / "A touch over…") — never a gate, just guidance. The
  estimate is now derived from each exercise's real **ramp staircase** (warm-up → dwell → summit →
  backoff, timed at each plateau's own tempo and meter) instead of a flat 12-minute default, so it
  reflects what a session actually costs; loops (region × repeats) and songs (duration) already did.
  Blocks also gained an additive **`reps`** field (defaults to 1) the estimate accounts for.
- **A goal can now target any skill, not just the ones its template seeded (planner review R2).** The
  goal editor gained an **Add skills** button that opens a searchable, family-grouped picker over the
  whole technique catalog (Picking hand · Fretting & legato · Fretboard knowledge · Scales & improv ·
  Rhythm & timing · Ear & musicianship · Repertoire & creativity). Search matches skill names (case-
  and accent-insensitive); there's no free-text — you can only pick real catalog skills, since an
  unknown skill would schedule nothing. Adding a skill drops it into the goal's trimmable list (and
  reveals the target-song picker if it's a repertoire skill).
- **The home hub was reworked around today's session (planner review R1).** The front door now leads
  with **Start today's session** — a filled primary button that generates a fresh, goal-adaptive
  session (set your goals once; every run adapts). Below it: **Jump back in** (your last song,
  unchanged), a new **Song library** nav strip in its own blue identity (matching the Metronome and
  Practice strips for a blue · teal · plum triad), the Metronome and Practice strips, and a new
  **Recent routines** rail — the last three routines you actually *practised*, each a one-tap exact
  replay. Settings moved to the top-left; adding a song is now a solid green **+** disc in the top-right. The old
  "Your progress" stats strip and the inline song-preview list were dropped. Practice's planner entry
  was also reframed from "Build today's session" to **"Today's session"** so the verb no longer clashes
  with a Quick session.
- **Generated sessions can be named right on the review screen (planner review R1b).** A just-built
  session (goal-driven or Quick) now shows an editable **Name** field inline on its review screen — no
  longer hidden behind the Save button — so the routine you'll keep going back to is easy to name
  before you Save or Start it.
- **Loops can now feed technique goals (V2 planner Slice 4, ADR 0074).** Tag a loop with a skill
  bucket — the loop tag editor offers ✨ **Picking / Legato / Scales / …** suggestions — and the
  planner's technique goals will schedule that loop alongside your exercises, not just when you're
  learning its song. It reuses the existing loop tags (no new setup), it's entirely opt-in (untagged
  loops behave exactly as before, surfacing only via a "learn this song" goal), and it stays coarse:
  a "Picking" loop answers any picking goal. All matching is pure and unit-tested.
- **Build today's session — the practice planner is live (V2 planner Slice 3, ADRs 0014–0016/0015).**
  Practice's "Build today's session" entry is no longer a placeholder: it opens a planner where you
  pick how long you have (**Quick 15 / Focused 30 / Full 60**, default short), keep a short list of
  **goals**, and tap **Generate** to get a ready-to-run session. A **goal editor** starts from one of
  four curated templates ("Play a specific song", "Build speed", "Improvise in a style", "General
  progress"), then lets you name it, set its priority (**Low / Normal / High**), trim its skills, and
  — for a "learn a song" goal — pick the target song; editing adds a **met** toggle and delete. The
  generated session opens as the same **provisional** routine you review before it's kept (Save to
  name-and-keep, or Start to run it now; back out and it's discarded). With no active goals, Generate
  falls back to a due-based Quick session so it always produces something.
- **Goals feed the planner (V2 planner Slice 2, ADR 0073).** The planner's front-half now turns
  what you *want to get better at* into what to practise. A **goal** carries a set of skills (from a
  curated technique taxonomy) and an optional target song; the planner expands your active goals into
  a ranked pool of your own exercises, loops and songs, then lays them out into a session — the same
  ready-to-run routine the Quick session produces. Coarse, honest matching: a "sweep picking" goal
  surfaces all your Picking drills (no per-exercise tagging in V2). A goal weighted harder pulls its
  skills up; a skill whose prerequisites you haven't rated yet is *gently* down-weighted (it still
  appears, just later — the app never refuses to schedule what you asked for); marking a goal met
  drops it from the next session. Four in-house goal templates ("Play a specific song", "Build
  speed", "Improvise in a style", "General progress") seed sensible skill sets. All selection logic
  is pure, unit-tested (the ADR 0015 property list). The goal-editor UI ships in Slice 3 (above).
- **Quick session — the practice planner's first surface (ADR 0072, V2 planner Slice 1).** A new
  ✨ button in the Routines library generates a ready-to-run session from your exercise library and
  opens it as a **provisional** routine you review before it's kept — nothing lands in the library
  until you explicitly **Save** it (with a chance to rename; the default is dated and unique, e.g.
  "8 Jul Quick Session", "… 2" for repeats the same day) or **Start** it. Back out and it's discarded.
  It ranks drills by **dueness** — how long since you practised each,
  softened by how well you've *rated* you own it (you set the rating; the app never scores your
  playing, ADR 0070) — leads with a least-recently-used warm-up, keeps focused blocks short with
  rests between them, and finishes on the most-due drill (the practice-science session shape, ADR
  0014). No goals yet — that's the next slice; this already turns "I have 15 minutes" into a real
  routine. Exercises gain a self-rated **mastery** dot rating and a **last-practised** readout on the
  detail sheet, mirroring loops. The selection ranking and session layout are pure, unit-tested logic.
- **Routine detail screens now have a bottom "Start" button.** Every routine's overview (hand-built
  or generated) carries a pinned Start button that launches the player, so previewing the blocks and
  starting the session are one screen apart — no more launching blind from the library row.
- **Swap the transport's Loop/Marker sides (Settings → Transport).** The big idle Loop and Marker
  buttons flanking the practice transport bar can now be swapped left-to-right from a new **Transport**
  section in Settings. Default is unchanged — Marker on the left, Loop on the right; the toggle only
  moves the idle controls (while a loop is active the compact column and its colour strip keep their
  places). Persisted like the other Settings preferences.
- **Starter routines (ADR 0066 / 0071).** The Routines library ships three curated, in-house starter
  routines — **Morning Warm-up**, **Picking Builder**, **Rhythm & Changes** — seeded once on first
  launch (after the starter exercises they string together) so a new Practice space isn't empty. Each
  is an ordinary routine afterwards: fully editable, fully deletable, and a deleted preset stays
  deleted.
- **Song blocks in routines — audio-only play-along (ADR 0066 / 0071).** A routine can now include a
  **song** you play along to, not just exercises and loops. The picker gains a **Songs** bucket
  (local/iCloud files only — Apple Music can't be time-stretched, ADR 0001), and in the player a song
  block runs a minimal **play-along**: a fixed play-along speed you set (adjustable live, **no ramp** —
  a song is an open jam), play/pause, and −10s/+10s seeks over a live position bar. By default a song
  **loops** and the routine moves on only when you **skip** it; a new **Settings → Routines** toggle
  ("Loop song blocks", default on) lets you instead play it through once and auto-advance. The
  play-along is judgement-free (no scoring, ADR 0070).
- **Routine player & editor polish (ADR 0071 follow-up).** A batch of player/editor refinements:
  - **Auto-start** — in a routine, each block after the first begins on its own; loop blocks get a
    brief **3·2·1 count-in** (visual + haptic) before they start. Exercise blocks skip the visual
    count-in and rely on the metronome's own audible count-in, so you hear a single lead-in rather
    than a doubled one. Auto-start is governed by a new **Settings → Routines** toggle ("Auto-start
    blocks", default on).
  - **Session progress strip + navigator** — a slim per-block bar under the nav bar with **Start /
    Finish** markers and the current block highlighted, flanked by **‹ previous / next ›** chevrons
    (the one place session navigation lives), replacing the cramped "N of M" by the close button.
  - **Numbered blocks** in the routine detail/editor list, so the sequence is clear at a glance.
  - **"Up next"** preview on the rest screen, and a configurable **rest length** (Settings →
    Routines, 5–60s).
  - **End-of-block reflection** — when a block finishes, an optional journal prompt lets you jot a
    note before moving on (skippable; "Reflect after each block" setting, default on), and the
    session ends on a **judgement-free recap** of what you practised (no scores, ADR 0070).
  - **Editing is gated behind Edit** — opening a routine is read-only; the name field, Add/Insert and
    delete/reorder controls appear only after tapping **Edit**, with Save committing and Cancel
    discarding.
  - **Loop runs now collapse their settings** — a loop's tempos/reps/steps sit behind the same
    collapsible **Practice Settings** disclosure an exercise uses, so the run opens on the summary +
    staircase.
- **Practice routines — the auto-advancing player (ADR 0066 slice 3 / ADR 0071).** A ▶ on each
  routine row runs the session full-screen, and each block is the **real run screen** —
  the same fretboard/strum/chord preview, Practice Settings, ramp staircase, promote and journal you
  get running an exercise or loop on its own, now with session **progress** ("2 of 5") and a **Skip**
  control. When a block finishes its command-ramp naturally the session **auto-advances** to the
  next; rests are a short fixed countdown — so a hand-built routine needs no per-block minutes.
  Deliberately **judgement-free (ADR 0070)**: no scoring, no accuracy, no pass/fail — completion is
  the material's length, and the aim is *controlled discomfort, not clean reps* (the ramp pushes at
  and past your command tempo). Orphaned blocks (a deleted unit) are skipped; song blocks — an
  audio-only branded play-along on DRM-free files — are the following slice.
- **Deeper add-unit picker — two levels, like Apple Music.** The routine editor's picker now drills
  a level further: **Exercises** group by their **template** (Strumming, Scales, …) and **Loops**
  group by their **song**, each sub-bucket opening its own unit list — Library → Artists → tracks.
  Recently Added is unchanged.
- **Practice routines — manual authoring (ADR 0066, slice 2).** A **Routines** entry in the
  Practice hub opens a routines library where you build a session by hand: create a routine,
  name it, add **exercise** and **loop** blocks, insert rests between them, and drag to
  reorder. The add-unit picker is structured like the Apple Music **Library** root —
  **buckets** you drill into (Exercises, Loops) over a **Recently Added** shortcut, with
  exercises first (the exercises-first direction). Editing is **sandboxed with an explicit Save**: changes only
  persist when you tap Save; Cancel or leaving discards them, so a half-built or abandoned
  routine never lands. Deleting a routine leaves its referenced units untouched; a unit
  deleted elsewhere shows as a skipped "Unit removed" block rather than breaking the routine.
  Song blocks are intentionally deferred until the player can run them (slice 3). Authoring
  only — the auto-advancing player is the next slice.
- **Practice routines — the session container (ADR 0066, slice 1).** New `Routine` and
  `RoutineItem` SwiftData models: a routine is an ordered list of typed blocks
  (`focused` / `warmup` / `play` / `rest`), each non-rest block **referencing** exactly one
  practice unit — an `Exercise`, `Loop`, or `Song` — via typed optional relationships (the
  ADR 0058 polymorphic pattern). Order is explicit (`RoutineItem.order`), and deleting a
  referenced unit **nullifies** the block's link rather than deleting the routine (the block
  becomes orphaned and a future player will skip it). A pure, SwiftData-free `RoutineBudget`
  layer holds the pacing rules distilled from the planner science (ADR 0014): only `focused`
  work is budgeted, focused blocks cap at 20 min and split beyond it, and rests are proposed
  between adjacent focused blocks. This is the model substrate only — authoring UI and the
  player are later slices. Additive schema (new models + nullify inverses on
  `Exercise`/`Loop`/`Song`); 26 unit tests cover the pure rules and the model, incl. the
  nullify delete rule. *Migration still to be device-verified before merge.*
- **Watch replaces the per-editor Animate toggle.** Every fretboard-family editor (Scales,
  Arpeggios, the generative run editor, the custom-grid editor) had a duplicate **Animate** toggle
  inside its Display menu, alongside the **Watch** one-shot preview button that already covers "see
  it move once" without flipping a global, off-by-default-for-photosensitivity preference. Since
  Watch makes the toggle redundant in every place it appeared, it's gone from all four Display
  menus; the underlying preference is unchanged and still reachable from Settings → Motion →
  "Animate exercises" for anyone who wants the board to walk continuously while editing.
- **Strum & Chords template — a strum groove over a chord progression (ADR 0065).** A new
  **Strum & Chords** template composes an existing `StrumPattern` groove with a `ChordProgression`,
  wrapped in a new `StrumChordSheet` payload. The live surface stacks the chord-changing view over
  the strumming lane, both reading off **one shared beat origin** (the first post-count-in downbeat)
  but wrapping on their own independent cycle lengths — there is no reset that restarts the groove on
  a chord change, so a groove whose length divides evenly into each chord's hold (the shipped
  **"Groove — Pop Changes"** starter: the folk D-DU-UDU pattern under the G·D·Em·C turnaround) simply
  reads as locked, by construction. The create sheet and the exercise detail sheet both offer the
  `StrumPatternEditor` and `ChordProgressionEditor` stacked as one authoring section.
- **Strumming accents and mutes (ADR 0065).** A strum slot now carries an independent **accent**
  flag alongside its direction, and a new **mute** direction ("x" — a percussive chuck) joins
  down/up/rest. The editor's tap-to-cycle gesture now steps **down → up → mute → rest**, and a
  **long-press** flips the accent on whichever direction is showing (a no-op on a rest); both the
  live practice lane and the editor draw an accented stroke heavier and a touch larger, and — after
  on-device testing showed the haptic landed but the weight/scale change alone didn't read at a
  glance — a literal **`>` mark** above the stroke. The payload bumps to **schema v2** — a
  decode-time upgrade reads an older bare-direction blob straight through, so no store migration is
  needed. Ships a seeded **"Strumming — Syncopated Mute"** starter demonstrating both (one-time key
  `practicePresetsSeeded.v7`).
- **Display-menu row added to the remaining fretboard editors.** The generative run editor
  (Warm-up/Picking/Legato/Fingerstyle) and the custom-grid editor now carry the same **Display**
  menu (note-caption mode) and **Watch**/sound-preview controls as the Scales and Arpeggios editors
  — a gap the fretboard-polish slice deliberately left open. The custom-grid editor also gains a
  live `FretboardDrillPreview` above its placement board, so a hand-placed drill can be watched for
  timing before it's saved, not just generated runs.
- **Fretboard polish: inlay markers, CAGED-shape labels, and a one-shot preview (ADR 0065).** The
  fretboard board now draws the standard **position-marker dots** (single at 3·5·7·9…, double at
  12/24) that fall within the visible window, the same orientation cue as the wood inlays on a real
  neck. The Scales and Arpeggios editors now caption the position as **"E shape · 1 of 5 · fret 5"**
  instead of a bare "Position 1" — the CAGED letter is what a player actually recognises the shape as,
  and it resolves the earlier mismatch between our fixed E-shape-first numbering and the classic
  minor-pentatonic box order. A new **Watch** button plays a single walk-through of the shape on tap,
  independent of the global animate preference (and not gated by Reduce Motion, since a deliberate
  one-shot pass is a different thing from sustained flashing) — restoring "watch it before you save"
  for anyone with animation off by default.
- **Chords template — change chords cleanly on the beat (ADR 0065).** A new **Chords** category:
  author a **progression** of chord voicings, each held for a number of beats, and the run screen
  shows the current chord's diagram large with the next chord previewed, swapping on the beat as the
  click runs. Built on a shared **`ChordVoicing`** model — one geometry drawn by a standard vertical
  chord diagram — with an in-house library of open shapes, sevenths, two barre forms, and triads. A
  **triad is just a three-note voicing**, so the earlier "CAGED + triads" idea folds in here rather
  than as its own category. Each diagram shows a **Roman-numeral badge** (I, V, vi, IV …) read against
  a **key** you set on the progression (or inferred from the first chord), major or minor. Which chord
  is active at any moment is pure, unit-tested timing math (`ChordProgression`); the view is a thin
  skin over it, and the progression is **anchored to the first musical downbeat** so the count-in
  never eats the first chord's bar. Ships a seeded **"Pop Changes — G · D · Em · C"** starter
  (one-time key `practicePresetsSeeded.v6`).
- **Exercise content templates — foundation + strumming (ADR 0065).** An exercise renders a
  "what to play" surface over the shared metronome clock, driven by an optional versioned
  `Codable` **`templatePayload`**. The first surface, **strumming**, animates a down/up/rest
  arrow lane with the current slot lit as the click runs; templates with no bespoke surface fall
  back to the beat dots. Which slot is active at a given moment is pure, unit-tested timing math
  (`StrumPattern`); the lane is a thin skin over it.
- **Exercises are created from a template, and the library groups by it (ADR 0068).** Creating
  an exercise now **starts with a template** — Strumming, Scales, Chords, Picking, Legato, … —
  a first-class choice that decides how you build and run the drill and which section it lands
  in. Strumming has its own arrow-pattern editor; the other techniques run as a plain tempo
  drill for now, each a real, section-distinct slot for a future editor. The **template is set
  at creation and can't be changed** after (delete + recreate to change type), so a drill's
  type never drifts. The Exercises library groups into **template sections**, alphabetical; the
  seeded starters ship pre-assigned. (Existing exercises land in the **Basic** section.)
- **Author a strumming pattern in the create flow and the detail sheet (ADR 0065).** Choosing
  the **Strumming** template shows its tap-to-cycle editor right in creation (each slot steps
  down → up → rest, with a quarters / eighths / sixteenths resolution control), seeded with the
  folk pattern; the ⓘ detail sheet edits the same pattern later. A strumming drill always has a
  pattern — there's no "remove," because the template is fixed.
- **A seeded "Strumming — D DU UDU" starter (ADR 0065).** A new curated preset ships the
  folk strum pattern, seeded under a second one-time key (`practicePresetsSeeded.v2`) so
  existing users gain it on the next launch without disturbing (or re-seeding) their v1
  starters.
- **Strumming exercises show their arrow pattern on entry (ADR 0065).** The run screen's setup
  (before you press Start) now previews the down/up/rest lane, so you see the pattern up front
  — the same lane that lights up in time once the drill is running.
- **Fretboard renderer — the shared surface for scales, picking, legato & warm-ups (ADR 0065
  build 2).** Exercises in the fretboard family now run over an **animated fretboard**: the
  drill's notes are plotted on a string × fret grid and the current note lights up as it walks
  the board in time with the click. One renderer serves five templates (Scales, Picking, Legato,
  Fingerstyle, Warm-up); which note is active at a given moment is pure, unit-tested timing math
  (`FretboardDrill`), and a fretboard-template drill with no notes yet still runs on the beat
  dots.
- **Author a fretboard warm-up by its *shape*, not note-by-note (ADR 0065 build 2).** Warm-up,
  Picking, Legato and Fingerstyle now use a **generative editor**: instead of placing every
  note, you declare a **finger pattern** (finger numbers like `1-3-2-4`) anchored to a movable
  **base fret**, choose the **string span** it travels (e.g. low E → high e, or low E → A) and
  whether it goes **up and back** — and the run builds itself across the neck. A **live preview**
  walks the run above the controls so you see it before saving, and the subdivision is tucked
  into an "Advanced" row (default eighths). Creating one of these starts from a real chromatic
  warm-up; the detail sheet edits the same shape later — same immutable-template contract as
  strumming.
- **Scales are a library you pick from, not notes you place (ADR 0065 build 2, Slice 2).** The
  **Scales** template has a scale-library editor: choose a **scale** (minor & major pentatonic,
  major, natural minor, blues), a **root note**, a **position** up the neck, and **1 or 2
  octaves**, and the run generates itself onto the fretboard and walks over the click — with a
  live preview and an up-and-back toggle. The generator lays each run into a four-fret **hand box**,
  so notes-per-string *vary* the way a real CAGED shape does (the A-major E-shape is 2·3·3·3·2·2) —
  which is what keeps the blues and diatonic boxes holding together past the first octave. Every
  scale is now generated from the **five real CAGED boxes** (`CAGEDShape`): a position places its box
  in the chosen key and filters it to the scale's degrees, so all five positions are the shapes the
  method teaches — not a formula that only held at the E position. Minor-family scales reuse the boxes
  via their relative major; the blues note threads in as a chromatic passing tone. The **root notes
  are highlighted** — an amber ring on the fretboard that fills as the run walks over the tonic — in
  both the creation preview and the live practice session. **Note captions** can be toggled (Off /
  Note name / Interval) from a **Display** menu above the board, alongside an **Animate** toggle; both
  are global preferences that also drive the live practice board. The walking highlight is **off by
  default** as a photosensitivity precaution and is forced off under the system Reduce Motion setting —
  when off, the board renders static (all notes plotted, roots and labels shown). The **fretboard
  drill now previews on the practice run screen's setup state** (not just strum patterns) at a gentle
  60 bpm, and the **dark-mode grid** was lightened so the strings and frets are visible. A seeded
  **"A Minor Pentatonic"** starter ships under a fourth one-time key (`practicePresetsSeeded.v4`).
- **Arpeggios are their own template (ADR 0065 build 2, Slice 3).** A new **Arpeggios** category
  generates major, minor, maj7, min7 and dominant-7 arpeggios from the *same* five CAGED boxes as
  scales — a position's box filtered to the chord tones — with the same root highlighting, note
  captions, animation toggle and up-and-back. A seeded **"A Minor 7 Arpeggio"** ships under a fifth
  one-time key (`practicePresetsSeeded.v5`).
- **Animate-exercises toggle in Settings.** A single walking-highlight preference (off by default;
  forced off under Reduce Motion) is surfaced in Settings → Motion, alongside the in-editor control. It
  now governs **every animated exercise template** — the fretboard board and the **strum lane** both
  read it, so with it off the strumming lane no longer walks either and shows the pattern statically.
- **Groundwork for exercise audio.** An `ExerciseAudioEngine` seam (silent by default, injected via
  the environment) and a "Sound soon" preview affordance are in place so a real sound-preview /
  accompaniment backend can slot in later without call-site changes. No audio ships yet.
- **A seeded "Chromatic Warm-up" starter (ADR 0065).** A new curated preset ships a generated
  1-2-3-4-up-every-string-and-back warm-up, seeded under a third one-time key
  (`practicePresetsSeeded.v3`) so existing users gain it on the next launch without disturbing
  their earlier starters.

### Changed
- **The waveform practice screen is a workshop, not a journal (ADR 0067).** The
  read-only journal peek moved off every loop row into the loop's settings sheet as a
  **"View entries"** row (journal *authoring* already lives on the Practice run screen,
  ADR 0058). The freed loop-row control is now a **fine-adjust** button
  (`slider.horizontal.below.rectangle`) that lifts the loop into range-edit in one tap —
  the same deliberate flow as the edit sheet's "Adjust range on waveform."
- **Resizing a loop no longer restarts it from the top (ADR 0067).** Dragging an A/B edge
  and releasing keeps playing from where the playhead is when it still falls inside the
  resized region (it plays out to the new end, then loops); it only restarts from the start
  when the playhead now sits outside the region.

### Fixed
- **Switching a strum pattern's resolution no longer wipes it (ADR 0065).** Toggling the
  strum editor between quarters / eighths / sixteenths re-grids the pattern **by beat position**
  instead of by raw slot index — so refining keeps each stroke on its beat (not crammed into the
  first half of the bar), coarsening keeps the on-beat strokes (not a truncated tail), and
  visiting a coarser resolution and returning no longer deletes the pattern's second half.
- **Audio failures now surface instead of dying silently** (pre-V2 audit). The two audio
  engines' session/start plumbing is deduplicated into a shared `AudioPlumbing` helper that
  **logs** setup failures (was `try?`-swallowed — the backlog's "silent no-sound" robustness
  item). On the practice screen and the loop run screen, a song whose security-scoped
  bookmark no longer resolves (file moved/deleted) or whose file won't read now shows an
  honest **"Couldn't load this song's audio"** notice — the loop run also disables Start —
  instead of a silently dead transport.
- **Stale bookmarks now self-heal** (pre-V2 audit). When an imported song's bookmark
  resolves but reports stale (file moved, iCloud eviction), both practice surfaces re-mint
  it from the live URL and persist — safe by design, since `SongRef` identity excludes the
  bookmark bytes — so the song doesn't quietly drift toward "won't open at all".

### Removed
- **Dead ADR-0043 relics** (pre-V2 audit): `TempoProgressBar` (the metronome-era hairline
  progress track — zero references) and `ExerciseProgress` + `Exercise.progress` (the
  "light progress" readout model, unused by any app code since the ADR 0046 run-screen
  rework dropped the progress chip) plus its test file. Pure-logic doc lists updated.

### Compliance
- **Privacy manifest now declares the System Boot Time required-reason API** (35F9.1). The
  metronome engine reads `CACurrentMediaTime()` for session/tick timing; the manifest previously
  declared only UserDefaults, which would have drawn an ITMS-91053 "missing API declaration"
  warning on upload. Also excluded the local `build-device/` output from SwiftLint so a
  `--strict` run no longer flags generated asset-catalog sources.

### Changed
- **Exercise run setup now groups its tempos + steps under a collapsible "Practice Settings"
  panel** (V1 feedback). The Working / Command / Reach tempos and the Steps granularity are tucked
  behind one disclosure header below the exercise title — collapsed by default, showing a one-line
  tempo summary (e.g. `42→50 · reach 53 BPM`) — so the run screen opens on the summary + routine
  staircase and expands to edit, mirroring how the nested Steps panel already behaves.
- **Practice count-in dots now read in the practice colour** (V1 feedback). The `BeatIndicator`
  is tint-aware: the exercise run screen's count-in beat dots use `PocketColor.practice` (purple)
  instead of the metronome's teal, so the metronome UI no longer leaks into the Practice space. The
  metronome screen keeps its teal via the default.
- **Routine staircase now signposts the command tempo** (V1 feedback). A `<bpm> BPM` label sits just
  above the wide **dwell** bar (found as the longest-held plateau), so the anchor tempo is legible
  straight off the chart. Clamped into a reserved top strip so it never clips on a no-reach routine
  where the command bar is the tallest.
- **Refined the Red Moon brand lockup** (Settings brand mark). Rebalanced the composition so the
  wordmark and star cluster hang under the moon's optical centre of gravity instead of drifting
  toward it — the "Red Moon" wordmark moved left ~20px and the stars ~10px. Removed the baked-in
  off-colour matte rings around the stars, and locked the brand teal to `#7b9ca9` across the stars
  and wordmark in both appearances. The moon illustration and the wordmark's letterforms (including
  the hidden half-note "d") are unchanged. Sourced from the existing raster art; a vector master is
  a future follow-up.
- **Minimap waveform now matches the detail waveform's style** (ADR 0055 follow-up). The
  full-song overview strip draws smoothed, rounded-cap bars (grouped the same way the
  zoomed-out detail waveform is) instead of a spiky point-to-point silhouette, so the two
  waveforms read as one consistent instrument.

### Added
- **Exercises now have a detail sheet** (V1 feedback #2). An ⓘ in the exercise run screen's nav bar
  opens a reference sheet: an editable **description** (a note-to-self about the drill — the first
  UI for the exercise's notes field), its tempo anchors (working / command / reach), meter and
  subdivision, a read-only preview of the training-routine staircase, and a placeholder for the
  **animated fretboard guide** planned for a future release.
- **Settings → Appearance** lets you pin Light or Dark regardless of the device setting, or leave
  it on System (the default, unchanged behaviour) (ADR 0063).
- **The Home header now shows the "Red Moon" wordmark graphic** (with its hidden half-note) instead
  of plain title text, in both appearances.
- **The −/+ step buttons now auto-repeat when held, and accelerate** (V1 feedback #3). Holding a
  tempo, reach/step, or reps stepper bumps the value repeatedly — slowly at first, then faster the
  longer you hold — so a big change no longer means dozens of taps. A single tap still nudges by one.
  Applies everywhere the circular −/+ buttons appear — the **metronome tempo** steppers, plus the
  loop & exercise run setups (via the new shared `StepperButton`).
- **A new exercise's command tempo is now typable** (V1 feedback #3). The New Exercise sheet uses
  the same −/+ + tap-to-type control as the run screen, so you can enter a value directly instead of
  stepping to it.

### Fixed
- **The journal's "Add entry" button now fires on the first tap** while the composer's text field is
  focused. As a default Form-row button it was swallowing the first tap to dismiss the keyboard
  instead of committing the entry, so it read as a dead/static button; it's now an independent
  `.borderless` hit-target.

### Changed
- **A hand-created exercise now defaults its command tempo to 50 BPM** (V1 feedback #3), down from
  90 — a more conservative "fastest you can play it cleanly" starting point. Exercises created from
  the metronome automator still prefill with the discovered breakdown tempo.
- **The waveform transport's Loop and Marker controls are now big circular buttons** flanking the
  transport while idle — **Marker on the far left, Loop on the far right** (V1 feedback #1) — instead
  of a small stacked pair in a left column. The idle Loop button lights up while an A/B span is
  forming. **Once a loop is active the bar reverts to its compact form** (the small stacked
  Loop/Marker column + the loop's ✕ colour strip), so the running loop reads on the Loops panel below
  and the bar steps out of the way. A follow-up to make the idle sides user-swappable from Settings
  is parked in `docs/backlog.md`.
- **Dark Mode is noticeably more vibrant** (ADR 0063). The Metronome/Practice card and circle
  tints on Home, and the "Add a song" green, were still reading as near-invisible on the near-black
  background — the same light/dark blending asymmetry ADR 0062 fixed for Light Mode, just
  undiscovered in the other direction. They're now independently baked per appearance instead of a
  shared low-opacity blend, along with the waveform's beat-grid lines and inactive loop-identity
  lines (waveform + minimap). The Metronome teal and Practice plum accents themselves also moved
  from ~20% to ~50% saturation in both appearances — they read as too dusty for how much visual
  weight they carry (feature cards, the tempo slider, every waveform bar). The tempo/speed slider
  and waveform bars now track the same retuned teal.
- **Loop identity colours are brighter and no longer brand-tuned** (ADR 0063) — a loop's colour
  exists only to tell loops apart, so the six-colour palette moved to plain, maximally-distinct
  hues (red/orange/gold/magenta/violet/blue) instead of the brand's muted register, fixing two
  light-mode swatches that had collapsed into a near-identical muddy brown/olive.
- **A saved loop's edge can no longer be dragged directly on the waveform** (ADR 0063) — resizing a
  loop now only happens via its edit sheet's explicit **"Adjust range on waveform"**, removing an
  accidental second path to the same action. The active loop's boundary is now marked with a bold
  static line across the waveform instead of a grabbable knob.
- **The Settings → About brand mark now blends into the background** (ADR 0063) — its solid
  card-coloured background is keyed out to transparent, so the artwork sits directly on the app
  background with no seam, in either appearance.
- **Mastery dots and stars are now the brand teal instead of amber** (Home's "Mastered" stat, the
  "Jump back in" card, song cards, and the loop mastery picker), plus the waveform's "Set BPM"
  label — both now read as on-brand rather than a leftover UI-kit amber.
- **The app now supports Light Mode** (ADR 0062), following the system Light/Dark setting — every
  screen was previously forced dark regardless of device setting. Every colour token got a proper
  light+dark pair verified against real WCAG contrast (not just the same hex reused), and four new
  "surface" tokens (`surfaceSubtle`/`Standard`/`Emphasis`/`Border`) replace 11 ad-hoc translucent
  fills that had no shared token at all.
- **The app has a name, an icon, and a face: "Red Moon"** (ADR 0061). The home-screen name is now
  **Red Moon**, with a new **app icon** — the crescent moon and its Southern-Cross stars on the
  dark canvas. **Settings → About** shows the full brand mark (moon + "Red Moon" wordmark), whose
  **"d" hides an open half-note**. Internally the app is still Pocket (bundle id unchanged).

### Changed
- **Metronome and Practice's identity colours are retuned to match the brand** (ADR 0062).
  Metronome retires its old bright cyan for the "Red Moon" brand teal; Practice moves from a
  generic indigo to a dusty plum — both now sit in the same muted register as the logo instead of
  reading as unrelated UI-kit colours.
- **App type is now Futura** (ADR 0061), echoing the wordmark — all prose/UI text moves from the
  system sans to Futura via a single `Font.futura` token. Tempo/time **numerals stay monospace**
  (unchanged) so live readouts don't jitter.
- **"Your progress" on the home screen** (ADR 0060). A glanceable card shows four derived measures —
  **Loops**, **Exercises**, **Mastered** (loops at full mastery), and **Notes** (journal entries) —
  computed from what's already there (no new data). Hidden until you have at least one loop or
  exercise, so first launch stays clean.

### Changed
- **A loop's auto-target now climbs toward the song's real tempo, then unlocks overspeed** (ADR
  0059). 100% (the original tempo) is treated as the ultimate goal: while you're below it, the
  auto-target is a milestone that stops at 100% instead of overshooting (so command 96% now reaches
  **100%**, not 102%). Once you own full tempo (command 100%), the ceiling lifts and the target
  climbs past into overspeed (**100% → 106%**). Loops already at full tempo are unchanged.

### Added
- **Practice journal now writes from the run screen, and exercises have a journal too** (ADR 0058).
  Journal notes are authored where you practise: the loop and exercise **run screens** carry an
  inline **Journal** section — a **New entry** button plus your latest few entries, with **See all**
  opening the full journal to add, edit, and delete (an entry / New entry / See all all open it).
  Exercises get their own journal for the first time — an exercise entry snapshots its **command
  tempo in BPM** (a loop entry keeps snapshotting mastery + command-tempo %). The waveform screen's
  loop journal is now **read-only** — a history view of past notes, with a nudge to write new ones
  from Practice. No existing notes are affected.
- **Loop run-setup ramp shape now persists** (ADR 0057 follow-up). The four staircase controls on
  a loop's run screen — warm-up steps, reach steps, back-off steps, and reps per step — now save
  with the loop instead of reseeding to defaults each visit. **Save Changes** appears when any of
  them differ from what's stored, and they round-trip on return. Backed by four dedicated `Loop`
  fields kept separate from the ADR-0013 waveform automator (different ramp semantics).
- **Save run-setup edits without starting a run** (ADR 0057). Tuning an exercise or loop's ramp on
  the run screen (working / command / reach / steps / signature) now shows a **Save Changes** button
  when the setup differs from what's stored — persist your tuning and come back to it later, without
  having to start a training run. Leaving without saving still discards unsaved edits, as before.
- **Undo after editing a loop.** Saving changes in the loop editor (name, mastery, focus, command
  tempo, type, tags, colour) now shows a **"Saved changes · Undo"** snackbar — the same one deletes
  use — that reverts the whole edit in one tap. A Done that changed nothing shows nothing.
- **Field explainers (ⓘ) on the coined practice terms.** The fields a musician can't infer from
  the label now carry a tappable **ⓘ** with a one-line definition: **Mastery**, **Command tempo**,
  **Focus**, and loop **Type** in the loop editor; **Command tempo** on the exercise-create sheet
  (replacing its inline footer); and the derived **Mastery** on the song details sheet (explaining
  it's averaged from the song's loops). Standard vocabulary (Key, Genre, BPM) is left plain.
- **Sort + search in the Practice libraries** (ADR 0056). The **Loops** and **Exercises** lists now
  carry a sort menu (its label spells out the active key with a direction arrow) and a search field,
  matching the song library. Loops sort by **Song · Name · Command tempo · Mastery** (unrated last);
  exercises by **Name · Command tempo · Recently added**. Each library remembers its choice across
  launches.

### Changed
- **Minimap shows the song's shape** (ADR 0055). The full-song overview strip now draws a
  compressed **silhouette** of the waveform (through the same fuller/calmer curve as the main
  waveform) instead of a flat gray bar — so quiet intros read thin and loud sections bulge, and
  you can orient by the song's shape at a glance. Loops, markers, and the playhead are unchanged.
- **Smoother playhead** (ADR 0054). The waveform playhead now glides instead of stepping — it's
  driven by the display's own refresh (a `CADisplayLink`) rather than a fixed ~33 Hz timer that
  ran below the screen's refresh rate and beat against it. Purely a visual/timing fix: snapping,
  loops, and markers are untouched.
- **Faster test loop: split test plans** (ADR 0053). The suite now runs through two
  `.xctestplan`s — a fast, coverage-free **`PocketLogic`** plan (the ~498 unit tests) as the
  default for local pre-push (~123s → ~59s), and a full **`PocketAll`** plan (adds the UI tests
  + coverage) that CI runs with `-testPlan PocketAll`. No test code changed. (Parallel execution
  was benchmarked and dropped — the unit tests are too short for clone overhead to pay off, and it
  broke the UI runner.) Developer-facing only.
- **Exercise run screen drops the session timer.** The running readout is now just the live BPM
  and the beat dots — the wall-clock session time was more clutter than payoff.
- **Waveform reads fuller and less aggressive** (ADR 0049). The envelope now draws through a
  gentle dynamic-range compression curve (quiet/mid passages lift toward a fuller skyline),
  thin bars are grouped into fewer, wider, smoother ones instead of a jittery 1px comb, and the
  bars gained rounded tops over a quieter mirror. This shapes only how the waveform is *drawn* —
  loop edges and markers still snap to the exact underlying peaks, so editing precision is
  unchanged. Zoom in and the full transient detail is still there.

### Added
- **Exercise time signature + count-in on training runs** (ADR 0052). The New Exercise sheet now
  has a **time-signature picker** (4/4, 3/4, 6/8, …), and you can change an **existing** exercise's
  meter from the run-setup nav bar. The run metronome plays a drill in its chosen meter — the click's
  accents and the **count-in** length both follow it. Practice training runs now **count you in**
  before the climb starts (honoring the Settings toggle and 1–2 bar length), the same as the
  metronome's free-play automator.
- **Per-song time signature + a gridlines toggle** (ADR 0051). Set a song's time signature
  (4/4, 3/4, 6/8, …) in the "Set tempo" sheet, so the beat grid's bar lines land in the right
  place instead of always assuming 4/4. A **Grid** toggle on the practice screen's "Loop controls"
  row shows/hides the grid per song — it appears only once a grid exists (tempo + the 1 set). The
  grid marks each **bar line** (kept subtle, behind the waveform); per-beat gridlines were dropped
  as they made zooming feel busy.
- **Settings** (ADR 0050). A gear in the Home toolbar opens a settings screen, grouped into
  **Feel**, **Practice**, and **About**. V1 carries **Haptics** (the light taps that confirm
  gestures), **Count-in** with a configurable **length** (1–2 bars), and **Keep screen awake**
  (stops the phone locking while you play along) — all on by default — plus the app version.
- **Metronome automator: explicit Start/Stop, count-in, and an infinite mode** (ADR 0048).
  The tempo automator no longer climbs the moment you arm it — arming (Off / By Bars / By Time)
  just configures the ramp and previews its staircase; a dedicated **Start** runs it and **Stop**
  halts it (leaving the metronome playing at the tempo you reached). Start **counts you in** one
  bar before the climb engages. A new **No limit** toggle drops the target and ramps to the
  system maximum (300 BPM) for open-ended speed training. A finished ramp now holds at its
  ceiling instead of stopping the metronome. The "Save as exercise" action became a compact
  bookmark icon.

### Fixed
- **Metronome automator no longer lurches on a tempo step** (ADR 0047). Every ramp step used
  to hard re-anchor the click grid to a fresh accented beat 0 mid-bar — audible as a jerky
  transition, worst on the *first* step and inconsistent thereafter. Ramp steps now re-anchor
  **phase-continuously**: the click you're hearing keeps its place, the downbeat stays a
  downbeat, and the new tempo's spacing splices in seamlessly at the next beat. Manual tempo
  changes are unaffected (they still snap to a clean downbeat).

### Changed
- **Metronome screen drops the session timer.** The standalone metronome no longer shows the
  large "SESSION" wall-clock readout — it took a lot of space for little payoff. The timer
  still appears on the Practice exercise-run screen (where elapsed time matters), and the
  lock-screen/Control Center elapsed time is unaffected.
- **Groundwork for a top-level Practice space** (ADR 0046, Phase A). Internal, no behaviour
  change: (1) the metronome-exercise model is renamed `MetronomeExercise → Exercise` as it
  stops being "a saved metronome setup" and becomes a first-class practice unit (existing
  saved exercises are reset — they were early experiments, a deliberate accepted trade for a
  clean model); (2) a training routine is now handed straight to the metronome engine
  (`engine.run(ramp:)`) instead of being routed through the free-play automator's setters, so
  arming the automator and running a training routine are no longer mutually exclusive; (3) the
  metronome's own in-screen exercise UI (save/load presets, the presets library, the
  command-anchored Training Mode) is **removed** — the metronome is now a pure free-play tool
  and all of that lives in the **Practice** space instead; (4) the exercise model stores its
  training-routine recipe **natively** (`ramp*` fields + dwell/backoff) rather than borrowing
  the free-play automator's fields — this field rename is data-preserving
  (`@Attribute(originalName:)`), so no further store reset beyond the one already noted above.
- **Groundwork for command-derived loops in Practice** (ADR 0046, Phase B, slice 1). Internal,
  no behaviour change: a measured song **loop** can now derive the same command-anchored
  progression an exercise has — a warm-up → dwell → reach → back-off `CommandRamp` — but in
  `×`-of-original rather than absolute BPM. `TempoStretch` gains a `×`-unit reach
  (`targetSpeed`), `Loop` gains the `command` / reach / promote accessors mirroring `Exercise`
  (no stored fields added, so the loop's migration discipline is untouched), and a pure
  `LoopCommandRamp` maps a loop's `×` tempos onto the shared `CommandRamp` staircase via
  integer percent-of-original. All unit-tested; no UI yet.
- **Loop training run screen** (ADR 0046, Phase B, slice 2). A new `LoopRunView` — the loop
  counterpart of the exercise run — lets you set a measured loop's warm-up **working** floor and
  owned **command** (as % of original), preview the derived **reach** and the warm-up/reach/back-up
  staircase, and **run** it: the loop's region plays on repeat while a `LoopRunModel` steps the
  time-stretch rate through the command ramp (warm up → dwell → reach → back off) and stops at the
  end. The ramp advances **by loop repetitions** — one pass through the loop is one step ("play it
  through, then bump it up"), with a **Reps per step** control (default 1) and a longer dwell at
  command. The live readout shows the current speed and loop count.
- **Loops are trainable units in Practice** (ADR 0046, Phase B). Practice is now a **hub** with two
  unit libraries: **Exercises** (your command drills) and **Loops** (any song loop you've measured —
  i.e. given a command tempo), each opening its own list. A measured loop shows its song as context
  and its command → reach, and tapping it opens the loop training run. Splitting them into separate
  libraries keeps each list clean and scannable; together they're the multi-source "things you
  train" surface the V2 planner will compose sessions from.

### Added
- **Practice run-screen refinements** (ADR 0046, Phase A). The training run's staircase now
  **lights the step you're on** as the routine climbs, and the dwell-at-command bar is no longer
  permanently highlighted (its length already shows it holds longer). The routine is more
  shapeable: alongside **warm-up steps** you can now add **reach steps** (ease up to the reach
  instead of jumping) and **back-up steps** (ease back down through the back-off instead of
  dropping) — all three tucked behind a collapsible **Steps** section so setup stays uncluttered.
  And every tempo can be **typed** — tap the number for keyboard entry — not just nudged with the
  −/+ buttons.
- **Starter exercises in Practice** (ADR 0046, Phase A). Practice no longer opens empty: six
  curated, in-house technique drills are seeded on first launch — **Spider Walk**, **Alternate
  Picking**, **Chord Changes**, **Scale Runs**, **String Skipping**, and **Legato** — each with a
  sensible starting tempo, a feel (subdivision), and a one-line how-to. They're ordinary exercises:
  edit them, run them, or delete the ones you don't want — and deleted ones stay gone (they're
  seeded once, not restored).
- **"Save as exercise" from the metronome automator** (ADR 0046, Phase A). The automator's job
  is *discovery*: ramp the tempo until your hands break down, and that tempo is your command. A
  **Save as exercise** action on the armed automator now captures the tempo you're at and hands
  it straight into Practice's create flow, prefilled as the new exercise's command — so a free
  ramp session can become a tracked drill in one tap. Creation funnels through a single shared
  path, whether you start in Practice or from here.
- **A top-level Practice space** (ADR 0046, Phase A). Exercises are no longer buried inside the
  metronome — there's now a **Practice** card on the home screen that opens a place of its own:
  a list of **your exercises** (the drills you push faster over time) above a **"Build today's
  session"** entry reserved for the guided planner (coming in a later update). Tap **+** to
  create an exercise, or tap one to open its **training run** — a screen that warms up from your
  working tempo, dwells at command, summits at the reach, then backs off, with a live tempo and
  beat readout while it plays. Each run owns its own engine, so it's independent of the
  metronome. The old in-metronome Training Mode still works for now; a later slice retires it.
- **Training Mode for exercises** (ADR 0045). An exercise has no "real" tempo to reach the way
  a song loop does, so instead of a goal you guess at, it tracks your **command tempo** — the
  fastest you can play it cleanly and repeatably — and sets the **reach** a small step above it
  automatically. Open an exercise's **training run** in **Practice** and one **Start** sets the whole
  routine going (no separate "arm the automator" step): it warms up from a comfortable
  **working** tempo, **dwells at command** for the bulk of the reps, briefly summits at the
  reach, then **backs off below command** so you finish on clean control rather than the edge.
  The first time you open it for an exercise, command starts at its current tempo and working
  at a sensible floor below — and you can choose how many **warm-up steps** to climb through on
  the way up. Your tempos move independently, and what you set is **saved when you press Start**
  (Close discards). When the reach gets comfortable, one tap (**"I own it now"**) promotes it to
  your new command and the reach climbs with you.
- **A home screen** (ADR 0044). The app now opens on a **home hub** instead of straight into
  the library: a time-of-day greeting, a **"Jump back in"** card for the song you last
  practised (with its mastery and when you last touched it — tap to resume right where you
  were), a **Metronome** card, a short preview of **your songs** (with **See all** for the full
  library, search and grouping intact), and **Add a song**. The library is now one tap away
  rather than the front door.
- **Songs resume at the tempo you left them at** (ADR 0044). Practise a whole song at 0.85×,
  leave, and reopening it picks up at 0.85× instead of snapping back to full speed — the
  song-level version of the per-loop speed memory. Loops still open at full speed until you
  arm them, and deactivating a loop now drops you back to the **song's** working tempo.
- **A standalone metronome** (ADR 0043). Open it from the **Metronome card on the home
  screen** for a click that stands on its own — no song needed. Set the tempo by stepper, slider, or
  by **tapping along**, and read the classical tempo marking ("Andante", "Allegro") as you
  dial. Pick a **named time signature** with its feel — 4/4 (pop), 3/4 (waltz), 6/8, **12/8
  (slow blues)**, 2/4, 5/4, 7/8 — and the **flashing dots** show that meter's accent pattern
  (a silent visual mode if you'd rather not hear it). **Pause** to take a breather and
  **resume** where you left off, or **stop** to reset; a **session timer** tracks how long
  you've practised this sitting. Switch on the **tempo automator** to have it climb the BPM
  for you — set the step size, whether it steps every so many **bars** or **seconds**, and
  the ceiling to hold at. Add **subdivisions** — eighths, triplets, or sixteenths — and a
  quieter sub-beat tick fills in under the main click. The click keeps going when the phone
  is **locked**, with **play/pause on the lock screen and Control Center**. The **tempo
  slider now reads perceptually** — its midpoint sits at a typical ~95 BPM and the everyday
  60–120 range fills the centre of the track, so a normal tempo no longer looks slow. The
  metronome is a **free-play tool** — exercises and command-anchored training routines live
  in the **Practice** space (ADR 0046), not here. *(Reached from the **Metronome card on the
  home screen** — ADR 0044.)*
- **The practice screen rotates to landscape** (ADR 0042). Turn the phone sideways on the
  practice screen — handy when it's propped on a stand — and the waveform claims the full
  width for a sharper view and more precise A/B dragging. Your loops and markers tuck into a
  **slide-in drawer** (the ☰ button, top-right) so they're there when you want them and out
  of the way when you don't. Every other screen stays portrait; rotate back and the screen
  returns to portrait on its own.

### Changed
- **Metronome: changing the tempo no longer switches the automator off.** With a tempo
  ramp armed, nudging or sliding the metronome's tempo now **re-bases the ramp on the new
  floor** (it restarts climbing from where you've set it) instead of dropping the automator
  back to "Off" — moving the floor resets the climb, it doesn't tear it down.
- **Tidier transport bar.** The playback controls are a touch smaller and, when a loop is
  armed, the transport now shows just the **loop name** (the time range was redundant with
  the loop row and waveform) — so the bar reads cleaner in both portrait and landscape.
- **Song info moved out of the practice scroll area.** The collapsible "Song info" panel
  at the bottom of the practice screen is gone — its key, mastery, and collections all live
  in the song details sheet (hold the song title to open it), so the practice scroll now
  stays focused on your loops and markers.
- **Loop tags read as tags now.** In a loop's edit sheet, the tags already on the loop show
  as removable chips (tap the ✕ to drop one) in a wrapping cloud, matching the look of the
  suggestion chips below — so your own tags no longer hide as plain text rows. Suggested tags
  from elsewhere in your library stay a quiet, tap-to-add row underneath.
- **One way to make loops — Fine mode is gone** (ADR 0041). The transport's left column
  is now just **Loop** and **Marker** (the separate "Fine" precise-edit mode and its ✓/✗
  confirm bar are retired). Setting, refining, and re-editing a loop all happen through the
  one **Loop** control now. **Hold-drag the waveform** still works as the spatial way to set
  a loop (the start pins at the playhead, the drag sets the end). Creating a loop no longer
  greys out the transport — it stays live so you can play along.
- **Crisper playback when slowed down**. Tuned the time-stretch so picked/struck attacks
  cut through better at reduced speed instead of smearing.

### Fixed
- The **playhead time label** no longer sits over the A/B handles — it's pinned low on the
  waveform, clear of both the handles and the loop brackets.
- **Tapping inside a playing loop now moves the playhead there** instead of restarting the
  loop from its start. Seeking into an active loop resumes from the tapped point and keeps
  looping seamlessly — so you can jump to a spot mid-loop without losing your place.

### Added
- **Make loops by playing along** (ADR 0041). Making a loop now works like the A-B repeat
  on a practice player: **tap Loop to set the start**, play along, **tap again to set the
  end** — it loops that section straight away. The loop just **lives** while you rehearse
  it — no more "save or discard now" prompt. **Nudge the A / B handles** right on the
  waveform to refine the bounds while it keeps looping (they snap to nearby markers and
  loop edges) — no separate mode to enter. When it's worth keeping, hit **Save as loop**;
  if not, **✕** clears it and plays on through.
- **Re-edit a saved loop's range by dragging it** (ADR 0041). An armed loop now shows
  **grab knobs on its edges** — drag one straight on the waveform to change its bounds
  (it lifts into A/B; **Save changes** writes the new range back, **✕** discards). The old
  three-hop "edit sheet → Adjust range → Fine" detour is gone; "Adjust range" now drops
  you straight onto the A/B handles too.
- **Loops remember the speed you practise them at** (ADR 0040). Slow a loop to 0.7× to
  drill it, move to another loop, come back — it **reopens at 0.7×** instead of snapping
  back to full tempo. Each loop carries its own last-practised speed, saved when you leave
  it and restored when you arm it again (a transport skip to a loop restores its speed
  too). The song still opens on the **full song at 1×** — only individual loops carry the
  memory.
- **Loop rows show your progress at a glance** (ADR 0039). A saved loop's row now
  surfaces its **mastery** (dots) and the **command tempo** you own it at (a percent
  badge) right under the name — so the loops list reads as a practice dashboard, not just
  a list of names. These show **only once you've set them**; an untouched loop stays clean
  with just its time range.
- **Loop practice journal** (ADR 0038). Each loop now has its own **journal** — a dated
  log opened from the book icon on the loop row (left of the **A** automator button).
  Every entry **remembers the loop's mastery and command tempo at the moment you wrote
  it**, so the journal stays a true record of your progress even as the loop improves;
  that snapshot is fixed, only the text and kind can be edited later. Tag each entry as a
  🎯 Goal, ⚡️ Breakthrough, 🧗 Struggle, 📝 Note, or 🎬 Session. Entries group under day
  headers, newest first; swipe to delete.
- **Song notes are front and centre** (ADR 0038). A song's free-text **notes** (tuning,
  capo, anything to remember) now show in a **Notes** section right under the title/artist/
  album header when you open a song's details. Tap the **pencil** to edit them right there
  (no full-Edit detour), then **Update** to save — with a quick "Saved" confirmation.

### Changed
- **Mastery, command tempo and focus start "unset"** (ADR 0039). Previously a brand-new
  loop quietly claimed **100% command tempo** and a zero mastery — ratings you never gave.
  Now all three start blank and only show a value once you set one. In the loop edit sheet:
  tap a **Mastery** dot down past the first to clear it back to *Unrated*; **Command tempo**
  shows a **Set** button until you measure it (then a **Clear** to unset); **Focus** is now
  a dropdown with a *Not set* option. A song's overall mastery is the average of its
  **rated** loops only, so one untouched loop no longer drags the summary down.
- **Markers drop instantly now — no naming step** (ADR 0037). Tapping **Mark** drops
  the marker straight away with a standardised name ("Marker 3"), the same way loops
  are created; rename it later by tapping its row. The old "name this marker" pop-up is
  gone, so you can keep listening and signpost a song without stopping to type.
- **Tapping a marker plays from there** (ADR 0037). Selecting a marker in the markers
  list now seeks to it **and starts playback**, so you immediately hear the spot you
  marked instead of having to hit play.
- **Hold a marker row to edit it** (ADR 0037). Marker rows now match loop rows: the
  edit pencil is gone — **tap** a marker to jump to it, **press and hold** to open its
  settings (rename / delete).

### Fixed
- **Loop Type is selectable again.** In the loop edit sheet, the **Type** picker
  (Lick / Riff / Chords / Passage) did nothing when tapped because the sheet opens
  part-height and the picker tried to push a full-screen options list that the
  partial sheet swallowed. It's now an in-place dropdown that works at any height.

### Added
- **Loop tags** (ADR 0034). Editing a loop now has a **Tags** section — add short
  descriptive tags like `solo`, `needs-work`, or `chorus`, with tappable chips suggesting
  tags you've already used on other loops so the same tag is reused instead of re-typed
  (and spacing/capitalisation tidies up automatically). Tags are saved on each loop now;
  filtering across songs by tag arrives later with the session planner.
- **Loop practice details** (ADR 0036). Editing a loop now has a **Practice** section:
  **Mastery** (a 0–5 rating of how cleanly you own it — this is what rolls up into the
  song's mastery), **Focus** (Backburner / Active / Sharpening — how hard you're working
  it right now), **Type** (Lick / Riff / Chords / **Passage** — a longer stretch that
  mixes more than one of those), and **Command tempo** (the fastest tempo you can play it
  at, as a % of the original). Loops you already had keep working and start at sensible
  defaults.

### Changed
- **Clearer library sorting + tidier header** (ADR 0035). The toolbar now spells out
  **what the list is sorted by** (e.g. "↑ Title") instead of a generic icon, and you can
  **flip the order** (ascending ⇄ descending) from the same menu. The collection chips that
  sat across the top have moved into a **filter menu** (the funnel button), so the header is
  cleaner while filtering by collection still works.
- **Hold a song to edit it.** Press and hold a song card in the library for its actions —
  **Edit** opens the metadata sheet, **Delete** removes it. (Swipe still offers a quick
  Delete, and tapping a card still opens it for practice.)
- **Song key is now a picker, not free text** (ADR 0036). The edit sheet's **Key** field is a
  closed list of the 12 keys in major and minor (plus **Unknown**), so keys stay consistent and
  the app can sort and reason about them. Existing typed-in keys are matched automatically —
  `"A minor"`, `"Am"`, `"Bb"` all map to the right key — and shown as a tidy label like
  **A minor**; anything it can't recognise reads as **Unknown**.
- **Song mastery is now derived from your loops** (ADR 0036). What used to be a song's
  manually-set **Proficiency** stars is replaced by **Mastery** — the rounded average of
  the song's loops' mastery — shown on the practice screen, song details, and library
  cards. A song with no loops reads as **Unrated**. The library's **Group by → Proficiency**
  becomes **Group by → Mastery** and gains an **Unrated** section. The song edit sheet drops
  the proficiency star input (mastery is now read-only at the song level) and the
  **Progression** field.
- **Genre tidies up as you type** (ADR 0036). When you edit a song's **Genre**, it's
  trimmed of stray spaces and snapped to a genre you've already used if it matches
  (so `blues` becomes `Blues` if that's how you spelled it elsewhere) — keeping the
  library's **Group by → Genre** from splitting one genre across several near-duplicate
  spellings.

### Removed
- **Song "Progression" field** (ADR 0036) — it was free text standing in for chord
  structure, which is really per-section; the song **Key** covers the song-level summary
  and a future per-loop chord field will cover the rest.

### Changed
- **Redesigned song library** (ADR 0035). The library is now a list of richer **song
  cards** — title, **artist**, a metadata line (key · BPM · loop/marker counts), collection chips,
  proficiency dots, and a colour accent that reflects how polished the song is — with a
  **Group by** control (⬍ in the toolbar) to organise by **Proficiency · Recently Added ·
  Title · Artist · Album · Genre**, plus a **search** field for title/artist. No cover
  art; the data does the talking. The collection filter still sits above the list.

### Added
- **Song genre** (ADR 0035). The song edit sheet gains a **Genre** field (typed in, not
  read from the file). It feeds the upcoming "group by genre" in the library; songs are
  also now stamped with an import date for "Recently Added" grouping.
- **Filter the library by collection** (ADR 0033). The song list gains a row of
  collection chips; tap one (or several) to narrow the library to songs in **all** the
  chosen collections, **All** to clear. An empty result shows a clear "no songs in this
  collection" state with a one-tap reset.
- **Collection suggestions** (ADR 0033). The song edit sheet now offers the collections
  you already use elsewhere in your library as tappable chips — tap one to add it
  (in its canonical spelling) instead of re-typing, so songs converge on the same
  collection names. Collections already on the song aren't re-offered.

### Changed
- **Collections no longer fragment** (ADR 0033). Adding a collection to a song now
  tidies whitespace and de-duplicates case-insensitively, so `Blues`, `blues`, and
  `blues ` are treated as the same collection (the first-seen spelling is kept) instead
  of becoming three. Shared with the upcoming loop **Tags** (ADR 0034).

### Added
- **Choose a loop's colour** (ADR 0031). The loop edit sheet gains a **Colour** row —
  an **Auto** swatch (the automatic colour, as before), the preset palette, and a
  **custom colour wheel** (the trailing rainbow swatch) for any other colour. Pick one
  to pin a loop's colour everywhere it shows (waveform, minimap, transport strip); pick
  Auto to go back to the automatic, all-distinct assignment. A custom colour that's hard
  to see on the dark background shows a low-contrast hint (but is still allowed). A
  manual choice can match another loop's colour — overlap still reads by lane on the
  waveform.
- **Transport playback controls** (ADR 0030). The transport bar gains a
  **rewind · pause · forward** cluster. With a loop active: rewind restarts it
  (double-tap → previous loop), forward jumps to the next loop. With no loop:
  rewind restarts the song; previous/next *song* is coming in a follow-up, so those
  buttons dim for now. Skips keep your play/pause state.
- **Clearer active-loop signal** (ADR 0030). When a loop is armed, a vertical strip
  in the loop's own colour appears on the right of the transport bar with an ✕ to
  deactivate it — so it's obvious at a glance whether you're looping a region or
  playing the whole song. The bar's centre shows the loop name + range when looping,
  or the live playhead time on the full song.
- **No accidental exit while scrubbing** (ADR 0030). Adjusting the playhead near the
  left edge no longer triggers the swipe-back to the library; the edge gesture is
  suppressed only while your finger is on the waveform.

### Changed
- **Transport action buttons are now identity controls** (ADR 0030). Loop / Mark / Fine
  drop their text captions for a glyph in a circle (green repeat / pink triangle / blue
  calipers; the active one's circle fills with its colour), freeing room for the
  playback cluster.
- **Practice opens on the full song** (ADR 0029). Entering a song no longer silently
  arms its first saved loop — playback starts on the whole song at 1.0×, and a loop
  only arms when you tap its row, punch a new one, or run an automator. Leaving the
  screen wipes the transient session state (active loop, speed, click, mode); your
  saved BPM, downbeat, loops, and markers are untouched. Deleting the loop you're
  hearing now plays through the song instead of jumping to another saved region.
- **Minimap snaps to markers & loop edges** — releasing a tap or drag on the full-song
  minimap now catches a nearby **marker** dot or **saved-loop boundary** (light haptic),
  so jumping to a marked spot or a loop edge lands exactly on it. The live scrub still
  tracks your finger un-snapped; only the release catches, and beats are excluded (the
  compressed strip is too dense for the grid).
- **Loop rows are tidier** (ADR 0028). The always-visible **edit pencil** is gone —
  **press and hold a loop** (with a haptic) to open its edit sheet, where you rename,
  adjust the range, or delete it. The "A" automator control stays where it was. The
  loop edit sheet itself dropped its **Speed** and **Repeats** controls — those live
  in the automator now, so the sheet is just Name · Range · Delete.
- **Transport rework** — the practice cockpit is tidier (ADR 0027). The **Click**
  toggle moved off the transport bar to sit next to the **BPM** readout on the speed
  bar, in its own teal colour, so it reads as a tempo tool instead of another play
  button. The **Fine** button's icon changed to a calipers glyph ("drag the edges").
  The transport action bar is now **Loop · Mark · Fine**; the active loop's name/range
  and its ✕ exit stay in the transport's top row (a better loop-exit affordance is still
  on the drawing board).

### Added
- **Hold the song title for details** — press and hold the title/artist at the top of
  the practice screen (with a haptic) to open a **read-first song details** view: a
  descriptive overview of the song's key, tempo, proficiency, progression, length,
  collections, notes, and practice stats. It reads as information, not a form; **Edit**
  in the corner opens the metadata editor when you want to change something. The song
  strip's top-right now shows the **proficiency stars** (above the length) instead of the key.
- **Haptic on the BPM hold** — holding the **BPM** readout to re-open the tempo editor
  now confirms the hold with a haptic, matching the loop-row and title holds.
- **Metronome click** — a new **Click** button on the transport plays a metronome
  over the song, accenting the downbeat. It **rides the song and follows the speed
  control**: at 50% it clicks at 50% of the song's BPM, locked to the slowed track;
  speed it up and the click keeps pace. It's there to play along to and never
  changes the song's saved BPM (that's what the tempo editor is for). Available once
  the song has both a tempo and the 1 set. ADR 0026.
- **Set the 1 by playing along** — placing the downbeat on the waveform now has a
  **Play/Pause** and a **"Tap the 1"** button: play the song and tap the moment you
  feel the downbeat, and it drops the 1 at the playhead (nudged onto the nearest
  transient) and pauses so you can fine-tune or confirm — more intuitive than scrubbing
  to a peak. Dragging the handle still works. After you confirm (or cancel) the 1, you
  now return to the tempo editor instead of being left on the waveform, and the editor
  shows the downbeat you just set.

- **Estimate the tempo & downbeat from the audio** — the tempo editor now has an
  **"Estimate from audio"** button that analyses the track's onsets on-device and
  prefills both the **BPM** and **the 1** (the downbeat), flagged as estimates for
  you to confirm or adjust. The tempo can land on half/double time and the 1 can sit
  a beat off, so neither is trusted blindly (and the speed control never depended on
  it) — rung 2 of ADR 0004's BPM fallback chain. Not available for the built-in demo
  sample (no source file to analyse).
- **Lock-screen play/pause & stop-on-exit** — practice audio now appears on the
  **lock screen and Control Center** (song title, artist, and a working
  play/pause), so you can pause without unlocking. Leaving the practice screen now
  **stops playback** immediately rather than letting it linger. Backgrounding or
  locking the phone *while practising* keeps the audio going. Play/pause only —
  no scrub or skip on the lock screen (the waveform is where you seek). ADR 0025.
- **Set the tempo by ear** — the **"Set BPM"** affordance now opens a tempo editor.
  **Tap** along to the beat and it reads your tempo from the playhead (so tapping
  inside a loop or at a slowed-down speed still finds the song's true tempo), or
  type it in **Manually**. To place **the 1** (the downbeat the beat grid needs),
  drag a handle onto a snare/kick **peak on the waveform** — it snaps to the loudest
  nearby transient (zoom in for finer placement) — or "Mark the 1" at the playhead.
  Tempo is now stored at full precision so the grid doesn't drift across a long
  song. Long-press the BPM readout to re-open the editor and correct it. ADR 0024.
- **Beat grid & snap to the beat** — give a song a **BPM** and a **downbeat** (the
  seconds where bar 1 lands, set on the song's edit sheet next to BPM) and the
  waveform draws a faint **beat grid** — thin lines per beat, brighter on the bar
  starts. Releasing a drawn loop edge, a Fine handle, or a tap-seek then **catches
  the nearest beat** as well as markers and loop edges, so loops start and end on
  the pulse. The grid thins out automatically when you zoom out so it never smears.
  No downbeat set ⇒ no grid (we don't guess where bar 1 is). Assumes 4/4. ADR 0022.
- **Loops and seeks snap to what you can see** — when you release a drawn loop edge,
  drag a Fine handle off a blue dot, or tap to seek, the boundary now **catches a
  nearby marker or saved-loop edge** if you land close to one (a light haptic
  confirms the catch). The catch zone is a constant size on screen at any zoom and
  it's tight enough to assist, not hijack — land clear of a marker and nothing snaps.
  Scrubbing and the minimap stay free. ADR 0021.
- **Draw a loop right on the waveform** — in Navigate mode, **press and hold, then drag**
  to paint a loop region (a haptic confirms when the hold arms). The region **starts at
  the playhead** and grows out to your finger, so the hold-drag punches a loop in where
  playback is (just like the **Loop** button) and the drag sets the other end. Release and
  the region becomes a confirmable loop — auto-named and looping at once on **Y**, like a
  punch. A quick drag still scrubs and a tap still seeks; only a deliberate hold starts a
  selection. ADR 0005 (round 5).

### Changed
- **New blue look** — the waveform **bars are now blue** (anchored on `#2a6796`) on
  the near-black background, so the song reads as its own themed surface. Green is kept
  for the **live state** (playing / the loop you're capturing) and Fine-mode precision
  is cyan, so each still reads apart from the bars. ADR 0023.
- **Clearer loop confirm/discard** — when you capture a loop, the confirm/discard
  pair is now a **green ✓ and a red ✗** (was a blue/red Y/N). ADR 0023.
- **Loops and markers now sit on the borders, off the song** — the saved-loop
  indicators and markers no longer draw over the waveform bars. Markers are **purple
  inverted triangles** along the top edge; each saved loop is a **coloured line** along
  the bottom edge, **stacked into rows when loops overlap**. ADR 0023.
- **Every loop has its own colour** — saved loops are now distinguishable at a glance,
  each drawn in its own hue (the active loop heavier and full-strength, parked loops
  lighter). Overlap is still shown by row position. ADR 0023.
- **The minimap matches the waveform's loop colours** — the loop underlines on the
  full-song minimap now use each loop's **identity hue** (and the active loop's region
  is washed in its own colour), instead of all reading flat orange. A loop is the same
  colour in the overview as in the detail waveform. ADR 0023.
- **Fine-mode handles read clearly** — the precise-edit handles now draw **in front of
  the waveform bars** (they used to be partly hidden behind them) and are a **high-contrast
  cool white** instead of the old cyan, which blended into the blue bars. The "1" downbeat
  handle picks up the same colour. (Flagged for revisiting in a future theme pass.) ADR 0023.
- **The Mark button matches the markers** — the transport "Mark" icon is now an **inverted
  triangle**, the same shape markers take on the waveform (was a map-pin). ADR 0023.
- **Deep zoom now shows real detail, not stretched blocks** — when you pinch in close,
  the waveform **re-reads that slice of the song from the file** and draws it at full
  resolution, so individual note onsets and transients resolve where you're working
  (it used to just stretch the whole-song envelope, so a deep zoom looked chunky). The
  refresh is debounced and cached, and falls back to the stored envelope while it
  computes. ADR 0020.
- **Zoomed waveform now reads like GarageBand** — when you pinch to zoom in, the
  window **holds still** and the **playhead sweeps across it**, paging forward when it
  reaches the edge (it used to pin the playhead to the centre and slide the whole
  waveform underneath, which stuttered and made the playhead look frozen). A **Fit**
  button appears in the corner while zoomed to snap back to the whole song. ADR 0010.
- **Loops are created instantly — no naming step, and they start looping.** Confirming
  a captured region (**Y**) now creates the loop immediately, **auto-named** ("Loop 3"),
  active, **and playing** — it loops straight away without a separate tap on ▶. Rename it
  later from its row. The pop-up naming sheet is gone. Markers still ask for a name
  (a marker *is* its label). ADR 0019.
- **Waveform reads musically** — the per-bar envelope is now **energy-based and
  transient-resistant** instead of peak: each bar takes the median of several short
  RMS sub-windows, so it tracks the sustained level of the music and steps over
  rhythmic spikes (a snare no longer dominates the picture), then normalises to a
  high percentile rather than the single loudest sample. Brick-walled masters that
  used to render as a flat block now show verses dipping and choruses swelling. The
  stored resolution also grew (240 → 512 bars) for finer detail. Songs imported
  before this **re-extract their waveform automatically** the next time you open
  them. ADR 0017.

### Fixed
- **Pinch-to-zoom no longer moves the loop bounds in Fine mode** — when you pinched to
  zoom while adjusting a loop's handles, the first pinch finger grabbed a handle and
  nudged the boundary. The handle now snaps back to where it was grabbed the moment a
  pinch takes over, so zooming and bound-adjustment stay independent.
- **Haptics feel instant** — gesture buzzes (tap-tempo taps, loop catches, confirms)
  no longer lag on the first tap. The Taptic Engine is now kept warm via a cached,
  pre-prepared feedback generator instead of being re-allocated cold on every call,
  and the tempo editor warms it up front when it opens.

### Added
- **Undo a delete** — deleting a loop or marker now shows a **"Deleted X · Undo"**
  toast for a few seconds; tap **Undo** to bring it back exactly as it was (same
  identity, and re-activated if it was the active loop). ADR 0019.
- **See your whole loop & marker library on the waveform** — the detail waveform and
  minimap now draw **all** saved loops and markers, not just the active one. Markers
  hang as **pins from the top**; loops sit as **brackets along the bottom**. When loops
  **overlap or nest**, they **stack into lanes** (the later one drops a row) so overlap
  reads by position — colour stays reserved for state, with the **active loop** drawn
  brighter (plus its usual fill). ADR 0018.
- **Automator — per-loop speed trainer** — each loop row now has an **"A" control**
  (replacing the old speed·repeats text). Set a **start %**, a **target %**, how many
  **steps** to get there, and how many **loops per step** — the loop then ramps its speed
  in even steps as it repeats, plays its passes at the target, and **stops on its own**
  once the ramp's last automated pass has played (then rewinds, ready to run again). It
  climbs *or* descends (target below start = a slow-down trainer), or sits **level** when
  start = target; the per-step change is shown for you ("+5% each"). The setup sheet is a
  visual **ramp** with a climbing / falling / flat graphic and **BPM** equivalents when the
  song's tempo is known; **Set ramp** arms it **and starts the loop playing** from the top,
  a full-width red **Turn off ramp** disarms, and grabbing the speed slider hands control
  back. The stepping is pure, unit-tested math (`AutomatorConfig`); the engine counts loop
  wraps in source frames so the steps stay evenly spaced across speed changes. ADR 0013.
- **Song metadata editing** — **swipe a library row → Edit** to open a metadata sheet
  (`SongEditSheet`): title, artist, **album**, **year**, key, BPM, proficiency
  (tappable stars), and progression; **collection tags** (add / swipe-to-remove); a
  free-form **note**; and read-only **practice stats** — *Loops · Markers · Annotations*
  (annotations = loops + markers). The song record is where we enrich the data that
  drives practice routines. Filename-derived suggestions, a practice **journal**, and
  collections-as-playlists are planned next. ADR 0012.
- **Loading state when opening a song** — the practice screen now dims with a
  **spinner + "Loading song…"** while the audio file opens, instead of looking frozen.
  The file open (and the demo render) moved **off the main actor**, so the UI stays
  responsive on slow/iCloud reads and the overlay also blocks taps on the half-ready
  controls until playback is ready.
- **Song library + file import** — the app now opens to a **library** of your songs
  (`LibraryView`). Import any DRM-free local/iCloud **audio file** (the `+` button, or
  the empty-state button): Pocket takes a **security-scoped bookmark** for durable
  access, **extracts the real waveform** up front (`WaveformExtractor`), and persists it
  as a `Song` you open and practice with its **actual audio**. A first-run **empty
  state** offers Import or a bundled demo, retiring the auto-seeded arpeggio. The title
  defaults to the file name; richer metadata editing is next. ADRs 0011 (Slice 2) & 0001.
- **Persistence (SwiftData)** — loops and markers now **survive relaunches**. The
  domain (`Song` / `Loop` / `Marker`) is SwiftData `@Model`s, replacing the in-memory
  `WaveformMock`; the practice screen binds to a persisted `Song` via the model context.
  A CloudKit-ready foundation for the library, routines, and sync still to come. ADR 0011.
- **Pinch-to-zoom the waveform** — pinch the detail waveform to zoom into a section.
  The view **tracks the playhead**, so you navigate by seeking (tap / scrub / minimap)
  and the waveform follows — no separate pan gesture. The minimap **viewport box
  returns**, now live, showing the visible slice. The zoom + screen↔song-fraction
  mapping is pure, unit-tested math in `WaveformGesture`. ADR 0010.
- **Region looping** — an active loop now actually loops: playback wraps from the
  loop's end back to its start continuously and **seamlessly** — gapless *and*
  click-free, via a pre-rendered loop buffer whose seam is equal-power
  **crossfaded** (`AudioMath.crossfadeGains`) and played on `.loops` (boundary math
  in unit-tested `AudioMath.loopSegment`, wrap math in `AudioMath.loopedPlayhead`).
  A loop just loops (no on/off toggle — the per-loop `repeats` count is reserved for
  the future automator); a small **✕ exit chip** by the loop name returns to
  full-song playback. Decisions in ADRs 0006 & 0008.
- **Loop edit mode is now a distinct, modal state.** While creating or adjusting a
  loop the **transport bar greys out and locks**, and the mode-instructions line is
  replaced by an **edit toolbar**: a ▶︎ **audition** button (loop the captured region
  to hear it before saving — for Tap *and* Fine loops), a state label (**"New loop"**
  / **"Editing loop"**), and a **Y/N** decision (green **Y** = save, red **N** =
  discard — letters instead of ✓/✗ so they can't be mistaken for the loop's name).
  You leave edit mode via Y/N, not by switching modes.
- **Live loop-range preview** — adjusting a loop's bounds in Fine mode auditions the
  new region on handle-release (you hear only the edited loop, not the saved one);
  discarding restores the saved bounds.

### Fixed
- **Pinch-to-zoom no longer jumps the playhead** — finishing a pinch used to fire a
  stray tap-to-seek (and the spread could scrub mid-pinch), because the tap gesture
  only knew a pinch was happening while it was *mid*-pinch. The waveform now latches
  that a pinch occurred for the whole touch and swallows the trailing seek/scrub.

### Changed
- **Naming a new loop or marker is now just a name** — no position/range readout and
  no delete button (Cancel already discards a brand-new one). A dropped marker isn't
  added until you save it. Editing an *existing* loop/marker keeps the full sheet
  (range/position, playback, delete). The transport's **Loop and Mark buttons swapped**
  positions (Loop first).
- **Waveform interaction rationalised** (after pinch-zoom surfaced gesture clashes):
  **tap now seeks everywhere** — Scroll and Tap modes collapse into one *Navigate*
  behaviour (tap = seek · drag = scrub · pinch = zoom). Capturing at the playhead moves
  to **buttons on the transport**: **Mark** (drop a marker), **Loop** (punch in/out), a
  **Fine** toggle (precise handle-editing), and a reserved **Auto** slot for the future
  automator. The **hold-to-drop-marker** gesture is gone (it raced with pinch). The
  **time ruler now follows the zoom**, labelling the visible window. ADR 0005 (round 4).
- **Transport bar slimmed further** — tighter vertical spacing/padding and a smaller
  play control, to reclaim cockpit height. The freed space is reserved for the future
  automator entry (see ADR 0009).
- **Minimap viewport box hidden** until pinch-to-zoom exists — the detail waveform
  always shows the whole song for now, so the box was static and meaningless; it
  returns (live) with zoom. (`song.viewport` data retained.)
- **Practice screen refactored to a view model** (no behaviour change): state and
  the gesture/loop handlers moved out of `WaveformPracticeView` into an
  `@Observable` `WaveformPracticeModel` (+ `…+Actions` extension). The view drops
  from the SwiftLint file-length limit (400 → ~130 lines), making room for the
  next features. Decisions in ADR 0007.
- **Transport bar simplified**: the **"+" quick-capture** and the per-loop
  **repeat/clear controls** are gone — loop creation is owned by the Tap/Fine
  gestures, and an active loop simply loops (the explicit toggle was redundant;
  real region looping lands on a later branch). When a loop is active the
  transport now shows its **name** over its time range.
- **Confirm pill** is smaller and now lives on the **mode-instructions row
  (trailing)** in every mode, instead of floating over the waveform. On a Tap
  second-punch the captured loop **stays highlighted green** while you confirm.
- **Cockpit chrome slimmed**: the speed/tempo bar is more compact (smaller `×`
  readout, tighter spacing) and the minimap is shorter. The **minimap is now
  seekable** — tap or drag anywhere on it to move the playhead (also VoiceOver-
  adjustable), reclaiming vertical space in the pinned cockpit.
- **Loop capture flow refined** (2nd round of on-device feedback): the keyboard-
  free confirm step is now an **icon-only ✓/✗ pill floating over the waveform**
  (the old bar read as if the name were editable there). **Tap mode is now punch
  in/out** — taps mark the loop at the *current playhead* and never move it; only
  dragging scrubs. Discarding the name from a **Fine** selection now **keeps the
  selection** (handles + pill return) so it can be re-adjusted. ADR 0005 updated.
- Renamed the product from "Ore" to **Pocket** (module, targets, bundle id
  `click.decooperations.pocket`, repo `pocket-ios`, all docs). Dropped the
  Yoruba "friend" etymology, which no longer applies to the new name.
- Waveform practice screen restructured into a **fixed practice cockpit**
  (song strip, speed bar, waveform, ruler, minimap, transport) over a
  **scrollable reference area** (loops, markers, song info). Song info is
  demoted to the bottom, collapsed by default. See ADR 0003.
- Temporarily launch the app straight into the waveform practice screen (reverts
  to the home/planner once navigation lands in Phase 3).

### Fixed
- `project.yml` no longer regenerates (overwrites) the hand-maintained
  `Info.plist` — the stray `info:` block was dropping the Apple Music usage
  string, background-audio mode and portrait lock on every `xcodegen generate`.

### Added
- **Waveform gesture engine — UX polish** (from on-device feedback): Scroll mode
  now **drags to scrub** the playhead (tap still jumps, hold still drops a
  marker); Tap mode **plays a preview** from the first tap, filling the loop
  region green, and stops on the second; a live **time bubble** rides the
  playhead in every mode. Loop capture is now a keyboard-free **confirm bar
  (✓/✗)** that opens a native **naming sheet** (no more keyboard hiding the
  field). Loop & marker lists are **unified** — tap a row to use it (activate
  loop / seek to marker), edit via a trailing pencil. An existing loop's range
  can be **adjusted in Fine mode** via "Adjust range" (the reference area dims to
  focus the waveform). Name fields gained a **clear (✕)** button. ADR 0005 updated.
- **Waveform gesture engine** — the three transport modes are now live on the
  waveform: **Scroll** taps to seek and holds 650 ms (amber ring) to drop a
  marker; **Tap** drags to scrub and two taps capture a loop; **Fine** drags two
  blue handles to set loop bounds. Loop capture is named inline as before. The
  pure gesture math (point→fraction, bound ordering + min width, handle
  hit-testing) lives in unit-tested `WaveformGesture`. The transport **+** button
  remains as an accessible quick-capture. Decisions in ADR 0005.
- **Waveform practice screen** (Phase 1 skeleton) — SoundCloud-style mirrored
  waveform, speed/BPM bar, time ruler, minimap, transport bar with Scroll/Tap/
  Fine mode pills, all on the design tokens. Driven by mock data; audio engine,
  gestures and the asymmetric speed scale are later iterations.
- Loops & markers panels with **named, editable** entries: tap a row to edit
  (name/speed/repeats/delete) via a native sheet; activate a loop from its
  trailing play button. ADR 0003 records the interaction decisions.
- **Naming-on-capture** — capturing a loop slides in an inline creation panel
  below the transport (name field + range + Save/Discard, with a Reduce Motion
  fallback). Capture is triggered by a transport **+** button standing in for
  the Tap/Fine waveform gesture until the gesture engine lands.
- **Empty states** for the Loops and Markers panels (with hints that teach the
  real interaction), and an **unknown-tempo** state: `Song.bpm` is now optional
  and the speed bar shows a "Set BPM" affordance when it's absent — the speed
  multiplier works regardless. BPM derivation strategy recorded in ADR 0004.
- **Audio playback engine** (`PracticeAudioEngine`): real play/pause, seek, and
  pitch-preserving speed via `AVAudioUnitTimePitch`, with a live playhead. The
  practice screen's transport, speed bar and playhead are now driven by actual
  audio. A generated arpeggio (`SampleToneGenerator`) is the dev source (real
  file import is a later piece), and the waveform is downsampled from it.
  Pure helpers in `AudioMath` are unit-tested.
- SwiftUI `#Preview`s for the screen and each component (`WaveformPreviews`).
- Project scaffold (Phase 0): repo structure, XcodeGen `project.yml`, SwiftLint
  config, GitHub Actions (lint + build + test on PR; TestFlight on merge),
  Fastlane stubs.
- `SongRef` — source-agnostic song identity (local files + Apple Music), unit-tested.
- `TempoMath` — pure tempo/speed-slider/automator math, unit-tested.
- Design tokens, app entry point, placeholder home screen.
- Governance docs: `AGENTS.md`, `PROJECT.md`, `docs/architecture.md`, ADRs 0001–0002.
- `docs/design-brief.md` — self-contained design brief + working protocol for
  designing the UI with Claude (design system contract, screen inventory,
  per-screen request template, definition-of-done).
- Infrastructure stub for the Phase 4 Claude proxy.