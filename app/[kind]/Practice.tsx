'use client'

import { useEffect, useState } from 'react'
import { GetRedMoon } from '../_components/brand'
import { didNotOpen, inTheApp } from '../_practice/address.mjs'
import { describe } from '../_practice/describe.mjs'
import { WORDS, readLink } from '../_practice/link.mjs'
import { ChordShape } from './ChordShape'

type Read = ReturnType<typeof describe>
type Failure = 'nothing' | 'cut' | 'newer' | 'browser' | 'unknown' | 'offline'
type Page = Extract<Read, { page: unknown }>['page']
type At = { hostname: string; pathname: string; hash: string }

/** What to say when there's no practice to draw: a heading, then what to do about it. */
const SAID: Record<Failure, [string, string]> = {
  nothing: ['There’s nothing in this link', 'A practice travels in the last part of its address, and this one has none. Ask for the link again, or tap it in the message it came in.'],
  cut: ['Part of this link is missing', 'It may have been cut on the way. Ask them to send it again.'],
  newer: ['This link is newer than this page', 'It was made by a newer version of Red Moon. Update the app and open the link there.'],
  unknown: ['Open this one in Red Moon', 'It holds something this page can’t show yet.'],
  browser: ['This browser can’t show it', 'The link is fine. Open it in Red Moon, or in an up-to-date browser.'],
  offline: ['The page didn’t finish loading', 'Check your connection, then load it again. The link is fine.'],
}

/** The two that Red Moon couldn't open either, so they offer no way to try. */
const EMPTY: Failure[] = ['nothing', 'cut']

/** Reads the address on the visitor's own device and draws what's in it. Nothing here sends any of it anywhere. */
export default function Practice({ kind }: { kind: string }) {
  const [read, setRead] = useState<({ page: Page } | { failure: Failure }) & { at: At }>()

  useEffect(() => {
    let current = true
    const look = async () => {
      const { hostname, pathname, hash } = window.location
      const found = await practice(hash)
      if (current) setRead({ ...found, at: { hostname, pathname, hash } })
    }
    void look()
    window.addEventListener('hashchange', look)
    return () => {
      current = false
      window.removeEventListener('hashchange', look)
    }
  }, [])

  if (!read) {
    return (
      <div className="rm-link-inner">
        <p className="rm-kicker">{kind}</p>
        <h1>Opening the link</h1>
        <noscript>
          <p className="rm-link-line">Turn on JavaScript to see what’s in it here, or open the link in Red Moon.</p>
        </noscript>
      </div>
    )
  }
  if ('failure' in read) {
    const [title, line] = SAID[read.failure]
    return (
      <div className="rm-link-inner">
        <p className="rm-kicker">{kind}</p>
        <h1>{title}</h1>
        <p className="rm-link-line">{line}</p>
        <Ways at={EMPTY.includes(read.failure) ? undefined : read.at} />
      </div>
    )
  }
  return <Drawn page={read.page} at={read.at} />
}

async function practice(hash: string): Promise<{ page: Page } | { failure: Failure }> {
  let words: Uint8Array
  try {
    const answer = await fetch(WORDS)
    if (!answer.ok) return { failure: 'offline' }
    words = new Uint8Array(await answer.arrayBuffer())
  } catch {
    return { failure: 'offline' }
  }
  const held = await readLink(hash, words)
  if ('failure' in held) return held
  try {
    return describe(held.practice)
  } catch {
    return { failure: 'cut' }
  }
}

function Drawn({ page, at }: { page: Page; at: At }) {
  return (
    <article className="rm-link-inner">
      <p className="rm-kicker">{page.label}</p>
      <h1>{page.title}</h1>
      {page.line && <p className="rm-link-line">{page.line}</p>}

      {page.shapes.length > 0 && (
        <ul className={page.shapes.length === 1 ? 'rm-shapes one' : 'rm-shapes'}>
          {page.shapes.map((shape, index) => (
            <li key={index}>
              <ChordShape name={shape.name} frets={shape.frets} />
            </li>
          ))}
        </ul>
      )}
      {page.chords.length > 0 && (
        <ol className="rm-chords">
          {page.chords.map((chord, index) => (
            <li key={index}>
              {chord.name}
              {chord.bars > 1 && <span> {chord.bars} bars</span>}
            </li>
          ))}
        </ol>
      )}
      {page.lists.map((list, index) => (
        <section key={index} className="rm-rows">
          {list.heading && <h2>{list.heading}</h2>}
          <ol className={list.numbered ? 'numbered' : undefined}>
            {list.rows.map((row, place) => (
              <li key={place}>
                <span className="name">{row.title}</span>
                {row.detail && <span className="detail">{row.detail}</span>}
              </li>
            ))}
          </ol>
          {list.more > 0 && <p className="more">And {list.more} more.</p>}
        </section>
      ))}

      {page.notes.length > 0 && (
        <section className="rm-link-notes">
          <h2>Their notes</h2>
          {page.notes.map((note, index) => (
            <p key={index}>{note}</p>
          ))}
        </section>
      )}
      {page.foot && <p className="rm-link-foot">{page.foot}</p>}

      <Ways at={at} />
      <p className="rm-link-foot">
        The {page.inside} {page.kind === 'song' ? 'are' : 'is'} inside the link. Your browser drew this page from it, and none
        of it was sent to us.
      </p>
    </article>
  )
}

/** The two ways on: get the app, or open this in it (`_practice/address.mjs` says how that works). `at` is where the page
 *  is, or nothing when there's no practice here to open. */
function Ways({ at }: { at?: At }) {
  return (
    <div className="rm-link-ways">
      {at && didNotOpen(at) && (
        <p>
          <strong>Red Moon didn’t open.</strong> It’s for iPhone and iPad, and it may not be on yours yet.
        </p>
      )}
      <div className="rm-link-buttons">
        <GetRedMoon />
        {at && (
          <a href={inTheApp(at)} className="rm-link-open">
            Open in Red Moon
          </a>
        )}
      </div>
      {at && (
        <p>
          <strong>Getting it now?</strong> Come back to this page once it’s on your iPhone or iPad, and tap Open in Red
          Moon.
        </p>
      )}
    </div>
  )
}
