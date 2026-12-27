// How the app names the chords of a progression in its key (`ProgressionKey.swift` on `main`): the letter comes from the
// degree and only the accidental from the pitch, so ♭VII in C is B♭ and never A♯.

const LETTERS = ['C', 'D', 'E', 'F', 'G', 'A', 'B']
const NATURALS = [0, 2, 4, 5, 7, 9, 11]
const SHARPS = ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B']
const FLATS = ['C', 'D♭', 'D', 'E♭', 'E', 'F', 'G♭', 'G', 'A♭', 'A', 'B♭', 'B']
/** The major keys written with flats. */
const FLAT_KEYS = [1, 3, 5, 8, 10]
/** How many letters above the tonic's each step is written on. */
const LETTER_STEPS = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6]

/** What each quality adds to the root's name (`ChordGrip.Quality.nameSuffix`). A quality that isn't here isn't drawn. */
export const SUFFIXES = {
  major: '', minor: 'm', diminished: 'dim', augmented: 'aug', dom7: '7', min7: 'm7', maj7: 'maj7', fifth: '5',
  sus2: 'sus2', sus4: 'sus4', sixth: '6', dom9: '9', maj9: 'maj9', min9: 'm9', min7flat5: 'm7♭5', dim7: 'dim7',
  minMaj7: 'mMaj7', min6: 'm6', dom13: '13', dom7flat9: '7♭9', dom7sharp9: '7♯9', dom7sharp5: '7♯5', dom7alt: '7alt',
}
const MINOR = ['minor', 'min7', 'min9', 'diminished', 'min7flat5', 'dim7', 'minMaj7', 'min6']

/** A progression that opens on a minor chord on its tonic is in a minor key. */
export const isMinor = (/** @type {{ semitones: number, quality: string }[]} */ steps) =>
  steps.length > 0 && steps[0].semitones === 0 && MINOR.includes(steps[0].quality)

/** @param {number} tonic @param {boolean} minor */
const spelling = (tonic, minor) => (FLAT_KEYS.includes((tonic + (minor ? 3 : 0)) % 12) ? FLATS : SHARPS)

/** *G*, or *B♭m*. @param {number} tonic @param {boolean} minor */
export const keyName = (tonic, minor) => spelling(tonic, minor)[tonic] + (minor ? 'm' : '')

/** A chord kept by its letter, as the band's are, so its name is read and never worked out. Nothing if it can't be.
 *  @param {Record<string, unknown>} kept @returns {string | undefined} */
export function writtenChord({ letter, accidental = 0, quality }) {
  const sign = accidental === -1 ? '♭' : accidental === 0 ? '' : accidental === 1 ? '♯' : undefined
  const named = typeof letter === 'number' ? LETTERS[letter] : undefined
  if (named === undefined || sign === undefined || typeof quality !== 'string' || !Object.hasOwn(SUFFIXES, quality)) return undefined
  return named + sign + SUFFIXES[/** @type {keyof typeof SUFFIXES} */ (quality)]
}

/** @param {{ semitones: number, quality: string }} step @param {number} tonic @param {boolean} minor */
export function chordName(step, tonic, minor) {
  const names = spelling(tonic, minor)
  const pitch = (tonic + step.semitones) % 12
  const letter = (LETTERS.indexOf(names[tonic][0]) + LETTER_STEPS[step.semitones]) % 7
  let accidental = (pitch - NATURALS[letter] + 12) % 12
  if (accidental > 6) accidental -= 12
  const signs = { '-1': '♭', 0: '', 1: '♯' }
  const root = accidental in signs ? LETTERS[letter] + signs[/** @type {-1 | 0 | 1} */ (accidental)] : names[pitch]
  return root + SUFFIXES[/** @type {keyof typeof SUFFIXES} */ (step.quality)]
}
