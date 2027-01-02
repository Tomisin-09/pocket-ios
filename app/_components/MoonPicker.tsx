'use client'

import Image, { type StaticImageData } from 'next/image'
import { useRef, useState, type KeyboardEvent, type ReactNode } from 'react'

export type Moon = {
  /** `MoonTheme`'s raw value in the app: `blood`, `jade`, … It names the art in /redmoon/moons/. */
  id: string
  /** The short name under its swatch. The full name is "<name> Moon". */
  name: string
  /** Home in this moon, on each device. */
  iphone: StaticImageData
  ipad: StaticImageData
  icon: StaticImageData
}

/** The app as it first opens, and the site everywhere outside this section. */
const BLOOD = 'blood'

/** The crescent in a moon. Blood Moon's is the site's own file, which is the app's byte for byte; the other seven are
 *  the app's recoloured copies (`derive-brand-svgs.py --themes`). */
const mark = (moon: string) => (moon === BLOOD ? '/redmoon/mark.svg' : `/redmoon/moons/mark-${moon}.svg`)

/**
 * The app's eight moon themes (pocket-ios ADRs 0311, 0312, 0314), tried in one section of the page. Picking one swaps
 * its iPad and its iPhone to Home in that moon and the icon between them, and the section's own accents follow
 * (`data-moon`, globals.css). The two change together here because one tap shows both, not because the app does it: each
 * device keeps its own moon, so the words never say that one follows the other.
 *
 * The rest of the page stays Blood Moon, so every other screen is shot once and not eight times (Tomisin, 2026-12-25;
 * from 2026-11-25 until then the whole page followed the pick). Nothing is stored: a reload is Blood Moon again, like a
 * fresh install.
 */
export default function MoonPicker({ moons, children }: { moons: Moon[]; children: ReactNode }) {
  const [current, setCurrent] = useState(0)
  const swatches = useRef<Array<HTMLButtonElement | null>>([])

  // A radio group: one tab stop, and the arrow keys move the choice, as they do in any set of radios.
  const onKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key]
    let next: number | undefined
    if (step !== undefined) next = (current + step + moons.length) % moons.length
    else if (event.key === 'Home') next = 0
    else if (event.key === 'End') next = moons.length - 1
    if (next === undefined) return
    event.preventDefault()
    setCurrent(next)
    swatches.current[next]?.focus()
  }

  return (
    <section
      className="rm-moons"
      aria-labelledby="rm-moons-title"
      data-moon={moons[current].id === BLOOD ? undefined : moons[current].id}
    >
      <div className="rm-moons-text reveal">
        {children}
        <div className="rm-moons-swatches" role="radiogroup" aria-label="Moons" onKeyDown={onKeyDown}>
          {moons.map((m, i) => (
            <button
              key={m.id}
              ref={(el) => {
                swatches.current[i] = el
              }}
              type="button"
              role="radio"
              aria-checked={i === current}
              aria-label={`${m.name} Moon`}
              tabIndex={i === current ? 0 : -1}
              className="rm-moon-swatch"
              onClick={() => setCurrent(i)}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={mark(m.id)} alt="" width={22} height={32} />
              <span aria-hidden="true">{m.name}</span>
            </button>
          ))}
        </div>
      </div>

      <div className="rm-moons-media reveal">
        <div className="rm-moons-ipad">
          <div className="rm-pad">
            <div className="rm-pad-body">
              <div className="rm-moons-stack">
                {moons.map((m, i) => (
                  <Image
                    key={m.id}
                    src={m.ipad}
                    alt={`Red Moon’s home screen on an iPad, in ${m.name} Moon.`}
                    aria-hidden={i !== current}
                    data-on={i === current ? '' : undefined}
                    sizes="(max-width: 900px) 84vw, 760px"
                  />
                ))}
              </div>
            </div>
          </div>
        </div>
        <div className="rm-moons-icon" aria-hidden="true">
          {moons.map((m, i) => (
            <Image key={m.id} src={m.icon} alt="" data-on={i === current ? '' : undefined} sizes="88px" />
          ))}
        </div>
        <div className="rm-moons-iphone">
          <div className="rm-phone">
            <div className="rm-phone-body">
              <div className="rm-moons-stack">
                {moons.map((m, i) => (
                  <Image
                    key={m.id}
                    src={m.iphone}
                    alt={`The same screen on an iPhone, in ${m.name} Moon.`}
                    aria-hidden={i !== current}
                    data-on={i === current ? '' : undefined}
                    sizes="(max-width: 900px) 26vw, 220px"
                  />
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>
      <p className="rm-moons-note">Blood Moon is free. The other seven come with the plan.</p>
    </section>
  )
}
