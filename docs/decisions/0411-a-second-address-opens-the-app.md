# ADR 0411 — A second address opens the app

- **Status:** Accepted 2026-12-25. Tomisin: *"Let's add the second address."* It's in 1.7. Built on
  `pocket-615-ipad-in-1-7` (the app) and `pocket-613-site-open-address` (the site). **D5's steps 1 and 2 were done the
  same night**: the address answers, and #572 is live. On 2026-12-26 Tomisin tried the button on their iPhone, which has Red
  Moon: *"button works"*, and #574 merged. **Not tried yet:** the rest of step 3, on a device without the app.
- **Date:** 2026-12-25
- **Amends:** ADR 0392 — *Not decided here* and *Consequences*: there is a second address, so the page has a button that opens the
  app, and somebody who has just got Red Moon goes back to the page and not to the message.
- **Amends:** ADR 0408 — **D2**: Red Moon opens links at `open.` as well as at `www.`. D4 holds for both addresses.
- **Relates to:** 0306 (the site has its own branch), 0394 (a chord, a progression or a tab as a link)
- **Schema:** none.

## Context

A practice link opens Red Moon from a message. From the page it didn't: a phone never opens an app from a link to the site its
browser is already on, only from a link to another one. So the page said *"Got Red Moon? Go back to the message and tap the link
again on your iPhone"*. That was also what somebody had to do who'd just got the app from that page, and they're the person a sent
routine is most likely to bring in.

## Decision

**D1. Red Moon answers at two addresses**, `www.redmoonpracticestudio.co.uk` and `open.redmoonpracticestudio.co.uk`. The second is
one more line in the entitlement 0408 D2 added. Apple's portal knows only that the app has Associated Domains and not which, so
nothing changes there, and the App Store profile 0408 still owes covers both.

**D2. Links are still written with `www.`** (`PracticeLink.site`). It's the address people know, and one way to write a link is one
thing to keep working. The app reads the practice and never the address, so a link that came by `open.` opens the same.

**D3. The page has an *Open in Red Moon* button: the same link, at whichever address the page isn't at.** With Red Moon on the
phone, the tap opens *Add this routine?*. Without it, the same page comes up at `open.`, says Red Moon didn't open and might not be
on the phone yet, and its button goes to `www.`. So it still works once they've got the app and come back. A link that's empty or
cut has no button, because the app couldn't read it either.

**D4. Only the six link pages are at `open.`** Anything else asked of it goes to the site's own address. Otherwise the whole site
would be published twice.

**D5. What comes first, in this order.**

1. **The address.** `open.` is added to the site's project in Vercel, with no redirect, and a `CNAME` for it at IONOS. Both need
   Tomisin's sign-in.
2. **The site**: `pocket-613-site-open-address`, into `site`. Before step 1 its button would go nowhere.
3. **A phone**, with this branch from `run-device.sh`. On the page, tap *Open in Red Moon*: it should open on *Add this routine?*.
   Then the way somebody new gets there, **on a device with nothing in Red Moon worth keeping, because deleting the app deletes
   what's in it**: delete Red Moon, tap the button, put Red Moon back, return to the page, and tap it once more.
4. **Merge.**
5. **Before the release build**, `open.` has to be answering. A phone asks each address about the app when the app is installed or
   updated.

## Alternatives not taken

- **Writing every link with `open.`** The page would be there and its button would go to `www.`, which works as well. But every
  message would carry the less familiar address, for nothing.
- **A scheme of our own, `redmoon://`.** 0392 turned it down, and this is why: Safari asks before opening one, and shows an error
  where the app isn't.
- **Leaving it.** It works for anyone who goes back to the message. Nothing on the page could make sure they did.

## Consequences

- **Both addresses have to stay up** for as long as links are about, where 0408 D4 had one. If `open.` went, links in messages
  would still open the app and the page's button wouldn't.
- **Tests:** `PracticeLinkTests` has a link at each address read the same. On the site, `scripts/open-address.test.mjs` serves the
  built site and asks at both: a redirect in front of the file that names the app would stop links opening it, silently.
- **Nothing on a Mac says whether a tap opens the app.** Step 3 does.

## Not decided here

- **What Reddit's, Instagram's and YouTube's own browsers do.** Each opens a link in a browser of its own, and each chooses whether
  a tap there may open another app. A phone has to say (`docs/backlog.md`).
