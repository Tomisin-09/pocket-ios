/** A chord box: strings down the page, thickest on the left, a dot where each finger goes, a cross over a string that
 *  isn't played and a ring over an open one. */
export function ChordShape({ name, frets }: { name: string; frets: (number | null)[] }) {
  const pressed = frets.filter((fret): fret is number => fret !== null && fret > 0)
  const highest = Math.max(0, ...pressed)
  const lowest = pressed.length > 0 ? Math.min(...pressed) : 1
  // Up at the nut when it fits there, otherwise from its own lowest fret, which is written beside it.
  const first = highest <= 4 ? 1 : lowest
  const rows = Math.max(4, highest - first + 1)
  const gap = 20, left = 22, top = 26
  const width = left * 2 + gap * (frets.length - 1), height = top + rows * gap + 8
  const across = (string: number) => left + string * gap

  return (
    <figure className="rm-shape">
      <svg viewBox={`0 0 ${width} ${height}`} role="img" aria-label={`${name || 'The chord'}: ${spoken(frets)}`}>
        <path
          className="lines"
          d={[
            ...frets.map((_, string) => `M${across(string)} ${top}V${top + rows * gap}`),
            ...Array.from({ length: rows + 1 }, (_, row) => `M${left} ${top + row * gap}H${across(frets.length - 1)}`),
          ].join('')}
        />
        {first === 1 ? (
          <path className="nut" d={`M${left - 1} ${top}H${across(frets.length - 1) + 1}`} />
        ) : (
          <text className="fret" x={left - 8} y={top + gap / 2 + 4} textAnchor="end">
            {first}
          </text>
        )}
        {frets.map((fret, string) =>
          fret === null ? (
            <path key={string} className="unplayed" d={`M${across(string) - 4} 10l8 8m0 -8l-8 8`} />
          ) : fret === 0 ? (
            <circle key={string} className="open" cx={across(string)} cy={14} r={4.5} />
          ) : (
            <circle key={string} className="finger" cx={across(string)} cy={top + (fret - first + 0.5) * gap} r={7.5} />
          ),
        )}
      </svg>
      {name && <figcaption>{name}</figcaption>}
    </figure>
  )
}

/** *thickest string first, not played, 3, 2, open, 3, 3*. */
const spoken = (frets: (number | null)[]) =>
  `thickest string first, ${frets.map((fret) => (fret === null ? 'not played' : fret === 0 ? 'open' : fret)).join(', ')}`
