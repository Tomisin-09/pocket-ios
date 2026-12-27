// What the page says about a practice. Everything in one was written by a stranger: each value is checked before it's used,
// the words are cut to length, and they're only ever drawn as text. Nothing is worked out that the app would work out
// differently: a tempo here is the one a drill starts from, not the one it climbs to.

import { SUFFIXES, chordName, isMinor, keyName, writtenChord } from './chords.mjs'

/** The version of the format this page knows (`SharedPractice.currentSchemaVersion` in the app). */
const VERSION = 1
const MOST_ROWS = 60
const MOST_SHAPES = 12

/**
 * @typedef {{ title: string, detail?: string }} Row
 * @typedef {{ heading?: string, rows: Row[], more: number, numbered: boolean }} List
 * @typedef {{ name: string, frets: (number | null)[] }} Shape  Thickest string first.
 * @typedef {{ kind: string, label: string, title: string, line: string, lists: List[], shapes: Shape[],
 *   chords: { name: string, bars: number }[], notes: string[], foot: string, inside: string }} Page
 */

// --- Reading a stranger's values ---------------------------------------------

/** @returns {Record<string, unknown>} */
const record = (/** @type {unknown} */ value) =>
  value !== null && typeof value === 'object' && !Array.isArray(value) ? /** @type {Record<string, unknown>} */ (value) : {}
/** @returns {Record<string, unknown>[]} */
const records = (/** @type {unknown} */ value) => (Array.isArray(value) ? value.map(record) : [])

/** A word the app wrote, to be looked up and never shown. */
const word = (/** @type {unknown} */ value) => (typeof value === 'string' ? value : '')
/** Control characters go, and the ones that reorder the text around them. */
const plain = (/** @type {unknown} */ value) =>
  typeof value === 'string' ? value.replace(/(?![\n\t])\p{Cc}|[\u202A-\u202E\u2066-\u2069]/gu, '') : ''
const cut = (/** @type {string} */ text, /** @type {number} */ longest) => {
  const letters = [...text]
  return letters.length <= longest ? text : `${letters.slice(0, longest - 1).join('')}…`
}
/** One line of text. */
const line = (/** @type {unknown} */ value, longest = 120) => cut(plain(value).replace(/\s+/g, ' ').trim(), longest)

/** @returns {number | undefined} */
const number = (/** @type {unknown} */ value, /** @type {number} */ low, /** @type {number} */ high) =>
  typeof value === 'number' && Number.isFinite(value) && value >= low && value <= high ? value : undefined
const whole = (/** @type {unknown} */ value, /** @type {number} */ low, /** @type {number} */ high) => {
  const read = number(value, low, high)
  return read !== undefined && Number.isInteger(read) ? read : undefined
}

/** Who sent it, or nothing: a name that reads as Red Moon's own is never shown, as in the app (ADR 0356). */
export function sender(/** @type {unknown} */ value) {
  const name = line(value, 60)
  const letters = name.normalize('NFKD').toLowerCase().replace(/[^\p{L}\p{N}]/gu, '')
  return letters.includes('redmoon') ? '' : name
}

// --- Small words -------------------------------------------------------------

const counted = (/** @type {number} */ count, /** @type {string} */ word) => `${count} ${word}${count === 1 ? '' : 's'}`
const joined = (/** @type {(string | undefined)[]} */ parts, by = ' · ') => parts.filter(Boolean).join(by)

/** *1:21*. */
export function clock(/** @type {number} */ seconds) {
  const all = Math.floor(seconds)
  return `${Math.floor(all / 60)}:${String(all % 60).padStart(2, '0')}`
}

/** @returns {List} */
const list = (/** @type {Row[]} */ rows, /** @type {string | undefined} */ heading = undefined, numbered = false) => ({
  heading, numbered, rows: rows.slice(0, MOST_ROWS), more: Math.max(0, rows.length - MOST_ROWS),
})

/** Up to eight paragraphs, 1,200 letters in all. */
const paragraphs = (/** @type {unknown} */ value) =>
  cut(plain(value).trim(), 1200).split(/\n\s*\n|\n/).map((each) => each.trim()).filter(Boolean).slice(0, 8)

// --- The parts of a practice --------------------------------------------------

/** What a drill starts from. One you play your own way, or a round of puzzles, has no tempo of its own. */
function tempo(/** @type {Record<string, unknown>} */ drill) {
  const tags = Array.isArray(drill.tags) ? drill.tags : []
  if (tags.includes('freeform') || tags.includes('quiz')) return undefined
  const bpm = whole(drill.currentTempo, 20, 400)
  return bpm === undefined ? undefined : `from ${bpm} BPM`
}

/** Each different chord a drill holds, in the order it's met. @returns {Shape[]} */
function shapes(/** @type {Record<string, unknown>} */ drill) {
  const content = record(drill.template)
  const changes = records(content.changes ?? record(content.chordProgression).changes)
  /** @type {Map<string, Shape>} */
  const met = new Map()
  for (const change of changes) {
    const made = shape(record(change.voicing))
    if (made && met.size < MOST_SHAPES) met.set(`${made.name} ${made.frets}`, made)
  }
  return [...met.values()]
}

/** A chord as it's stored, thinnest string first, turned round to be drawn. @returns {Shape | undefined} */
export function shape(/** @type {Record<string, unknown>} */ voicing) {
  if (!Array.isArray(voicing.frets) || voicing.frets.length < 4 || voicing.frets.length > 6) return undefined
  const frets = voicing.frets.map((fret) => (fret === null ? null : whole(fret, 0, 24)))
  if (frets.includes(undefined) || frets.every((fret) => fret === null)) return undefined
  return { name: line(voicing.name, 24), frets: /** @type {(number | null)[]} */ (frets).reverse() }
}

/** @typedef {{ title: string, artist: string, length: number, record: Record<string, unknown> }} Song */
/** @returns {Song} */
function song(/** @type {Record<string, unknown>} */ held) {
  return {
    title: line(held.title) || 'Untitled song', artist: line(held.artist), length: number(held.duration, 0, 86_400) ?? 0,
    record: held,
  }
}

/** *0:23–0:35*, where a loop starts and ends in its song. */
function span(/** @type {Record<string, unknown>} */ loop, /** @type {Song} */ on) {
  const start = number(loop.start, 0, 1), end = number(loop.end, 0, 1)
  if (start === undefined || end === undefined || end <= start || on.length <= 0) return undefined
  return `${clock(start * on.length)}–${clock(end * on.length)}`
}

/** Whose songs they are, and that the recordings are yours to bring. */
function recordings(/** @type {Song[]} */ songs, /** @type {string} */ what) {
  if (songs.length === 0) return ''
  const by = songs.length === 1 && songs[0].artist ? `${songs[0].title} is by ${songs[0].artist}. ` : ''
  const its = songs.length === 1 ? 'Its loops and markers come' : 'The songs’ loops and markers come'
  const bring = songs.length === 1 ? 'the recording doesn’t: you add your own copy.' : 'the recordings don’t: you add your own copies.'
  return `${by}${its} with the ${what}, and ${bring}`
}

// --- A page for each kind ----------------------------------------------------

/** @returns {Partial<Page>} */
function routine(/** @type {Record<string, unknown>} */ held) {
  const made = record(held.routine)
  const drills = new Map(records(held.exercises).map((drill) => [drill.uid, drill]))
  const songs = records(held.songs).map(song)
  const songsById = new Map(songs.map((each) => [each.record.sourceID, each]))
  const loops = new Map(songs.flatMap((on) => records(on.record.loops).map((loop) => [loop.uid, { loop, on }])))
  const left = new Map(records(held.placeholders).map((each) => [each.itemUID, line(each.label)]))

  const blocks = records(made.items).sort((one, other) => (number(one.order, 0, 1e6) ?? 0) - (number(other.order, 0, 1e6) ?? 0))
  const rows = blocks.map((block) => {
    if (block.kindRaw === 'rest') return { title: 'Rest', detail: 'Breather' }
    const times = whole(block.reps, 2, 99)
    const often = times ? `${times} times` : undefined
    const drill = drills.get(block.exerciseUID)
    if (drill) return { title: line(drill.name) || 'Untitled exercise', detail: joined([tempo(drill), often]) }
    const looped = loops.get(block.loopUID)
    if (looped) {
      const { loop, on } = looped
      return { title: line(loop.name) || 'Untitled loop', detail: joined([joined([on.title, span(loop, on)], ', '), often]) }
    }
    const played = songsById.get(block.songSourceID)
    if (played) return { title: played.title, detail: joined([played.artist || 'Play-along', often]) }
    return { title: left.get(block.uid) || line(block.orphanLabel) || 'A block', detail: 'stayed with the sender' }
  })
  const minutes = whole(held.minutes, 1, 1440)
  return {
    label: 'A practice routine', title: line(made.name) || 'Practice routine', inside: 'routine',
    line: `${joined([counted(rows.length, 'block'), minutes && `about ${counted(minutes, 'minute')}`], ', ')}.`,
    lists: [list(rows, undefined, true)], notes: paragraphs(made.notes), foot: recordings(songs, 'routine'),
  }
}

/** @returns {Partial<Page>} */
function exercise(/** @type {Record<string, unknown>} */ held) {
  const drill = records(held.exercises)[0]
  if (!drill) return {}
  const beats = whole(drill.beatsPerBar, 1, 32), note = whole(drill.noteValue, 1, 32)
  const starts = tempo(drill)
  const said = joined([starts && `Starts ${starts}`, starts && beats && note ? `${beats}/${note}` : undefined])
  return {
    label: 'An exercise', title: line(drill.name) || 'Practice exercise', inside: 'exercise',
    line: said, shapes: shapes(drill), notes: paragraphs(drill.notes),
  }
}

/** @returns {Partial<Page>} */
function songPage(/** @type {Record<string, unknown>} */ held) {
  const first = records(held.songs)[0]
  if (!first) return {}
  const on = song(first)
  const starts = (/** @type {Record<string, unknown>} */ loop) => number(loop.start, 0, 1) ?? 0
  const loops = records(first.loops).sort((one, other) => starts(one) - starts(other))
    .map((loop) => ({ title: line(loop.name) || 'Untitled loop', detail: span(loop, on) }))
  const at = (/** @type {Record<string, unknown>} */ marker) => number(marker.seconds, 0, 86_400) ?? 0
  const markers = records(first.markers).sort((one, other) => at(one) - at(other))
    .map((marker) => ({ title: line(marker.label) || 'Marker', detail: clock(at(marker)) }))
  return {
    label: 'Loops and markers', title: on.title, inside: 'loops and markers',
    line: joined([on.artist && `By ${on.artist}`, on.length > 0 ? clock(on.length) : undefined]),
    lists: [loops.length > 0 && list(loops, 'Loops'), markers.length > 0 && list(markers, 'Markers')].filter((each) => each !== false),
    foot: 'The recording doesn’t come with it: you add your own copy, and the loops and markers are already in place.',
  }
}

/** @returns {Partial<Page>} */
function chord(/** @type {Record<string, unknown>} */ held) {
  const saved = records(held.savedChords)[0]
  const made = saved && shape(record(saved.voicing))
  if (!made) return {}
  return {
    label: 'A chord', title: line(saved.name, 60) || made.name || 'Chord', inside: 'chord',
    line: made.frets.length === 4 ? 'For bass.' : '', shapes: [{ ...made, name: '' }],
  }
}

/** @returns {Partial<Page>} */
function progression(/** @type {Record<string, unknown>} */ held) {
  const saved = records(held.savedProgressions)[0]
  const payload = record(saved?.payload)
  const tonic = whole(payload.tonic, 0, 11)
  const steps = records(payload.steps).map((step) => ({
    semitones: whole(step.semitones, 0, 11), quality: word(step.quality), bars: whole(step.bars, 1, 64) ?? 1,
  }))
  // One this page can't name is never drawn as another: it says how many there are instead.
  const known = steps.every((step) => step.semitones !== undefined && Object.hasOwn(SUFFIXES, step.quality))
  if (!saved || tonic === undefined || steps.length === 0) return {}
  const named = /** @type {{ semitones: number, quality: string, bars: number }[]} */ (known ? steps : [])
  const minor = isMinor(named)
  const key = known ? `in ${keyName(tonic, minor)}` : undefined
  return {
    label: 'A progression', title: line(saved.name) || 'Progression', inside: 'progression',
    line: `${joined([counted(steps.length, 'chord'), key], ' ')}.`,
    chords: named.slice(0, MOST_ROWS).map((step) => ({ name: chordName(step, tonic, minor), bars: step.bars })),
  }
}

/** @returns {Partial<Page>} */
function tab(/** @type {Record<string, unknown>} */ held) {
  const saved = records(held.writtenTabs)[0]
  const payload = record(saved?.payload)
  if (!saved || !Array.isArray(payload.labels)) return {}
  const notes = payload.labels.filter((label) => label !== null).length
  const beats = whole(record(payload.meter).beats, 1, 32), value = whole(record(payload.meter).noteValue, 1, 32)
  const said = joined([counted(notes, 'note'), beats && value ? `in ${beats}/${value}` : undefined], ' ')
  return {
    label: 'A tab', title: line(saved.title) || 'Untitled tab', inside: 'tab',
    line: `${joined([said, line(payload.tuningLabel, 60)], '. ')}.`,
  }
}

/** The grooves there are, and the beats of the bar each is written in. In any other bar one rests, so it isn't said. */
/** @type {Record<string, [string, number]>} */
const GROOVES = { rock: ['Rock', 4], jazz: ['Jazz', 4] }
/** @type {Record<string, string>} */
const DRONES = { organ: 'Organ', reed: 'Reed', pad: 'Pad' }

/** *Am–B♭–G7*, as the app's own tile has them: one held across bars said once, and four at most. */
function goesRound(/** @type {Record<string, unknown>} */ loop) {
  // A bar holds a chord, a second one partway through, both, or neither.
  const kept = records(loop.bars).flatMap((bar) => [bar.chord, record(bar.split).chord]).map(record)
    .filter((each) => 'letter' in each || 'quality' in each)
  const names = kept.map(writtenChord)
  // One this page can't name is never drawn as another.
  if (names.length === 0 || names.includes(undefined)) return undefined
  const met = names.filter((name, at) => name !== names[at - 1])
  return met.slice(0, 4).join('–') + (met.length > 4 ? '…' : '')
}

/** @returns {Partial<Page>} */
function preset(/** @type {Record<string, unknown>} */ held) {
  const saved = records(held.metronomePresets)[0]
  const bpm = whole(saved?.bpm, 20, 400)
  if (!saved || bpm === undefined) return {}
  const beats = whole(saved.beatsPerBar, 1, 32), note = whole(saved.noteValue, 1, 32)
  const band = record(record(saved.metronomeSetup).band)
  const [click, drone, chords, groove] = [band.click, band.drone, band.chords, band.groove].map(record)
  const loop = record(chords.loop)

  /** @type {Row[]} */
  const plays = []
  // One turned right down arrives in Red Moon switched off (ADR 0415).
  if (click.on === false || click.level === 0) plays.push({ title: 'Click', detail: 'Off' })
  if (drone.on === true) {
    const key = whole(drone.followsChords === true ? loop.key ?? drone.key : drone.key, 0, 11)
    const sound = Object.hasOwn(DRONES, word(drone.sound)) ? DRONES[word(drone.sound)] : undefined
    plays.push({ title: 'Drone', detail: joined([sound, key === undefined ? undefined : keyName(key, false)]) || undefined })
  }
  if (chords.on === true) plays.push({ title: 'Chords', detail: goesRound(loop) })
  if (groove.on === true) {
    const [name, written] = Object.hasOwn(GROOVES, word(groove.name)) ? GROOVES[word(groove.name)] : [undefined, beats]
    if (written === beats) plays.push({ title: 'Groove', detail: name })
  }
  return {
    label: 'A metronome preset', title: line(saved.name) || 'Metronome preset', inside: 'preset',
    line: `${joined([`${bpm} BPM`, beats && note ? `in ${beats}/${note}` : undefined], ' ')}.`,
    lists: plays.length > 0 ? [list(plays, 'What plays')] : [],
    foot: 'Playing it in Red Moon is free. Keeping it comes with the plan.',
  }
}

const PAGES = { routine, exercise, song: songPage, chord, progression, tab, preset }

/**
 * @param {unknown} practice
 * @returns {{ page: Page } | { failure: 'newer' | 'unknown' | 'cut' }}
 */
export function describe(practice) {
  const held = record(practice)
  if (number(held.schemaVersion, 0, VERSION) === undefined) return { failure: 'newer' }
  const kind = word(held.kind)
  if (!Object.hasOwn(PAGES, kind)) return { failure: 'unknown' }
  const made = PAGES[/** @type {keyof typeof PAGES} */ (kind)](held)
  if (!made.title) return { failure: 'cut' }
  const from = sender(held.senderName)
  return {
    page: {
      kind, title: made.title, line: made.line ?? '', lists: made.lists ?? [], shapes: made.shapes ?? [],
      chords: made.chords ?? [], notes: made.notes ?? [], foot: made.foot ?? '', inside: made.inside ?? kind,
      label: from ? `${made.label} from ${from}` : made.label ?? '',
    },
  }
}
