import type { Metadata } from 'next'
import type { StaticImageData } from 'next/image'
import Link from 'next/link'
import Reveal from './_components/Reveal'
import ShotRail from './_components/ShotRail'
import MoonPicker, { type Moon } from './_components/MoonPicker'
import { Pad, Phone, RedMoonFooter, RedMoonNav, StoreButton } from './_components/brand'
import { HOMES, SHOTS } from './_media/shots'
import iconBlood from './_media/moons/icon-blood.png'
import iconBlue from './_media/moons/icon-blue.png'
import iconJade from './_media/moons/icon-jade.png'
import iconCorn from './_media/moons/icon-corn.png'
import iconSilver from './_media/moons/icon-silver.png'
import iconPink from './_media/moons/icon-pink.png'
import iconHarvest from './_media/moons/icon-harvest.png'
import iconCold from './_media/moons/icon-cold.png'

export const metadata: Metadata = {
  alternates: { canonical: '/' },
  title: 'Red Moon Practice Studio — Give your practice a home',
  description:
    'Red Moon is a practice studio for guitar and bass players who learn from everywhere. Loop and slow down songs you own, drill against a click, run routines, and keep everything you do, so your practice adds up instead of starting over. For iPhone and iPad.',
}

// Show, don't tell: each idea is one screen and one line. The kickers and headlines are the App Store frames' own, as
// Tomisin chose them for 1.7 on 2027-01-02 (the listing's `frames.json`), so the site and the listing say the same thing.
// The take and the sources have left the App Store's ten and stay here, in the rail, with the words they had there. The
// iPad section's words are the site's, from the listing's *On iPhone and iPad*.
//
// Every screen is in Blood Moon, shot for 1.7 (`_media/shots.ts`). The other seven moons are in *Pick your moon* and nowhere
// else.
type Shot = { kicker: string; title: string; shot: StaticImageData; alt: string }

const CHAPTERS: Array<Shot & { line: string }> = [
  {
    kicker: 'Work it out',
    title: 'Loop the bar you can’t play. Slow it down.',
    line: 'Bring in songs you own. Slow them down and the pitch stays true.',
    shot: SHOTS['song-player'],
    alt: 'The song player looping four bars at 0.75× speed, with two saved loops under the waveform.',
  },
  {
    kicker: 'Build it up',
    title: 'Drums and chords behind your drills.',
    line: 'Every drill runs against a click. Add a groove and your own chords, and let the tempo climb.',
    shot: SHOTS.drill,
    alt: 'An A minor 7 arpeggio drill running at 68 BPM, warming up toward 87. D minor is playing, A minor is next, and the note to play is lit on the neck.',
  },
  {
    kicker: 'Run it',
    title: 'Line up the hard parts. Press play.',
    line: 'Chain loops, songs, drills and rests into a routine.',
    shot: SHOTS.routine,
    alt: 'A routine called Open mic, Friday: two drills, a rest and two loops, above a Start button.',
  },
  {
    kicker: 'Keep it',
    title: 'Pick up where you left off.',
    line: 'Your notes and takes go in the Journal, so your practice adds up instead of starting over.',
    shot: SHOTS.journal,
    alt: 'The Journal, newest first: a breakthrough, a take and a struggle, each against the loop it’s about, then a goal for a picking exercise.',
  },
  // On the plan, like every puzzle but Name the note. *One plan* below says so.
  {
    kicker: 'Learn the neck',
    title: 'See the chords inside the scale.',
    line: 'Sixteen puzzles on notes, intervals, scales and chords. They check what you know, never how you play.',
    shot: SHOTS.puzzle,
    alt: 'A puzzle in G major that asks which chord is ringed on the neck, answered right: it’s the ii, A minor.',
  },
]

const MORE: Shot[] = [
  {
    kicker: 'Run it',
    title: 'Today’s session, shaped by your goals.',
    shot: SHOTS.today,
    alt: 'The Practice screen: Start today’s session, then routines, exercises and loops.',
  },
  {
    kicker: 'Build it up',
    title: 'Put a groove under your practice.',
    shot: SHOTS.groove,
    alt: 'The Groove page: Rock at 100 BPM with its hi-hat, snare and kick drawn out, above tiles for Funk, R&B, Bossa nova and more.',
  },
  {
    kicker: 'Keep it',
    title: 'Record a take. Note what you heard.',
    shot: SHOTS.take,
    alt: 'A recorded take of a verse riff, with a note and two comments pinned to moments in it.',
  },
  {
    kicker: 'Work it out',
    title: 'Name the notes by ear. See them on the neck.',
    shot: SHOTS['by-ear'],
    alt: 'A verse riff’s eight notes, the first five named and shown on a guitar fretboard.',
  },
  {
    kicker: 'Your sources',
    title: 'Keep the lesson beside the part it’s for.',
    shot: SHOTS.sources,
    alt: 'A part’s references: a lesson link, a tab page and a photo of the pattern written out.',
  },
  {
    kicker: 'Keep it',
    title: 'See the days you played. Never a score.',
    shot: SHOTS.log,
    alt: 'The practice log: 70 minutes over 5 days in one week, by kind, and a month of practised days.',
  },
]

// The app's eight moons, in the order its Theme screen lists them (pocket-ios `MoonTheme`). Each has Home on an iPhone,
// which is the hero's own in that moon, and on an iPad (`HOMES`); each icon is the app's own tile (`IconTile*`).
const MOONS: Moon[] = [
  { id: 'blood', name: 'Blood', ...HOMES.blood, icon: iconBlood },
  { id: 'blue', name: 'Blue', ...HOMES.blue, icon: iconBlue },
  { id: 'jade', name: 'Jade', ...HOMES.jade, icon: iconJade },
  { id: 'corn', name: 'Corn', ...HOMES.corn, icon: iconCorn },
  { id: 'silver', name: 'Silver', ...HOMES.silver, icon: iconSilver },
  { id: 'pink', name: 'Pink', ...HOMES.pink, icon: iconPink },
  { id: 'harvest', name: 'Harvest', ...HOMES.harvest, icon: iconHarvest },
  { id: 'cold', name: 'Cold', ...HOMES.cold, icon: iconCold },
]

export default function RedMoonPage() {
  return (
    <div className="rm-page rm-dark rm-land">
      <Reveal />
      {/* The scroll-in starts hidden and needs script to show; without script, show it all, prices
          included. */}
      <noscript>
        <style>{'.reveal{opacity:1!important;transform:none!important}'}</style>
      </noscript>
      <RedMoonNav onLanding />

      <main>
        <section className="rm-hero">
          <p className="rm-kicker rm-hero-kicker">Red Moon Practice Studio</p>
          <h1>Give your practice a home.</h1>
          <p className="rm-hero-sub">
            A practice studio for guitar and bass players who learn from everywhere.
          </p>
          <div className="rm-hero-actions">
            <StoreButton />
            <p className="rm-hero-meta">
              iPhone and iPad<span className="rm-hero-break"> · </span>
              <span className="rm-nowrap">Guitar and bass · No account</span>
            </p>
          </div>
          <div className="rm-hero-stage">
            <Phone
              src={SHOTS.home}
              alt="Red Moon’s home screen: Start today’s session, the song you last practised, and this week’s minutes and days."
              sizes="(max-width: 600px) 78vw, 400px"
              eager
            />
          </div>
        </section>

        <div className="rm-chapters">
          {CHAPTERS.map((c) => (
            <section className="rm-chapter" key={c.kicker}>
              <div className="rm-chapter-text reveal">
                <p className="rm-kicker">{c.kicker}</p>
                <h2>{c.title}</h2>
                <p className="rm-chapter-line">{c.line}</p>
              </div>
              <div className="rm-chapter-media reveal">
                <Phone src={c.shot} alt={c.alt} sizes="(max-width: 600px) 92vw, (max-width: 820px) 320px, 340px" />
              </div>
            </section>
          ))}
        </div>

        {/* On its side, because that's where the two columns are: upright, a smaller iPad shows the iPhone's one. */}
        <section className="rm-ipad" aria-labelledby="rm-ipad-title">
          <div className="rm-ipad-text reveal">
            <p className="rm-kicker">iPhone and iPad</p>
            <h2 id="rm-ipad-title">On an iPad, it’s all side by side.</h2>
            <p className="rm-chapter-line">
              In landscape, your loops and tab sit beside the song, and your notes and takes beside the exercise. One
              plan covers iPhone and iPad.
            </p>
          </div>
          <div className="rm-ipad-media reveal">
            <Pad
              src={SHOTS['ipad-song-player']}
              alt="The song player on an iPad: a loop going round at 0.75× speed in the waveform, with the song’s loops and tab beside it, and its markers and snags below."
              sizes="(max-width: 1080px) 96vw, 1000px"
            />
          </div>
        </section>

        <section className="rm-more" aria-labelledby="rm-more-title">
          <ShotRail
            label="More screens from Red Moon"
            heading={<h2 id="rm-more-title">More in the studio.</h2>}
          >
            {MORE.map((s) => (
              <li className="rm-rail-item" key={s.title}>
                <figure>
                  <Phone src={s.shot} alt={s.alt} sizes="(max-width: 600px) 64vw, 270px" />
                  <figcaption>
                    <span className="rm-kicker">{s.kicker}</span>
                    {s.title}
                  </figcaption>
                </figure>
              </li>
            ))}
          </ShotRail>
        </section>

        <MoonPicker moons={MOONS}>
          <p className="rm-kicker">Make it yours</p>
          <h2 id="rm-moons-title">Pick your moon.</h2>
          <p className="rm-chapter-line">
            Eight moons, each in light and dark, on iPhone and iPad. Red Moon wears the one you pick, and its icon can
            follow.
          </p>
        </MoonPicker>

        <section className="rm-promises" aria-label="Yours, and only yours">
          <div className="rm-promise reveal">
            <h3>No account.</h3>
            <p>
              Nothing to sign up for, and no <span className="rm-nowrap">third-party</span> trackers.
            </p>
          </div>
          <div className="rm-promise reveal">
            <h3>Your playing never reaches&nbsp;us.</h3>
            <p>
              Your songs, loops, recordings and journal stay on your device unless you send a file of
              them yourself. <Link href="/privacy">Read the privacy policy</Link>
            </p>
          </div>
          <div className="rm-promise reveal">
            <h3>Never a score.</h3>
            <p>The practice log shows the days and minutes you played. It never scores them.</p>
          </div>
        </section>

        <section className="rm-quote">
          <figure className="reveal">
            <blockquote>
              You break it down to its smallest particle, then rebuild it — and nobody, not even
              yourself, will notice it came from anywhere.
            </blockquote>
            <figcaption>John Mayer</figcaption>
          </figure>
          <Link href="/story" className="rm-textlink reveal">
            Read the liner notes
          </Link>
        </section>

        <section className="rm-plan" id="get" aria-labelledby="rm-plan-title">
          <div className="rm-plan-card reveal">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src="/redmoon/logo.svg" className="rm-plan-logo" alt="Red Moon" width={180} height={158} />
            <h2 id="rm-plan-title">One plan</h2>

            <div className="rm-plan-split">
              <div>
                <h3>Free for good</h3>
                <p>
                  Your songs and loops, the Metronome, the Journal, everything in the Toolkit, and the puzzle Name the
                  note.
                </p>
              </div>
              <div>
                <h3>The plan</h3>
                <p>
                  For practising: drills, routines, Today’s session, the loop trainer and the other fifteen puzzles. It
                  also saves Metronome presets, and brings the other seven moons.
                </p>
              </div>
            </div>

            <p className="rm-price">£0.99 a month, or £4.99 once.</p>
            <p className="rm-price-promise">
              That’s the founding price, and it’s yours for as long as you keep the plan. Nothing you can
              do today will ever move behind a higher one.
            </p>
            <div className="rm-plan-cta">
              <StoreButton />
            </div>
            <p className="rm-price-note">
              The founding price is for Red Moon’s first 30 days on sale. After that, it’s £2.99 a month,
              or £14.99 once. The monthly starts with a free week if you haven’t had one. Prices are for the
              UK; the App Store shows yours in your own currency.
            </p>
          </div>
        </section>
      </main>

      <RedMoonFooter />
    </div>
  )
}
