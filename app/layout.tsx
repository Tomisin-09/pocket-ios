import type { Metadata } from 'next'
import localFont from 'next/font/local'
import { MoonProvider } from './_components/moon'
import './globals.css'

// The three faces the pages used when they shared a deployment with Deco Operations' site, kept as
// they were so nothing re-renders. Futura itself is a system font on Apple devices (see
// `--font-futura`); Jost is its web fallback. Cormorant and DM Sans are still reached by a few shared
// prose rules that `.rm-page` doesn't re-point (`.privacy-table th`, for one).
//
// They are files in this repo, not `next/font/google`, which downloads them from Google on every build:
// one failed download stopped a merge from going live (2026-12-23). Each file is Google's own for the
// Latin alphabet, the only part the pages take from it, and holds every weight. Its licence is beside it.
const cormorant = localFont({
  src: [
    { path: './_fonts/cormorant-garamond-latin.woff2', weight: '300 600', style: 'normal' },
    { path: './_fonts/cormorant-garamond-latin-italic.woff2', weight: '300 600', style: 'italic' },
  ],
  adjustFontFallback: 'Times New Roman',
  variable: '--font-cormorant',
})

const dmSans = localFont({
  src: './_fonts/dm-sans-latin.woff2',
  weight: '300 500',
  variable: '--font-dm-sans',
})

// Futura clone, used as the web fallback for the brand type. Italic for the landing headline and the
// story lyric.
const jost = localFont({
  src: [
    { path: './_fonts/jost-latin.woff2', weight: '300 700', style: 'normal' },
    { path: './_fonts/jost-latin-italic.woff2', weight: '300 700', style: 'italic' },
  ],
  variable: '--font-jost',
})

// Link previews, og:image and canonical URLs resolve against the site's own domain. A page that sets
// none of its own (a 404) gets Red Moon's name, not another company's.
export const metadata: Metadata = {
  metadataBase: new URL('https://www.redmoonpracticestudio.co.uk'),
  title: 'Red Moon Practice Studio',
  description: 'Red Moon is a practice studio for guitar and bass players, for iPhone.',
}

// The moon picked on the landing page lives here, so it's still there when a visitor comes back to
// the landing page from another page, until a reload (`_components/moon.tsx`).
export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${cormorant.variable} ${dmSans.variable} ${jost.variable}`}>
      <body>
        <MoonProvider>{children}</MoonProvider>
      </body>
    </html>
  )
}
