# Routines

A routine is an ordered run of things you already have — exercises, loops, whole songs — with rests
where you want them, played through in one sitting. You build it once and start it whenever, and the
app moves you through it so you are not deciding what comes next while you are meant to be playing.

Find them at **Practice ▸ Routines**.

## The library

<!-- shot: routines/library | role: screen
     | alt: The Routines library listing routines, each row with a play control, a summary of its blocks and rests, and — where the routine has been run — a second line giving how many times and when
     | state: seeded library, Practice ▸ Routines, several routines saved -->

A fresh install arrives with one, **Morning Routine** — two warm-ups, a rest, alternate picking, a
rest and a scale — so there is a whole session to look at before you build your own. It is an
ordinary routine, and you can take it apart.

Each row is one routine, newest first until you choose otherwise, under a count of what is in it — **4 blocks · 2 rests**.
Once you have run one, a second line underneath says how many times and when: **Practised 11 times ·
yesterday**. A routine you have not run yet simply doesn't carry that line, rather than saying so.
The row also says roughly how long the routine runs — the same estimate you see when you open it.

The row has two halves and they do different things: **▶** starts the session, and tapping the name
opens the routine to read or edit.

Hold a row for **Play**, **Edit**, **Add to folder…**, **Duplicate**, **Favourite** and **Delete**.
As everywhere else, delete waits behind an undo toast.

The toolbar's options control holds the favourites filter, the sort keys, **Generate a quick
session**, which is covered in [Today's session](sessions.md), **New folder…**, and **Receive a
routine…**, for a session somebody sent you — see [Receiving one](#receiving-one).

Routines can be filed into **folders**, the same folders your exercises use — hold a row and tap
**Add to folder…**, or make one with **New folder…**. You start with none, and a library that has
none offers a **New folder** row above your routines. Folders work the same way here as they do in
the Exercises library, and they are the same folders: a folder called **Beginner** holds whichever
of your drills and whichever of your sessions you put in it, and each library shows you its own
side. So a folder with six drills in it and no sessions reads **0** here — there is nothing of *this*
library in it yet. The whole of how they work is written up once, under
[Folders](exercises.md#folders).

**Sort by** offers four: **Recently Added**, which is where the list starts and where it stays until
you change it; **Name**; **Last Practised**, most recent first, with routines you have never run at
the end rather than the beginning; and **Length**, shortest first, using the same estimate the
routine states about itself. **Order** flips any of them.

**Search** narrows the list by name *and* by description, so a word you only ever wrote in the prose
— the week of a course, who a session is for — still finds the routine. Clearing the field puts the
whole list back.

## Building one

**+** opens a new routine straight into its editor. Nothing lands in your library until you save, so
a routine you start and abandon leaves nothing behind.

<!-- shot: routines/editor | role: screen
     | alt: The routine editor in edit mode, with the Name field, the About section, the numbered blocks under Practise and Add exercise, loop or song right beneath them
     | state: Practice ▸ Routines ▸ + , three blocks added -->

- **Name it** — the field at the top. Naming is what keeps it in your routines to run again.
- **Add exercise, loop or song** opens a picker grouped by kind. It stays open as you tap, so you
  can add several in one go, and a second tap on something takes it back out again.
- **Drag** a block by its handle to reorder. Handles only appear while you are editing — a routine
  you are reading cannot be rearranged, by a drag or anything else.
- **Swipe left** on a block to remove it.
- **Swipe right** on a block for **Record**, which works while reading too.
- **Tap** a block to set how many times it repeats — up to nine back-to-back runs before the routine
  moves on.

<!-- shot: routines/repeat-block | role: detail
     | alt: The repeat sheet for one block showing ×3 and the stepper that sets it
     | state: routine editor, a unit block tapped, repeat set to 3
     | crop: 25,1635,1155,675 -->

An **Estimated length** reads under the block list and re-reckons as you add and remove things, so
you can see whether what you are building fits the time you actually have. It stays on the routine
once you save it, where it sits with the routine's history — see
[Reading a routine without playing it](#reading-a-routine-without-playing-it).

**Save** commits; **Cancel** discards everything since you tapped Edit, and asks first if there's anything to
discard.

**Or add from the drill's side.** Hold a row in **Exercises** or **Loops** and tap **Add to
routine…**. Tap a routine and the drill or loop goes in as its last block, saved on the spot — no
Edit, no Save. Tap the same routine again to take it back out, or tap another to add it there too;
a routine that already has it says *already in it*. A loop asks whether it goes in as **Practice**,
**Listen** or **Improv** when it can be more than one. **New routine…** makes one with it as the first
block. To put it anywhere but the end, open the routine and drag it.

**Or from a song's map.** On **Map the song**, hold a piece and choose **Pick pieces…**, pick its
neighbours, or a line and the chords under it, and tap **Put it together** to make a routine of them. See
[Mapping the song](songs.md#mapping-the-song).

### Rests

**Insert rest** does two different things. **Tap** it and a rest goes on the end, which is what you
want while you are still adding blocks in order. **Hold** it and the block list turns into the gaps
between your blocks, each one tappable — which is what you want once the order is settled and you
are breaking a finished routine up.

<!-- shot: routines/rest-insert | role: panel
     | alt: The block list in rest-insert mode, showing tappable gaps between the blocks under the header "Tap where a rest goes"
     | state: routine editor, Insert rest held -->

Tap a gap and a rest goes there. You can keep going down the list. **Done placing rests** returns to
the ordinary list.

The hold is the sort of thing you would never find on your own, so the row says **Hold to place**
once there is anything to place between.

You cannot put two rests next to each other. Try it and the app says so rather than silently
refusing: two rests in a row is one longer break, and the rest that is already there is the one to
lengthen. Rest length is a single setting, under **Settings ▸ Routines**.

## Playing one

**Start** at the bottom of a routine — or **▶** on its library row — takes over the whole screen.

<!-- shot: routines/player-block | role: screen
     | alt: A routine block in play, with the progress strip across the top marked Start and Finish and the block's own run screen beneath it
     | state: seeded library, a routine playing, its second block -->

Across the top is the **progress strip**: one segment per block, marked **Start** and **Finish**, with
**‹** to step back and **›** to skip ahead. A multi-run block shows which repeat you are on. **✕**
leaves the session, after asking **Leave this routine?** in case the tap was an accident: **Keep
practising** puts you back where you were, and the blocks you have finished stay in your log either
way. If you're part-way through a note on a Done screen, the question says that goes too.

Underneath, the block is just its own run screen. An exercise block is the exercise run screen with
its settings and its staircase; a loop block is the loop; a song block plays the song, round and round
until you tap **Done** (or once through, with **Loop song blocks** off); a block of saved puzzles asks a
round of its [puzzles](puzzles.md), one round a run. What
drops out is authoring and review: you cannot edit a block's shape or change its meter here, and the
takes and journal bar is not on this screen either. A routine is where you play the thing. The
**quick note** button stays, because a routine block is exactly where a note tends to be owed — and
a block you set to record shows its recording timer here, which is a readout, not a button. If the block ends
while you're part-way through a note, the routine waits until you've closed it.

A block that ends when you say so has its own **Done**, or **Finish** on the last block. It is never
up beside **✕**, which leaves the whole routine: **Done** finishes only this block. On a song
block it sits under the play-along speed once the song is playing. On an active listening, improvise or
**Your own practice** block it is at the bottom right, in a bar that also shows the time left when the
block has a length. While you type a note, **Done** steps out of the way and the time left stays.

Every block gets a **3 · 2 · 1** count-in, so an auto-started block never begins mid-stride. A block of
saved puzzles has no beat to count in, and waits for its **Start**.

### Tuning up

Starting a routine asks first: **Tune up first?**, over three answers.

- **Tune up** opens the whole tuner — the same one in the [Toolkit](toolkit.md#tuner) — with
  **Start practising** pinned to the bottom. Tune, then tap that and the routine begins.
- **Not now** starts the routine straight away.
- **Don't ask again** starts it and never asks again. That is the same switch as
  **Settings ▸ Routines ▸ Ask to tune up**, so you can put it back from there.

It is asked once at the start of a session and never again during it, and nothing about it tells you
whether you are in tune with anything.

Between blocks the tuner is always one tap away, whether or not you left that question switched on:
the **tuning fork** in the corner of a rest countdown, and of a block's completion screen, opens it
over the session. **Done** puts you back where you were.

There is no tuner **during** a block. A block is playing audio and the tuner needs the microphone,
which are two things the phone cannot do at once here — so tuning happens in the gaps, or you leave
the block with **›** or **✕** first.

### Between blocks

Finish a block and you land on its own completion screen: **Nice work**, an optional mastery rating,
an optional tagged note, and — for an exercise or a loop — the offer to move its command tempo up to
what you just played, or settle it down to something you own, with its warm-up and reach beside it.
**Up next** names what follows.
**Continue** moves on; the last block says **Finish** instead.

If the block was set to record, the completion screen says **Take saved** with its length, and
**Listen** plays it back before you rate anything. With **Advance automatically** on there is no
completion screen to carry it — the take is still saved, and you will find it in the Journal and on
the drill's own takes bar.

<!-- shot: routines/block-done | role: screen
     | alt: The between-blocks screen showing Nice work, the five mastery dots, the tag chips and a note field, the Change the command tempo switch, and Continue
     | state: seeded library, a routine mid-session, a block just finished -->

A **rest** block is a countdown with the next block named under it, and it moves on by itself.

None of that is compulsory. An unchanged rating, an empty note and an untouched tempo offer all
commit nothing.

On an exercise, accept a move and the rating starts again at the new tempo, so next time the dots
open blank. Your last rating stays with the drill as *Last rated 5 at 70 BPM*, under its Mastery row.
A loop keeps no rating at all: yours leans the offer, a note you write there keeps it, and the dots
open blank every time.

**See Help & FAQs: "What's the difference between mastery and command tempo?"**

### At the end

<!-- shot: routines/session-complete | role: screen
     | alt: The session-complete screen listing what you practised and asking how it went, with a Done button
     | state: seeded library, a routine played to the end -->

**Session complete** recaps what you worked through — what, never how well — and offers one note
about the sitting as a whole. That is the note for the things that belong to the hour rather than to
any one block: how the hands felt, what the room was like, what you would do differently. It files
under the session rather than under whichever drill happened to be last.

After a session from [Today's session](sessions.md) or a quick session, the screen also offers
**Save as a routine**, just above **Done**. Those sessions don't join your routines unless you save
them — see [keeping one](sessions.md#keeping-one). One tap keeps it under its name, and the button
gives way to *Saved to your routines*.

## How it moves — the settings

**Settings ▸ Routines** holds five:

- **Auto-start blocks** — whether each block begins on its own. The first block always waits for a
  deliberate start, and so does a block of saved puzzles: a round needs no instrument, so there are no
  hands to keep busy.
- **Advance automatically** — whether to skip the between-blocks screen entirely.
- **Rest length** — how long a rest lasts.
- **Loop song blocks** — whether a song block repeats as an open jam rather than ending.
- **Ask to tune up** — whether starting a routine asks. See [Tuning up](#tuning-up).

**Settings ▸ Practice** holds two more that touch routines: **Starting point for new reminders**,
and **Reminders you've set** — the list of live ones, each editable from there. See
[Reminding yourself](#reminding-yourself).

## Reading a routine without playing it

Opening a routine gives you the read-only view. Tapping a block there pushes a preview of it — its
content, its tempo anchors, its staircase, and an audition — so you can check what is in a session
without starting it. **Edit** is what unlocks the changes, so a routine cannot be rearranged by
accident.

### Recording a block

**Swipe a block right** in the routine's list and it offers **Record**. That is the whole gesture:
the block now captures a take while it runs. Swipe right again for **Don't record**. It works whether
or not you are editing, because this is a decision about the next run rather than a change to the
routine's shape.

Opening the block gives you the same switch, **Record this block**, with the explanation beside it —
what the take covers and where it is saved. The switch and the swipe are the same setting.

Either way: the recording starts when the block does and ends with it, and there is nothing to tap
during the block itself — the decision was made in advance, so your hands stay on the guitar. A red
dot and a running timer sit above the transport while it records, so you always know the microphone
is live.

<!-- shot: routines/block-record | role: detail
     | alt: The Record this block switch on an exercise block's preview, turned on, with the line explaining that the take starts with the block
     | state: seeded library, Practice ▸ Routines ▸ Morning Routine, first block opened
     | crop: 56,1130,1094,390 -->

It is per block on purpose. One drill in a session is usually the one worth hearing again; the
warm-up before it is not, and a whole session recorded is a folder nobody opens. Blocks set to
record carry a small waveform badge in the routine's block list, so you can see which ones do
without opening each.

The take is saved against the **exercise or loop you played, not the routine** — so it turns up
wherever that drill's takes turn up, and it survives if the routine is ever deleted.

The first time you turn this on, the app asks for the microphone. That happens here, while you are
building, and never mid-session: a routine cannot wait on a permission prompt. If microphone access
is off, the switch says so and points at Settings.

**Active listening** and **improvise** blocks take the mark too, and it means something slightly
different on them. Those blocks have always been able to record from their own screens, because they
never start on their own — but only if you remembered to reach for the button mid-session. Marked,
the take starts with the backing track instead, and the block's own record ring is still there,
already armed, if you want to stop it or change your mind for this one run. A block with no time
limit records until you tap **Done**.

There is no completion screen after one of those — an ear or improvise block has nothing to rate and
no tempo to move, so the routine goes straight on. The take comes back to you **on the block itself**:
stop the backing track and **Take saved** appears with its length, beside the way into that loop's
takes.

**Your own practice** blocks are the one kind that does not carry the switch. A freeform block has
no start — it simply appears, and you play — so there is no moment for a take to begin with. It
keeps its own start and stop button, in a routine exactly as outside one.

A saved routine tells you three things about itself. **Estimated length** is roughly how long
running it end to end would take. **Last practised** is when you last ran it, or **Not yet** if you
never have. Under those, how many times you have practised it.

A run counts as one practice however many blocks it holds — a routine of six exercises done in one
sitting is one, not six. Two runs inside the same half hour also count as one; a morning and an
evening count as two.

<!-- shot: routines/history | role: detail
     | alt: The length and history section of a saved routine, showing its estimated length, when it was last practised and how many times
     | state: seeded history, Practice ▸ Routines ▸ Morning Routine, read-only
     | crop: 70,1375,1065,445 -->

It counts and it dates, and that is all it does. There is no target to hit, nothing that goes up or
down against last week, and nothing anywhere that remarks on a gap.

### Reminding yourself

A saved routine can carry a **Reminder**: switch on **Remind me**, pick the days, pick the **Time**.
Red Moon then says, on those days at that time, what is waiting — the routine's name and how many
blocks it holds. Tapping it opens that routine. If that would close something
you'd lose, a routine you're playing or words you haven't saved, Red Moon asks first.

The footer tells you when the next one is due. Nothing else is ever said about it. **If you miss
one, nothing happens** — no second reminder, no note of it, no number on the app icon, and nothing
anywhere that mentions the days you didn't play. Red Moon does not watch for your absence, so there
is nothing for it to react to. A reminder is an appointment you made, and the only thing that
changes it is you.

Deleting a routine takes its reminder with it.

The **Next reminder** widget keeps the next one on your [Home Screen](getting-started.md#on-your-home-screen). It stays up for
an hour after its time, so **Start** is still there when you sit down. A crossed-out bell means notifications are off for Red
Moon. If you've just changed that in the Settings app, the bell follows once you've opened Red Moon and left it.

**Settings ▸ Practice** holds two things about reminders, and neither of them sends anything.
**Starting point for new reminders** is the days and time a *new* reminder begins from, so you set
your week once instead of on every routine; it changes nothing you have already set, and there is no
switch there that turns reminders on for everything at once — a reminder is always something you
asked for on a particular routine. Under it, **Reminders you've set** lists every routine that has
one, with its days and time, so there is one place that answers "what is actually set" — and tapping
a row opens that reminder, so you can change its days, its time, or switch it off from there.

If you have turned notifications off for Red Moon, the reminder stays exactly where you set it —
but the app stops claiming it will arrive. A note at the top of the Reminder section says so and
offers a way through to iOS Settings, the footer reads **Not being delivered** instead of naming a
next time, and the days lose their colour. The switch itself stays live, because turning a reminder off
is the one thing you must always be able to do. Everything else works exactly as it did.

It's the same if you left Red Moon while iOS was still asking about notifications, since nobody has
said yes. There the note has **Allow notifications**, which asks you again. Once they're allowed,
every reminder you've set starts to arrive.

A routine also carries a description, under **About** — what the session is for, in as many words as
you like. It is the thing that will not fit in a name: who it is for, which week of the course it
covers, why the blocks are in the order they are. It sits behind the same **Edit** gate as the
blocks, so you read it at any time and change it with Edit, and **Save** keeps it. A routine you
have not described shows no About section at all until you add one. The starter **Morning Routine**
arrives with one.

A saved routine also carries **References** (where you learned it), and this is the one that matters
most: a course, a teacher's assignment, a book chapter belongs to a whole session rather than to any
single drill in it. It sits behind the same **Edit** gate as the blocks — you can read the links at
any time, and adding or removing one is a change you keep with **Save**. A block's preview shows the
drill's own links too, read-only. See [Where you learned it](references.md).

## Handing one to somebody else

A saved routine carries a share control in its toolbar, beside **Edit**. It opens **Send this
routine**, which says what goes and what stays before anything is sent. **Sent as** shows your artist
name from **Settings ▸ You**, which goes with the routine. With no name set, none is sent. **Send…** in
the top corner opens the share sheet.

Every exercise the routine uses travels with it. The person you send it to gets the session
complete — the blocks in order, the rests, the reps, the name, the description — on a phone that has
never seen your library.

### A link or a file

At the top, choose how it goes. It's **Link** each time you open the screen.

- **Link** packs the whole routine inside a web address. They tap it in the message and Red Moon opens
  it. Nothing is uploaded, and Red Moon keeps no copy.
- **File** makes a small *Red Moon practice* file, for AirDrop, Mail and Files.

A long routine doesn't fit in a link. The screen says so and sends it as a file, and tells you when it
would fit without its songs. Somebody who hasn't got Red Moon can tap the link too: it opens a page that
shows what's in the routine and where to get the app. Once they have it, they go back to that page and
tap *Open in Red Moon*, or tap the link again.

A link can be read by anyone who has it, so whoever it's forwarded to can open it, and it can't be taken
back.

### A routine that plays your songs

When a block plays one of **your own loops or songs**, you choose whether the songs go too:

- **Include the songs** is on to start with. Each song a block plays goes with it, with all its
  loops, markers and tempo grid, as [Send this song…](songs.md#taking-a-song-somewhere-else) sends
  one: **without its audio**. The **Songs** list shows each one with how many loops it has. At the
  other end the blocks are already pointed at the songs, and play once they've added their own copy
  of each recording.
- Turn it off and those blocks arrive named — the loop and the song it came from, in words — and the
  person at the other end fills them in with their own material.

<!-- shot: routines/send-routine | role: screen
     | alt: Send this routine for Low Road, start to finish, with Link picked over File, Include the songs on, a note that the audio stays, and Low Road in the Songs list
     | state: seeded library, the received routine Low Road, start to finish added, its share control -->

Either way, the routine they receive is the same length as the one you sent.

A song sent in a routine carries the same things as one sent on its own, and leaves the same things
behind: the audio, your pieces and the song's tab, mastery, takes and notes stay with you.

**Each exercise goes with the tempo you practise it at**, as somewhere for them to start.

**What you have done with the routine does not go with it.** Not when you last practised it, not
your star, not your mastery ratings, and not the command tempos you've reached on its loops. Nothing
on their phone says anybody has reached a tempo: their own first run is what measures it. Recordings
never cross in a routine, whether or not its songs go.

Nothing is uploaded. The link or the file is made on your device and handed to the share sheet, and
where it goes after that is your choice alone.

## Receiving one

The same routine opens on the other side, and there are two ways in.

**Tap it wherever it arrived**, the link in the message, or the file in Messages, Mail, Files or an
AirDrop, and Red Moon opens. If another app offers to open a file, choose Red Moon from the list. Nothing
has to be set up first. If you are in the middle of something in Red Moon, playing another routine for
instance, it comes up once you have closed that.

**Or fetch a file yourself.** Routines ▸ the options control ▸ **Receive a routine…** opens a file
picker showing the practice files it can read and nothing else, which is the way in when the file
has been sitting in Files or iCloud Drive for a week.

A single exercise can be shared the same way, and the picker does not mind which it is handed: a
shared drill picked here lands in your exercises rather than your routines, and a song sent with its
loops lands in your library, and Red Moon says so.
See [Handing one to somebody else](exercises.md#handing-one-to-somebody-else).

Either way, the same thing happens next: Red Moon shows you **what is in it before it lands**. You see
its name, how many blocks it has and about how long they take, then every block in order, with an
exercise's target tempo or the song a loop comes from. Under that is a **Songs** list when songs came
with it, the sender's notes, and the name the sender gave (when they have an artist name). **Add** puts
it in your library, and the message after it can **Open** it; **Cancel** leaves nothing behind. Red Moon
can't check who wrote a file, so the name is the sender's
own word, and every number in the file is held to what Red Moon's own screens allow before you see it.

<!-- shot: routines/receive-routine | role: screen
     | alt: Add this routine? for Low Road, start to finish, sent by Jack Trader, with its two blocks listed, how long they take, and Low Road under Songs
     | state: seeded library, a routine sent with its song opened, before Add -->

Songs that came with it land in your library too, with their loops and markers and without their
audio. Open each one and choose your own copy of the recording with **Find the file**
([Receiving a song](songs.md#receiving-a-song)); the blocks play it from then on. Each is a new song
of your own, named as a song sent on its own is: if you already have one with that title, the new one
is named after the sender, like *Low Road - Tomisin copy*, and the **Songs** list says so before you
add.

**It is your copy from the moment you add it.** The routine and its exercises are new rows with your
own ids, so renaming or reworking them touches nothing the sender has, and nothing already in your
library is changed, merged over or replaced. Add the same file twice and you get two routines — the
app never guesses that two things with the same name are the same thing.

**You can keep a routine you were sent without the plan.** It's in **Practice**, under **Sent to you**.
Open it to read through its blocks, look at its exercises, open its songs and loops, send it on, or
delete it. **Start** needs the plan, and so does changing it. Once the plan starts, the same page has
both. [An exercise sent on its own](exercises.md#receiving-one) works the same way.

**See Help & FAQs: "What's free, and what is the plan for?"**

Blocks whose songs weren't sent arrive as **skipped blocks that still say what they were** — *Chorus —
Slow Bend*, in the sender's words, under *Skipped — not on this device*. The routine keeps its shape and
its length, and you know what to put there when you get to it. A block skipped because *you* deleted
its unit still reads **Unit removed**: those are different facts and the rows say so.

A file written by a **newer version** of Red Moon is refused rather than half-read, and says so:
update the app and open it again.

## Next

- [Let the app plan a session around a goal](sessions.md)
- [Build the drills that go in one](exercises.md)
- [Every hold, swipe and pinch](gestures.md)
