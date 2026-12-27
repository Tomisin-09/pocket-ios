// Practice links, read as the page reads them (ADR 0392 on `main`). Run by scripts/check.sh with Node's own test runner.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import { deflateRawSync } from 'node:zlib'
import { OPEN, SITE, didNotOpen, inTheApp } from '../app/_practice/address.mjs'
import { chordName, isMinor, keyName } from '../app/_practice/chords.mjs'
import { describe as drawn, sender } from '../app/_practice/describe.mjs'
import { checksum, readLink } from '../app/_practice/link.mjs'

const words = new Uint8Array(readFileSync(new URL('../public/redmoon/practice-link-1.txt', import.meta.url)))

// The app's own kept link (`PocketTests/PracticeLinkFixture.swift` on `main`). Links like it are in people's messages, so
// never write it again to make this pass.
const KEPT =
  '#15du7DsIgFAbgVzHuJ4HDfeQ6OBnj6qZv4Oq729LExhSl2FQHdxJIoPyHrzmLm8eIKTaPFYgam4m6OMFbol7TFnEFnmYr2CJts0UZ.iZOBemBJWeBORzB' +
  'eCECrAk0kasf4tukLnmeL-y6fNuMxqToj8zQKqxAM6Z0xyARWRwbKCfQ8mESonOGMx0vfHVKlxl2_ui6bz3ls.WR2xro4PX9RNuvhtVvz5w30saw4DBf1' +
  '3XYyfPbHwZUUzKTimKTdsYGMz8nPILcm0mddQLdPyrXLNP4tPtzs.e786dc39'

// The app's other kept link, in the same file there: a metronome preset (ADR 0415).
const KEPT_PRESET =
  '#1lZtNb4MwDIb_yrTzVq18Te0P2LnqdtupUgxBCzAB7U789_m1SVqWVeuOhHwYxwRkv09c476VGyvekmSbP2_TLOImaRDupiF2bts1.tJOWa8XyX1M6m-IKH' +
  'xYvG5Z5pREHLNTardHqqfKuvN90wn4_rbJET9QLmmzuhxY2rjaQmTp55x2NgtzkMbA4Bbnjz3GP6_PAIsYC.kQn75BYP8sg36S8DsgiDnGAAwkxrZnslWJBS' +
  'dR8-SbUJZAu01oPVkJA94vsDTMGmq-Zai4ULXxW5dpgTnfeG3SzFBF7EcbR6nFhD.1S8Zhqfr8_yI9wr4Sy8eNEZ1xrM1XV8d2ktiWPTBL3U5WhhZ8dWJFqb' +
  'lafgO9p38o4cnmR58Rfh9Dja-W9lO8uCKwojfl6U0noig.ILZyZn6pFQ2Z-gg5ePhp48e-G-yxLB1FZcd_cpy3gJVRhnT6Bg.a9914f5a'

/** An address holding `held`, packed the way the app packs one. */
function link(held) {
  const bytes = Buffer.isBuffer(held) ? held : Buffer.from(JSON.stringify(held))
  const letters = deflateRawSync(bytes, { dictionary: words, level: 9 }).toString('base64url')
  return `#1${letters.replace(/.{100}(?=.)/g, '$&.')}.${checksum(bytes)}`
}
const read = (hash) => readLink(hash, words)
const page = (held) => drawn({ schemaVersion: 1, ...held }).page

const strum = { uid: 'd1', name: 'Down-Up Eighths', currentTempo: 71, beatsPerBar: 4, noteValue: 4, tags: ['strumming'], notes: 'Relax.\n\nThen again.' }
const changes = {
  uid: 'd2', name: 'Pop Changes', currentTempo: 60, tags: ['chords'], template: { version: 1, changes: [
    { beats: 4, voicing: { name: 'G', frets: [3, 0, 0, 0, 2, 3] } }, { beats: 4, voicing: { name: 'D', frets: [2, 3, 2, 0, null, null] } },
    { beats: 4, voicing: { name: 'G', frets: [3, 0, 0, 0, 2, 3] } },
  ] },
}
const binta = {
  sourceID: 's1', title: 'Binta', artist: 'Jack Trader', duration: 81, loops: [
    { uid: 'l2', name: 'Solo opener', start: 0.5, end: 0.6 }, { uid: 'l1', name: 'Chords', start: 0.25, end: 0.5 },
  ], markers: [{ uid: 'm1', label: 'Verse', seconds: 20.2 }],
}
const night = {
  kind: 'routine', senderName: 'Ade', minutes: 7, exercises: [strum, changes], songs: [binta],
  placeholders: [{ itemUID: 'b6', label: 'Chorus — Slow Bend' }],
  routine: { name: 'Open mic, Friday', notes: 'Slowly.', items: [
    { uid: 'b2', order: 1, kindRaw: 'focused', reps: 3, exerciseUID: 'd1' }, { uid: 'b1', order: 0, kindRaw: 'focused', reps: 1, exerciseUID: 'd2' },
    { uid: 'b3', order: 2, kindRaw: 'rest', reps: 1 }, { uid: 'b4', order: 3, kindRaw: 'focused', reps: 1, loopUID: 'l1' },
    { uid: 'b5', order: 4, kindRaw: 'play', reps: 1, songSourceID: 's1' }, { uid: 'b6', order: 5, kindRaw: 'focused', reps: 1 },
  ] },
}
const chord = { kind: 'chord', savedChords: [{ name: 'Cadd9', voicing: { name: 'Cadd9', frets: [3, 3, 0, 2, 3, null] } }] }
const progression = { kind: 'progression', savedProgressions: [{ name: 'Chorus idea', payload: { version: 1, tonic: 9, steps: [
  { semitones: 0, quality: 'major', bars: 1 }, { semitones: 9, quality: 'min7', bars: 1 }, { semitones: 5, quality: 'major', bars: 2 },
] } }] }
const tab = { kind: 'tab', writtenTabs: [{ title: 'Riff idea', payload: {
  version: 1, labels: [{ kind: 'fret', string: 3, fret: 5 }, null, { kind: 'muted' }], meter: { beats: 4, noteValue: 4 }, tuningLabel: 'Guitar · Standard',
} }] }

const preset = { kind: 'preset', senderName: 'Ade', metronomePresets: [{
  uid: 'p1', name: 'Slow shuffle', bpm: 96, beatsPerBar: 4, noteValue: 4, accentBeats: [0], metronomeSetup: { subdivision: 'eighths', band: {
    click: { on: false, level: 0.65 }, drone: { on: true, key: 2, sound: 'organ', voicing: 'rootFifth', followsChords: true },
    chords: { on: true, level: 0.4, loop: { key: 9, rhythm: 'push', bars: [
      { chord: { letter: 5, accidental: 0, quality: 'minor' } }, { chord: { letter: 5, accidental: 0, quality: 'minor' } },
      { chord: { letter: 6, accidental: -1, quality: 'major' }, split: { beat: 2, chord: { letter: 4, accidental: 0, quality: 'dom7' } } }, {},
    ] } }, groove: { on: true, level: 0.5, name: 'rock' },
  } },
}] }

test('the words are the ones the app was built with', () => {
  assert.equal(createHash('sha256').update(words).digest('hex'), 'c7a0146e936d50563bc64f1c390183b880beca91057eade9c4da47a705b85be6')
})

test('a link sent earlier still opens', async () => {
  const { practice } = await read(KEPT)
  const { title, label, line, lists } = drawn(practice).page
  assert.deepEqual([title, label, line], ['Pack routine', 'A practice routine from Tester', '2 blocks, about 2 minutes.'])
  assert.deepEqual(lists[0].rows, [{ title: 'Riff', detail: 'Pack test, 0:02–0:04' }, { title: 'Pack test', detail: 'Jack Trader' }])
})

test('a preset sent earlier still opens', async () => {
  const { practice } = await read(KEPT_PRESET)
  const { title, label, line, lists } = drawn(practice).page
  assert.deepEqual([title, label, line], ['Slow shuffle', 'A metronome preset from Ade', '96 BPM in 4/4.'])
  assert.deepEqual(lists[0].rows, [
    { title: 'Click', detail: 'Off' }, { title: 'Drone', detail: 'Organ · A' }, { title: 'Chords', detail: 'Am–B♭–G7' }, { title: 'Groove', detail: 'Rock' },
  ])
})

test('each kind comes back as it went', async () => {
  for (const held of [night, { kind: 'exercise', exercises: [strum] }, { kind: 'song', songs: [binta] }, chord, progression, tab, preset]) {
    assert.deepEqual((await read(link(held))).practice, held)
  }
})

test('one changed character is refused, wherever it is', async () => {
  const whole = link(chord)
  for (let at = 2; at < whole.length; at++) {
    const other = whole[at] === 'A' ? 'B' : 'A'
    assert.deepEqual(await read(whole.slice(0, at) + other + whole.slice(at + 1)), { failure: 'cut' }, `character ${at}`)
  }
})

test('a link cut anywhere is refused', async () => {
  const whole = link(chord)
  for (let length = 2; length < whole.length; length++) assert.deepEqual(await read(whole.slice(0, length)), { failure: 'cut' }, `${length} letters`)
})

test('what a chat app leaves after it is ignored', async () => {
  for (const left of ['.', ')', '”', '. Try it', '%20', '&x=1']) assert.ok((await read(link(chord) + left)).practice, left)
})

test('no practice, and a newer one, say so', async () => {
  assert.deepEqual(await read(''), { failure: 'nothing' })
  assert.deepEqual(await read('#'), { failure: 'nothing' })
  assert.deepEqual(await read('#get'), { failure: 'cut' })
  assert.deepEqual(await read(`#2${link(chord).slice(2)}`), { failure: 'newer' })
  assert.deepEqual(drawn({ ...chord, schemaVersion: 2 }), { failure: 'newer' })
  assert.deepEqual(drawn({ schemaVersion: 1, kind: 'recording' }), { failure: 'unknown' })
  assert.deepEqual(drawn({ schemaVersion: 1, kind: 'constructor' }), { failure: 'unknown' })
})

test('a small link can’t fill the browser', async () => {
  assert.deepEqual(await read(link(Buffer.alloc(262_145, 32))), { failure: 'cut' })
  assert.deepEqual((await read(link(Buffer.concat([Buffer.alloc(262_142, 32), Buffer.from('{}')])))).practice, {})
  assert.deepEqual(await read(`#1${'A'.repeat(70_000)}.00000000`), { failure: 'cut' })
})

test('a routine says what each block is, in order', () => {
  const { label, line, lists, notes, foot } = page(night)
  assert.deepEqual([label, line], ['A practice routine from Ade', '6 blocks, about 7 minutes.'])
  assert.deepEqual(lists[0].rows, [
    { title: 'Pop Changes', detail: 'from 60 BPM' }, { title: 'Down-Up Eighths', detail: 'from 71 BPM · 3 times' },
    { title: 'Rest', detail: 'Breather' }, { title: 'Chords', detail: 'Binta, 0:20–0:40' },
    { title: 'Binta', detail: 'Jack Trader' }, { title: 'Chorus — Slow Bend', detail: 'stayed with the sender' },
  ])
  assert.deepEqual(notes, ['Slowly.'])
  assert.equal(foot, 'Binta is by Jack Trader. Its loops and markers come with the routine, and the recording doesn’t: you add your own copy.')
})

test('the others say what they hold', () => {
  const drill = page({ kind: 'exercise', exercises: [changes] })
  assert.deepEqual([drill.label, drill.line, drill.shapes.map((each) => each.name)], ['An exercise', 'Starts from 60 BPM', ['G', 'D']])
  assert.deepEqual(drill.shapes[1].frets, [null, null, 0, 2, 3, 2])
  assert.equal(page({ kind: 'exercise', exercises: [{ ...strum, tags: ['freeform'] }] }).line, '')
  const song = page({ kind: 'song', songs: [binta] })
  assert.deepEqual([song.title, song.line], ['Binta', 'By Jack Trader · 1:21'])
  assert.deepEqual(song.lists.map((each) => [each.heading, each.rows.map((row) => `${row.title} ${row.detail}`)]),
    [['Loops', ['Chords 0:20–0:40', 'Solo opener 0:40–0:48']], ['Markers', ['Verse 0:20']]])
  assert.deepEqual([page(chord).title, page(chord).shapes[0].frets], ['Cadd9', [null, 3, 2, 0, 3, 3]])
  const written = page(progression)
  assert.deepEqual([written.line, written.chords.map((each) => each.name)], ['3 chords in A.', ['A', 'F♯m7', 'D']])
  assert.deepEqual([page(tab).title, page(tab).line], ['Riff idea', '2 notes in 4/4. Guitar · Standard.'])
})

test('a preset says its tempo, its bar and what plays', () => {
  const { label, title, line, lists } = page(preset)
  assert.deepEqual([label, title, line], ['A metronome preset from Ade', 'Slow shuffle', '96 BPM in 4/4.'])
  assert.deepEqual([lists[0].heading, lists[0].rows], ['What plays', [
    { title: 'Click', detail: 'Off' }, { title: 'Drone', detail: 'Organ · A' }, { title: 'Chords', detail: 'Am–B♭–G7' },
    { title: 'Groove', detail: 'Rock' },
  ]])
  const other = (change) => {
    const copy = structuredClone(preset)
    change(copy.metronomePresets[0], copy.metronomePresets[0].metronomeSetup.band)
    return page(copy)
  }
  const plays = (change) => Object.fromEntries(other(change).lists[0].rows.map((row) => [row.title, row.detail]))
  const click = (on, level) => plays((_, band) => { band.click = { on, level } }).Click
  assert.deepEqual([click(true, 0.65), click(true, 0)], [undefined, 'Off'], 'turned right down, it arrives off')
  assert.equal(plays((_, band) => { band.drone.followsChords = false }).Drone, 'Organ · D', 'its own key')
  assert.equal('Groove' in plays((saved) => { saved.beatsPerBar = 3 }), false, 'one written in four rests in three')
  assert.equal(plays((_, band) => { band.groove.name = 'samba' }).Groove, undefined, 'one this page can’t name')
  const five = ['major', 'minor', 'dom7', 'sus2', 'sus4'].map((quality) => ({ chord: { letter: 0, accidental: 1, quality } }))
  assert.equal(plays((_, band) => { band.chords.loop.bars = five }).Chords, 'C♯–C♯m–C♯7–C♯sus2…')
  assert.equal(plays((_, band) => { band.chords.loop.bars[0].chord.quality = 'quartal' }).Chords, undefined, 'never drawn as another')
  // One saved before a preset kept a band, or with every part off, is the click alone.
  assert.deepEqual(other((saved) => { delete saved.metronomeSetup }).lists, [])
})

test('a chord it can’t name is never drawn as another', () => {
  const steps = [{ semitones: 0, quality: 'major', bars: 1 }, { semitones: 5, quality: 'quartal', bars: 1 }]
  const strange = page({ kind: 'progression', savedProgressions: [{ name: 'New', payload: { tonic: 0, steps } }] })
  assert.deepEqual([strange.line, strange.chords], ['2 chords.', []])
})

test('chords are named as the app names them', () => {
  const inKey = (tonic, minor, ...steps) => steps.map(([semitones, quality]) => chordName({ semitones, quality }, tonic, minor)).join(' ')
  assert.equal(inKey(7, false, [0, 'major'], [7, 'major'], [9, 'minor'], [5, 'major']), 'G D Em C')
  assert.equal(inKey(0, false, [10, 'major'], [3, 'major'], [6, 'dim7'], [7, 'dom7flat9']), 'B♭ E♭ G♭dim7 G7♭9')
  assert.equal(inKey(5, false, [0, 'maj7'], [5, 'major'], [7, 'dom7']), 'Fmaj7 B♭ C7')
  assert.equal(inKey(10, true, [0, 'minor'], [8, 'major']), 'B♭m G♭')
  assert.equal(isMinor([{ semitones: 0, quality: 'min7' }]), true)
  assert.equal(isMinor([{ semitones: 9, quality: 'minor' }]), false)
  assert.deepEqual([keyName(9, true), keyName(10, false), keyName(6, false)], ['Am', 'B♭', 'F♯'])
})

test('the button is never a link to the address the page is on, and carries the whole practice', () => {
  const at = (hostname) => ({ hostname, pathname: '/r', hash: KEPT })
  assert.equal(inTheApp(at(SITE)), `https://${OPEN}/r${KEPT}`)
  assert.equal(inTheApp(at(OPEN)), `https://${SITE}/r${KEPT}`)
  assert.equal(inTheApp(at('a-preview.vercel.app')), `https://${OPEN}/r${KEPT}`)
  assert.deepEqual([SITE, OPEN, 'a-preview.vercel.app'].map((hostname) => didNotOpen(at(hostname))), [false, true, false])
})

test('nobody gets to be Red Moon', () => {
  for (const name of ['Red Moon', 'RED  MOON Team', 'R.e.d-Moon', 'Rëd Möon', 'Ｒｅｄ Ｍｏｏｎ']) assert.equal(sender(name), '', name)
  assert.equal(sender('Ade'), 'Ade')
  assert.equal(page({ ...night, senderName: 'Red Moon' }).label, 'A practice routine')
})

test('nothing a stranger writes can break the page', () => {
  const junk = [null, undefined, '', 'x'.repeat(100_000), '\u202Eoops\u0000', -1, 1e308, NaN, Infinity, true, [], [[]], [null], {}, { toString: 1 }]
  const every = (value, change) => {
    if (value === null || typeof value !== 'object') return
    for (const key of Object.keys(value)) {
      const kept = value[key]
      for (const other of junk) {
        value[key] = other
        change()
      }
      value[key] = kept
      every(kept, change)
    }
  }
  let tried = 0
  for (const held of [night, { kind: 'exercise', exercises: [changes] }, { kind: 'song', songs: [binta] }, chord, progression, tab, preset]) {
    const copy = structuredClone({ schemaVersion: 1, ...held })
    every(copy, () => {
      tried++
      const read = drawn(copy)
      if (!read.page) return
      const said = JSON.stringify(read.page)
      assert.ok(said.length < 40_000 && !/undefined|NaN|Infinity|null,"detail|\[object|\u202E/.test(said), said.slice(0, 400))
      assert.ok(read.page.title.length > 0)
    })
  }
  assert.ok(tried > 1000, `${tried} tries`)
})
