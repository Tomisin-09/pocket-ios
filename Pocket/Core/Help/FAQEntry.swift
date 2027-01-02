import Foundation

/// One entry in the Toolkit **Help & FAQs** screen (ADR 0145) — a question a player actually asks and a
/// paragraph answering it, grouped by area. A straight clone of `GlossaryTerm`'s shape (ADR 0096 Slice 1)
/// for the same reason: static in-house reference content, no audio, no state, no dependencies.
///
/// Pure value type with no SwiftUI/SwiftData import, so the catalog and the search filter are
/// unit-tested. Answers describe **what the app does** — they never coach, grade or score the player
/// (ADR 0070), and every word is ours (the content-strategy rule in `docs/backlog.md`).
///
/// **No price and no trial length may appear in an answer** (ADR 0145 D6). Both are App Store
/// Connect's (ADR 0256 D1), and the wall states them as the storefront has them, so an answer naming
/// one would go wrong the day either changes. `FAQEntryTests` pins this.
struct FAQEntry: Identifiable, Equatable {
    /// The area an entry belongs to — drives the grouped sections in `FAQView`. Declaration order is
    /// the display order, and it is deliberately the order a new player meets the app in.
    enum Area: String, CaseIterable, Identifiable {
        case gettingStarted = "Getting started"
        case audio = "Audio & files"
        case concepts = "How practice works"
        case tab = "Naming notes & tabs"
        case plan = "Your plan"
        case privacy = "Your data"

        var id: String { rawValue }
    }

    let question: String
    let answer: String
    let area: Area

    /// Stable identity for `ForEach` **and** for `FAQView`'s expansion set — questions are unique
    /// across the catalog.
    var id: String { question }

    /// Case- and diacritic-insensitive match of a search query against the question **or** its answer,
    /// so someone hunting "iCloud" finds the storage answer even though the word is only in its body.
    /// An empty/whitespace query matches everything (the unfiltered list). Reused verbatim from
    /// `GlossaryTerm.matches(_:)` — the two screens must filter identically.
    func matches(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return question.range(of: trimmed, options: options) != nil
            || answer.range(of: trimmed, options: options) != nil
    }
}

extension FAQEntry {
    /// The support address, as plain text.
    ///
    /// ⚠ **This is not decoration.** The Contact-support row used to be a `mailto:`, which silently
    /// did nothing on a device with no Mail account configured; ADR 0161 replaced it with an in-app
    /// form. The address still has to exist somewhere a player can read and copy it — the "How do I
    /// get help" answer below (ADR 0145) — and the reason got *stronger*, not weaker: a form that
    /// posts over HTTPS can fail visibly, and `SupportSendError.rejected` points the player straight
    /// at this address when retrying won't help. Removing it from that answer breaks the only
    /// fallback, and now breaks an error message too.
    static let supportAddress = "support@decooperations.co.uk"

    /// The full help catalog. Grouped by `Area`; within an area, ordered by how early a player is
    /// likely to hit the question rather than alphabetically — unlike the glossary, these are not
    /// looked up by name.
    static let all: [FAQEntry] = [
        // MARK: Getting started
        .init(question: "What is Red Moon?",
              answer: "A practice studio that runs on music you already own, built so your practice "
                + "adds up instead of starting over each day. It holds two things that usually "
                + "live in separate apps. One is the audio: bring in a song, mark the bars you "
                + "can't play yet, slow them down and run them against a click. The other is the "
                + "session: those loops become blocks you can line up with your own drills and "
                + "press play on. Alongside both, a tuner and metronome, chord and theory tools, "
                + "and a journal of what you actually did. It doesn't replace the lesson, the "
                + "video or the teacher you learn from — it keeps hold of what you took from "
                + "them, and it's where you go to get it under your fingers.",
              area: .gettingStarted),
        .init(question: "Where do I start?",
              answer: "Import a song and play it. When the passage that keeps falling apart comes "
                + "up, tap Loop where it starts and Loop again where it ends — that span now "
                + "repeats. Slow it right down, slower than feels necessary, and let it go round. "
                + "When it's clean, nudge the speed up. That's one half of the app, and it's the "
                + "half to start with. The other half is what to do with it tomorrow: save that "
                + "loop and it becomes a block in a routine, next to drills you built and other "
                + "songs you're working on. Most people find the loop first and the routine a "
                + "week later.",
              area: .gettingStarted),
        .init(question: "Do I need to read music?",
              answer: "No. Exercises are drawn on a fretboard, a strum lane or a chord grid, and songs "
                + "are shown as a waveform you can see the shape of. Nothing in Red Moon requires "
                + "standard notation, and the Glossary in the Toolkit explains any term you meet.",
              area: .gettingStarted),
        .init(question: "Can I make the words easier to read?",
              answer: "Yes. Red Moon follows what you choose in iOS, in Settings ▸ Accessibility ▸ Display & Text "
                + "Size: Larger Text, Bold Text and Increase Contrast. If its lettering is hard to read, turn on "
                + "Plain font in Settings ▸ Appearance here, and the app uses the lettering the rest of your "
                + "device does.",
              area: .gettingStarted),
        .init(question: "How do I get help or report a bug?",
              answer: "Settings ▸ About ▸ Contact Support writes to us from inside the app — your "
                + "email, your message, and the version and device you're on, which the form shows "
                + "you before it sends. No Mail account needed. You can also email \(supportAddress) "
                + "directly; select and copy that address from right here. It helps to say what you "
                + "were doing when it went wrong and what you expected instead. If the app crashed "
                + "or froze, Settings ▸ Help & About ▸ Diagnostics shows what iOS reported and can "
                + "add one line about it to your message.",
              area: .gettingStarted),

        // MARK: Audio & files
        .init(question: "What audio can I practise with?",
              answer: "Audio files on your device or in iCloud Drive — your own purchases, your own "
                + "recordings, backing tracks, anything you can put in the Files app. Red Moon is a "
                + "practice tool, not a streaming player.",
              area: .audio),
        .init(question: "Why can't I use Apple Music or Spotify?",
              answer: "Streaming audio is encrypted on the way to your speakers, and no app — not this "
                + "one, not any other — can reach the raw sound underneath it. Slowing a passage down, "
                + "looping it and drawing it as a waveform all need that raw sound, so Red Moon is "
                + "built on files you hold rather than streams you rent.",
              area: .audio),
        // ADR 0148: importing **copies** the file into the app. This answer described the older
        // behaviour — a link to the file where it lived — and told players to re-import, which would
        // have made a *second* song and stranded everything attached to the first (§6).
        .init(question: "My song stopped playing — what happened?",
              answer: "Importing a song copies the audio into Red Moon, so moving, renaming or "
                + "deleting the original in Files doesn't affect the copy you practise with. A song "
                + "can still go missing two ways: it was added by an early version that pointed at "
                + "your file rather than keeping its own copy, or Red Moon's copy itself is gone — "
                + "removed to free up space, or lost in a restore. Either way, open it and choose "
                + "Find the file — your loops, markers, takes and history all stay with it. Don't "
                + "re-import: that makes a second song and leaves your work on the first.",
              area: .audio),
        .init(question: "Does slowing a song down change its pitch?",
              answer: "No. The pitch is held where it is however far you slow the tempo, so a passage "
                + "at a crawl is still in the key you'll play it in. Speeding up works the same way, up "
                + "to one and a half times the original.",
              area: .audio),
        // ADR 0154. Says the limitation plainly rather than implying anchors solve variable
        // tempo outright — a track that genuinely accelerates still needs marking as it goes.
        .init(question: "The click drifts out of time with my song. Why?",
              answer: "Because a song here has one tempo and one starting point, and the app draws "
                + "an even grid from them. That fits anything played to a click. It doesn't fit a "
                + "band or a producer who played to feel — the pulse moves, and a grid that's right "
                + "on average slides out of time and back in again. When it drifts, set the 1 again "
                + "at the point where it's wrong: the grid re-locks from there and keeps the 1 you "
                + "set earlier. On a track that speeds up or slows down throughout, expect to mark "
                + "it a few times as you work through it.",
              area: .audio),

        // ADR 0163. The hold has no affordance on screen, so this and the Settings row are the only
        // ways to find it — which is exactly why the Settings row stayed.
        .init(question: "Can I change how the song player looks?",
              answer: "Yes — which side the loop button sits on, whether the whole-song strip and the "
                + "marker labels show, and what pinch-to-zoom holds still. Hold \"Loop controls\", "
                + "just under the speed bar, to reach them without leaving the song, or open "
                + "Settings ▸ Song player. They're the same four switches either way, and they apply "
                + "to every song.",
              area: .audio),

        // MARK: How practice works
        // These two are linked from the first-song walkthrough's beats (ADR 0149 §6), which point here
        // rather than explaining themselves. `SongWalkthroughTests` pins that every linked question
        // exists, so rewording one breaks a test, not a link.
        .init(question: "Why loop one part of a song?",
              answer: "Because the part you can't play yet is rarely the whole song — more often it's "
                + "four bars, or one change. A loop plays just that span and goes round until you stop "
                + "it, so those bars come up as often as you need them without you having to find them "
                + "again. Tap Loop where it should start and again where it should end; drag either "
                + "edge afterwards to move it.",
              area: .concepts),
        .init(question: "What happens to a loop I save?",
              answer: "It stays with the song. Saved loops are listed under Loops on the song's "
                + "screen: tap one to play it, and hold it for its settings — the fastest speed you "
                + "play it cleanly, whether it makes a good bed to improvise over. A loop "
                + "can also go into a routine as a block, next to your drills and other songs, so it "
                + "comes round again in a session.",
              area: .concepts),
        .init(question: "What's the difference between mastery and command tempo?",
              // ADR 0145 D5: **quote** the in-app explanations rather than restating them, so the two
              // surfaces cannot drift apart. `PracticeFieldInfo` lives in `FieldInfoLabel.swift`; both
              // are plain `String`s in this module, so interpolating them keeps this file pure.
              // Cross-referenced there. `FAQEntryTests` asserts both substrings survive. Since ADR 0359
              // a loop has one measure, so the two quoted are a loop's command and an exercise's.
              answer: "A loop is measured by its command tempo alone: \(PracticeFieldInfo.commandTempo) "
                + "An exercise keeps two separate axes, and that's deliberate — for a lot of material "
                + "the bottleneck isn't speed. Command tempo: \(PracticeFieldInfo.exerciseCommandTempo) "
                + "Mastery is how cleanly you own it, the rating out of five you give on the Done screen. "
                + "A loop's Done screen asks how clean the run felt too: rate it highly and it offers to "
                + "raise the command tempo, low and it offers to settle it. The loop doesn't keep that "
                + "rating, but a note you write there does.",
              area: .concepts),
        .init(question: "Does Red Moon score my playing?",
              answer: "No, and it never will. Nothing here listens to you play and tells you how good "
                + "it was. Mastery is your own call, recorded because it's useful to you later — not a "
                + "grade the app hands down. Recordings are yours to listen back to and nobody else's. "
                + "Time a round of puzzles and the time is how long your answers took, with 5 seconds "
                + "added for each miss. It says nothing about your playing, and only your quickest is kept.",
              area: .concepts),
        .init(question: "What is a ramp?",
              answer: "A ramp is a run that changes speed for you so you don't have to think about it. "
                + "It starts below the tempo you already own the material at, holds each step long "
                + "enough for it to settle, then climbs. Some ramps ease back down at the end, so you "
                + "finish somewhere clean rather than at the edge.",
              area: .concepts),
        .init(question: "How long is a practice session?",
              answer: "Sessions are sized in blocks, not minutes. Quick, Focused and Full build one, "
                + "two and four focused blocks, and a handful of items rotate inside each block — so "
                + "the same material gets several short exposures rather than one long grind. The "
                + "minutes shown are an estimate derived from the blocks; edit a session and the "
                + "estimate follows.",
              area: .concepts),

        // MARK: Naming notes & tabs
        // Name the notes and My tabs share one neck editor (ADR 0235 D3), so these answer both. Tap counts
        // follow ADR 0230 D1 (heard as one, one tap), and a chord's strings ADR 0420 D1; bend shapes follow ADR
        // 0288, and a bend let down on a tap of its own, Release under Into it, ADR 0296. The controls are quoted
        // as they read: *Into it*, *Another string too?*, *Bend*, *Release*, *Pre-bend*, *Take note … out*. Every tab example in
        // the letters answer is pinned to what `TabLine.cell` writes (`FAQEntryTests`).
        .init(question: "Do I tap a hammer-on, slide or bend once or twice?",
              answer: "Tap what you hear. A quick hammer-on, pull-off or slide can sound like one note "
                + "or two. Heard as two, tap twice, and pick the move under Into it on the second: it "
                + "joins from the note before. Heard as one, tap once, pick the move, then tap the fret "
                + "it started on. The tab writes it the same either way.\n\nTwo strings hammered or pulled "
                + "together work like that too. Heard as one, tap where the first string started, then "
                + "choose Another string too? and tap where the second did.\n\nA bend works the same way. "
                + "Tap once where the string was picked, and choose its size under Bend, with Pre-bend "
                + "on if the string was pushed before it was picked. Let straight back down, it's still "
                + "one note: turn on Release. Held, then let down as a note of its own, tap that too, "
                + "and choose Release under Into it on the second.",
              area: .tab),
        .init(question: "I tapped a bend and its release as two notes. What now?",
              answer: "Keep both, if you heard two. Give the first its bend, where the string was "
                + "picked. Then pick the second and choose Release under Into it: it goes where the "
                + "bend was, and the tab writes the two as one bend and release. If the string was "
                + "picked again while it was still bent, the second is a pre-bend instead: give it the "
                + "same bend with Pre-bend and Release on.\n\nIf it came straight back down and was "
                + "really one note, take the extra tap out: pick its chip, and under the strip choose "
                + "Take note … out. Then turn on Release under Bend on the note before.",
              area: .tab),
        .init(question: "What do the letters in the tab mean?",
              answer: "Numbers are frets, and 0 is an open string. The marks around them say how a note "
                + "is played:\n\n"
                + "h · hammer-on: 5h7\n"
                + "p · pull-off: 7p5\n"
                + "/ · slide up: 5/7, /7 slid in from below, or 7/ slid off up the neck\n"
                + "\\ · slide down: 7\\5, \\5 slid in from above, or 7\\ slid off down the neck\n"
                + "b · bend: 5b7 is fret 5 bent up to fret 7's pitch, a whole step\n"
                + "b¼ · quarter bend, a small curl that stops short of the next fret: 5b¼\n"
                + "r · release, back down to the fret: 5b7r5\n"
                + "pb · pre-bend, bent before it's picked: 5pb7, or 5pb7r5 let down\n"
                + "~ · vibrato: 7~\n"
                + "x · muted note, struck with no pitch\n\n"
                + "After b, the number is the pitch the bend reaches, not a fret you press.",
              area: .tab),

        // MARK: Your plan (ADR 0256; the free line as ADR 0263 moved it, with the quizzes as ADR 0378 D9
        // has them and the presets as ADR 0415 D1 does). No price is written here: the prices are the
        // storefront's, and the wall and Settings ▸ Your plan state them in the player's own currency.
        .init(question: "What's free, and what is the plan for?",
              answer: "Your songs are free for good: import them, play them, slow them down, and keep "
                + "your loops and markers. So are the Metronome with its grooves, chords and drone, your "
                + "Journal and Practice log, everything in the Toolkit (My chords, My progressions, My "
                + "tabs, the Tuner, the Glossary and this help) and the Name the note puzzle. You can also "
                + "read and keep any routine or exercise you’re sent, and play any Metronome preset. "
                + "The plan is for practising: "
                + "drills, routines, Today's session, the loop trainer, Active listening, Improvise, "
                + "Watch it on the neck and the other fifteen puzzles. It also saves and sends Metronome "
                + "presets, and brings the moon themes: Blood Moon is free, and the other seven come with the plan. "
                + "Pay monthly, or pay once. The monthly starts with a free trial if you haven't had one, "
                + "and the plan's screen says how long it lasts.",
              area: .plan),
        // ADR 0274: the price is a lock, not a freeze. ADR 0320: the answer names no founding price,
        // so it holds on both sides of the founding window, for a reader who has the plan and one who
        // hasn't. Apple's grace after a lapse is Apple's figure, so it stays "a while" (ADR 0145 D6).
        .init(question: "Will the price go up?",
              answer: "Not once you have the plan. The price you join at is yours for as long as you "
                + "keep it: a monthly plan renews at that price, and Pay once is never charged again. "
                + "The price for new players can change; yours doesn't. If you stop the monthly, Apple "
                + "holds your price for a while in case you come back; after that, you'd join at the "
                + "price of the day. Nothing you can do today will ever move behind a higher one. There "
                + "is one plan, and new features join it.",
              area: .plan),
        .init(question: "What happens if I stop paying?",
              answer: "Nothing you made is deleted. Your songs, loops and markers, your Journal, the "
                + "Metronome, the Toolkit and Name the note stay open, and the practice screens and the other puzzles "
                + "wait behind the plan, just as you left them. Routines and exercises you were sent "
                + "still open to read, and Metronome presets you saved still load. "
                + "Settings ▸ Your data can always export everything, plan or not.",
              area: .plan),
        .init(question: "I paid once, but my monthly plan is still renewing",
              answer: "Paying once doesn't cancel a subscription, and Red Moon can't cancel one for you. "
                + "Settings ▸ Cancel your monthly plan opens your Apple Account's subscriptions, where "
                + "you can turn it off. Settings ▸ Your plan can also ask Apple for a refund of the "
                + "month that overlapped. Apple decides refunds.",
              area: .plan),

        // MARK: Your data
        .init(question: "Where is my practice data stored?",
              answer: "On this device. Your loops, markers, exercises, routines, notes and recordings "
                + "live in the app itself — there's no account to make and nothing to sign into. "
                + "There is no cross-device sync today: install Red Moon on a second device and it "
                + "starts empty. A device backup includes the app's data, and any audio you keep in "
                + "iCloud Drive is stored by iCloud Drive as it always was.",
              area: .privacy),
        // ADR 0413 D4. It is about the two devices by name, which is what somebody with both searches for.
        // swiftlint:disable:next phone_in_user_copy
        .init(question: "Can I use Red Moon on my iPhone and my iPad?",
              answer: "Yes, as two separate studios: what you do on one doesn't reach the other, and each keeps "
                + "its own Journal, minutes and week. To take what you have across, open Settings ▸ Your data on "
                + "the first, prepare a copy and send it over, with AirDrop say. On the second, Settings ▸ Your "
                + "data ▸ Restore from a copy adds everything but your songs' audio, so open each song there and "
                + "choose Find the file. Do it again whenever you like: it adds what's missing and changes nothing "
                + "that's already there. The plan covers both, since it belongs to your Apple Account.",
              area: .privacy),
        .init(question: "Does Red Moon listen to or send my playing?",
              answer: "The microphone is used in exactly two places: the tuner, which listens to a "
                + "string while you're on that screen, and a recording you start yourself. Neither "
                + "sends anything anywhere — your audio never leaves this device, and neither do your "
                + "notes, song names or artist name, unless you send a file or a link yourself from the share "
                + "sheet. The app doesn't count or report what you do in it, either. Apple gives "
                + "developers anonymous totals, such as how often an app is opened and how often it "
                + "crashes, but only from people who turned on Share With App Developers in "
                + "their device's Settings ▸ Privacy & Security ▸ Analytics & Improvements.",
              area: .privacy)
    ]

    /// The catalog filtered by a search query, preserving catalog order. Empty query ⇒ the full list.
    static func matching(_ query: String) -> [FAQEntry] {
        all.filter { $0.matches(query) }
    }
}
