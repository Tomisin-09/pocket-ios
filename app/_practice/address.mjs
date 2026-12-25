// The two addresses Red Moon answers to (ADR 0411 on `main`). Every link the app writes has the first. The second is for
// the button on the page a link opens: a phone never opens an app from a link to the site its browser is already on, so
// the button points at the address the page isn't on.

export const SITE = 'www.redmoonpracticestudio.co.uk'
export const OPEN = 'open.redmoonpracticestudio.co.uk'

/** @typedef {{ hostname: string, pathname: string, hash: string }} At Where the page is: `window.location`. */

/** The same practice at the other address, so that a tap opens the app. */
export const inTheApp = (/** @type {At} */ { hostname, pathname, hash }) =>
  `https://${hostname === OPEN ? SITE : OPEN}${pathname}${hash}`

/** A page showing at the second address means the button was tapped and no app answered. */
export const didNotOpen = (/** @type {At} */ { hostname }) => hostname === OPEN
