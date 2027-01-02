// The landing page's screens, shot for 1.7 on the iPhone 17 Pro Max simulator: the Journal on 2027-01-01, the rest the day
// before. Every one is in Blood Moon, the app as it first opens. Only Home is in the other seven too, for *Pick your
// moon*, with all eight from one seed so it says the same thing in every moon and only its colours change
// (`POCKET_SHOOT_MOON` in pocket-ios `scripts/shoot-manual.sh`). So a screen that changes is one picture to take again, not
// eight. Static imports, so a missing image fails the build.
import type { StaticImageData } from 'next/image'
import home from './shots/blood/home.png'
import songPlayer from './shots/blood/song-player.png'
import drill from './shots/blood/drill.png'
import routine from './shots/blood/routine.png'
import journal from './shots/blood/journal.png'
import today from './shots/blood/today.png'
import take from './shots/blood/take.png'
import byEar from './shots/blood/by-ear.png'
import sources from './shots/blood/sources.png'
import log from './shots/blood/log.png'
import homeBlue from './shots/blue/home.png'
import homeJade from './shots/jade/home.png'
import homeCorn from './shots/corn/home.png'
import homeSilver from './shots/silver/home.png'
import homePink from './shots/pink/home.png'
import homeHarvest from './shots/harvest/home.png'
import homeCold from './shots/cold/home.png'

export const SHOTS = {
  home,
  'song-player': songPlayer,
  drill,
  routine,
  journal,
  today,
  take,
  'by-ear': byEar,
  sources,
  log,
} satisfies Record<string, StaticImageData>

/** Home in each of the app's eight moons, keyed by `MoonTheme`'s raw value. */
export const HOMES = {
  blood: home,
  blue: homeBlue,
  jade: homeJade,
  corn: homeCorn,
  silver: homeSilver,
  pink: homePink,
  harvest: homeHarvest,
  cold: homeCold,
} satisfies Record<string, StaticImageData>
