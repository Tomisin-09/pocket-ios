// A practice link, read in the browser (ADR 0392 on `main`). The practice is packed after the `#`, which a browser
// never sends to us, so this runs on the visitor's own device and nowhere else.
//
// The app reads the same address in Swift (`PracticeLink.contents(of:)`). scripts/practice-link.test.mjs holds the two
// together: the words' checksum, and links that have to go on opening.

/** Where the words both ends know before they start are served: the app's `practice-link-1.txt`, byte for byte. */
export const WORDS = '/redmoon/practice-link-1.txt'

/** The longest address read, and the most one may hold, as in the app. */
const LONGEST = 65_536
const MOST = 262_144

/**
 * What an address holds, or why it can't be read:
 * - `nothing`: there's no practice in it at all, so somebody typed the address or lost everything after the `#`
 * - `cut`: part of it is missing or changed
 * - `newer`: it was made by a version of Red Moon this page doesn't know yet
 * - `browser`: this browser can't unpack one
 *
 * @param {string} hash `location.hash`
 * @param {Uint8Array} words the bytes of `WORDS`
 * @returns {Promise<{ practice: unknown } | { failure: 'nothing' | 'cut' | 'newer' | 'browser' }>}
 */
export async function readLink(hash, words) {
  const after = hash.replace(/^#/, '')
  if (!after) return { failure: 'nothing' }
  if (after.length > LONGEST) return { failure: 'cut' }
  if (/^[02-9]/.test(after)) return { failure: 'newer' }
  // Whatever a chat app left after the checksum is ignored, as the app ignores it.
  const found = /^1([\w.-]+)\.([0-9a-f]{8})(?![\w-])/.exec(after)
  if (!found) return { failure: 'cut' }

  let unpacker
  try {
    unpacker = new DecompressionStream('deflate-raw')
  } catch {
    return { failure: 'browser' }
  }
  try {
    const held = await unpack(bytes(found[1]), words, unpacker)
    if (checksum(held) !== found[2]) return { failure: 'cut' }
    return { practice: JSON.parse(new TextDecoder().decode(held)) }
  } catch {
    return { failure: 'cut' }
  }
}

/** @param {string} letters */
function bytes(letters) {
  const standard = letters.replaceAll('.', '').replaceAll('-', '+').replaceAll('_', '/')
  return Uint8Array.from(atob(standard), (letter) => letter.charCodeAt(0))
}

/**
 * `DecompressionStream` can't be given a dictionary, so the words go in front of the practice as a block of their own,
 * stored as they are (RFC 1951 §3.2.4), and are cut off again at the other end.
 *
 * @param {Uint8Array} packed
 * @param {Uint8Array} words
 * @param {DecompressionStream} unpacker
 */
async function unpack(packed, words, unpacker) {
  const size = [words.length & 255, words.length >> 8]
  const stored = new Uint8Array([0, ...size, ~size[0] & 255, ~size[1] & 255, ...words])
  const reader = new Blob([stored, /** @type {BlobPart} */ (packed)]).stream().pipeThrough(unpacker).getReader()
  const pieces = []
  let length = 0
  for (;;) {
    const { done, value } = await reader.read()
    if (done) break
    length += value.length
    if (length > words.length + MOST) {
      await reader.cancel()
      throw new Error('it holds more than any link does')
    }
    pieces.push(value)
  }
  const whole = new Uint8Array(length)
  let at = 0
  for (const piece of pieces) {
    whole.set(piece, at)
    at += piece.length
  }
  return whole.subarray(words.length)
}

/** CRC-32, as eight letters and digits. @param {Uint8Array} data */
export function checksum(data) {
  let sum = 0xffffffff
  for (const byte of data) {
    sum ^= byte
    for (let bit = 0; bit < 8; bit++) sum = (sum >>> 1) ^ (sum & 1 ? 0xedb88320 : 0)
  }
  return ((sum ^ 0xffffffff) >>> 0).toString(16).padStart(8, '0')
}
