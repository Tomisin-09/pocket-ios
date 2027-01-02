// The landing page's screens, shot for 1.7 between 2026-12-31 and 2027-01-02: the iPhone's on the 17 Pro Max simulator (the
// Groove page on a 17, whose shorter screen ends where it should), the iPad's on a 13-inch on its side. Every one is in
// Blood Moon, the app as it first opens. Only Home is in the other seven too, on both, for *Pick your moon*, with all eight
// from one seed so it says the same thing in every moon and only its colours change (`POCKET_SHOOT_MOON` in pocket-ios
// `scripts/shoot-manual.sh`). So a screen that changes is one picture to take again, not eight. Static imports, so a missing
// image fails the build.
import type { StaticImageData } from 'next/image'
import home from './shots/blood/home.png'
import songPlayer from './shots/blood/song-player.png'
import drill from './shots/blood/drill.png'
import routine from './shots/blood/routine.png'
import journal from './shots/blood/journal.png'
import puzzle from './shots/blood/puzzle.png'
import today from './shots/blood/today.png'
import groove from './shots/blood/groove.png'
import take from './shots/blood/take.png'
import byEar from './shots/blood/by-ear.png'
import sources from './shots/blood/sources.png'
import log from './shots/blood/log.png'
import ipadSongPlayer from './shots/blood/ipad-song-player.png'
import homeBlue from './shots/blue/home.png'
import homeJade from './shots/jade/home.png'
import homeCorn from './shots/corn/home.png'
import homeSilver from './shots/silver/home.png'
import homePink from './shots/pink/home.png'
import homeHarvest from './shots/harvest/home.png'
import homeCold from './shots/cold/home.png'
import ipadHome from './shots/blood/ipad-home.png'
import ipadHomeBlue from './shots/blue/ipad-home.png'
import ipadHomeJade from './shots/jade/ipad-home.png'
import ipadHomeCorn from './shots/corn/ipad-home.png'
import ipadHomeSilver from './shots/silver/ipad-home.png'
import ipadHomePink from './shots/pink/ipad-home.png'
import ipadHomeHarvest from './shots/harvest/ipad-home.png'
import ipadHomeCold from './shots/cold/ipad-home.png'

export const SHOTS = {
  home,
  'song-player': songPlayer,
  drill,
  routine,
  journal,
  puzzle,
  today,
  groove,
  take,
  'by-ear': byEar,
  sources,
  log,
  'ipad-song-player': ipadSongPlayer,
} satisfies Record<string, StaticImageData>

/** Home in each of the app's eight moons, on an iPhone and on an iPad, keyed by `MoonTheme`'s raw value. */
export const HOMES = {
  blood: { iphone: home, ipad: ipadHome },
  blue: { iphone: homeBlue, ipad: ipadHomeBlue },
  jade: { iphone: homeJade, ipad: ipadHomeJade },
  corn: { iphone: homeCorn, ipad: ipadHomeCorn },
  silver: { iphone: homeSilver, ipad: ipadHomeSilver },
  pink: { iphone: homePink, ipad: ipadHomePink },
  harvest: { iphone: homeHarvest, ipad: ipadHomeHarvest },
  cold: { iphone: homeCold, ipad: ipadHomeCold },
} satisfies Record<string, { iphone: StaticImageData; ipad: StaticImageData }>
