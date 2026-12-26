import type { Metadata } from 'next'
import { RedMoonFooter, RedMoonNav } from '../_components/brand'
import Practice from './Practice'

// Where a practice link opens for somebody without Red Moon (ADR 0392 on `main`). There's one address for each kind, so
// the card a chat app draws can say what the link is: it asks for the page without the part after the `#`, and has
// nothing else to go on.
const KINDS: Record<string, { title: string; what: string }> = {
  r: { title: 'A practice routine', what: 'the routine' },
  e: { title: 'An exercise', what: 'the exercise' },
  s: { title: 'Loops and markers for a song', what: 'the loops and markers' },
  c: { title: 'A chord', what: 'the chord' },
  p: { title: 'A chord progression', what: 'the progression' },
  t: { title: 'A tab', what: 'the tab' },
  m: { title: 'A metronome preset', what: 'the preset' },
}

export const dynamicParams = false
export const generateStaticParams = () => Object.keys(KINDS).map((kind) => ({ kind }))

// No `canonical` and no `og:url`, unlike every other page: an app that swaps a link for its canonical address would drop
// everything after the `#`, and the practice with it.
export async function generateMetadata({ params }: { params: Promise<{ kind: string }> }): Promise<Metadata> {
  const { title, what } = KINDS[(await params).kind]
  const description = `Open the link to see what’s in it. Nothing was uploaded: ${what} travels inside the link itself.`
  return {
    title: `${title} for Red Moon`,
    description,
    robots: { index: false, follow: false },
    openGraph: { title: `${title} for Red Moon`, description, siteName: 'Red Moon Practice Studio', type: 'website' },
  }
}

export default async function PracticeLinkPage({ params }: { params: Promise<{ kind: string }> }) {
  return (
    <div className="rm-page rm-dark">
      <RedMoonNav to="a" />
      <main className="rm-link">
        <Practice kind={KINDS[(await params).kind].title} />
      </main>
      <RedMoonFooter to="a" />
    </div>
  )
}
