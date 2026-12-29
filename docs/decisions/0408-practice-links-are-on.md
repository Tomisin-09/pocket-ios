# ADR 0408 — Practice links are on

- **Status:** Accepted 2026-12-25. Tomisin put links at the top of the backlog on 2026-12-24, on 12-25 asked to *"fit in the
  links work that we prioritised in the backlog here too"*, and that evening said *Go* to switching them on for 1.7. **D3's
  steps 1 to 4 are done:** #565 is live, a tapped link opened Red Moon all three ways on their iPhone, and this merged as #569.
  **Step 5 is left**, before the release build.
- **Date:** 2026-12-25
- **Amended by:** ADR 0411 (2026-12-25) — **D2**: Red Moon opens links at `open.redmoonpracticestudio.co.uk` too, and **D4** holds
  for both addresses. Links are still written with `www.`.
- **Amends:** ADR 0392 — **D8**: sending a link is on in every build. Everything else there stands.
- **Relates to:** 0306 (the website has its own branch), 0394 (a chord, a progression or a tab as a link), 0264 D10 (the last time
  the app gained something Apple's portal has to agree to), 0382 D9 (the other thing built and off until Tomisin says)
- **Schema:** none.

## Context

ADR 0392 built links and left sending them on in Debug builds only, because a link needs two things this repo can't give it: a
page to open on, and Apple's leave to open Red Moon instead. The page is built, and waits in PR #565 into the `site` branch. The
long link and keeping the routine's own id in it are decided (0392 D3), and Messages and WhatsApp each kept a real one whole.

## Decision

**D1. Every build offers a link.** The switch goes, rather than being set to on: `PracticeLinkSending`, its UI-test argument
`-practiceLinks`, and the send button that skipped *Send this routine* where nothing could be left out. So the tests and the
manual's pictures see the screens a player has.

**D2. Red Moon opens its own links.** The app gains one entitlement, Associated Domains, for
`applinks:www.redmoonpracticestudio.co.uk`. The site names the app back, in `/.well-known/apple-app-site-association`. Only the
address with `www.`: it's the one every link is written with, and Apple won't follow a redirect to that file. (Since 0411, `open.` as well, for the
button on the page.)

**D3. What comes first, in this order.**

1. **The site's pages go live**: PR #565, into `site`. Merging it publishes them. They do nothing until somebody has a link.
2. **Apple's portal**: tick *Associated Domains* on `click.decooperations.pocket`.
3. **A phone**: this branch, from `run-device.sh`. Tap a link in Messages with Red Moon shut, open, and with a sheet up. Each time
   it should open on *Add this routine?*.
4. **Merge.**
5. **Before the release build**: remake the App Store profile, since the old one doesn't have the entitlement in it.

`run-device.sh` signs automatically, so running it on this branch ticks the box in the portal by itself. That's why nobody ran it
here before Tomisin's go, and why step 2 is written before step 3. It did tick it: the profile Apple made during that build allows
Associated Domains. With a sheet up, *Add this routine?* comes up once the sheet is closed (0406 D5).

**D4. From the first release with this in it, `practice-link-1.txt` can't change** (0392 D2), and the six pages have to stay up for
as long as links are about. Anything else a link should carry goes in before that release.

## Alternatives not taken

- **Leaving the switch in, set to on.** Nothing could turn it off from outside, so it would be a second way for every send screen
  to look that no player ever sees and no test covers.
- **Merging the entitlement ahead of the switch.** A build stops signing the moment the entitlement is in and the App ID isn't
  ticked, and neither CI nor the push check would show it: they build for the simulator, which signs nothing.
- **Allowing `redmoonpracticestudio.co.uk` too.** No link is written with it.

## Consequences

- **A routine with no songs opens *Send this routine* now**, where it went straight to the share sheet. It carries your artist name
  like any other, since that screen shows it (0392, amending 0236 D7).
- **A build from before this opens a link in the browser**, on the page, which says to get the app. No such version is on sale.
- **Nothing on a Mac says whether a tapped link opens the app.** Step 3 does, and on 2026-12-25 it said yes.
- **Tried by Tomisin, 2026-12-29, both working:** a link in Mail, and one sent from their iPhone and opened on their iPad.
- **Still to try, and nothing waits for it:** a link near the limit of 1,800 characters.
