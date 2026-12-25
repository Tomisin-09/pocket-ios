# Red Moon Practice Studio — website

The site at **https://www.redmoonpracticestudio.co.uk**: the landing page, the story, support, the
privacy policy and the user manual.

This is the `site` branch of `pocket-ios`. It shares no history with `main`, which holds the iOS app,
and the two never merge. Why it lives here, and how it got here from `laundry-pickup-project@uk-site`,
is ADR 0306 on `main` (`docs/decisions/0306-the-site-lives-on-its-own-branch.md`).

## Stack

- **Next.js 16** (App Router), TypeScript, plain CSS (`app/globals.css`). Every page is static.
- **Fonts** are files in `app/_fonts/`, so no build waits on Google for them: Jost (the web fallback
  for Futura, which Apple devices have), plus Cormorant Garamond and DM Sans for a few shared prose rules.
  They hold the Latin alphabet only. Each font's licence (SIL OFL 1.1) stays beside it.
- **`marked`** (exact-pinned) renders the manual at build time only.
- **Vercel** hosts it, deploying every push to `site` to production.

## Working on it

```sh
git worktree add ~/Documents/pocket-site site   # once, from any checkout of pocket-ios
cd ~/Documents/pocket-site
git switch -c pocket-0XX-short-title             # branch from site, never from main
npm ci
npm run dev                                       # http://localhost:3000
scripts/check.sh                                  # what CI runs
```

Open the pull request **into `site`** (`gh pr create --base site`). Merging it publishes. Push from
this checkout: the repo's pre-push hook runs `scripts/pre-push.sh` from whichever checkout pushes, so
here it runs this site's check, and from the app's checkout it would run the iOS build.

## Pages

| Path | Source |
|---|---|
| `/` | `app/page.tsx`: dark landing page, App Store captures from `app/_media/` |
| `/story` | `app/story/page.tsx`: called *Liner notes* everywhere a reader sees it; the address stays |
| `/support` | `app/support/page.tsx`: App Review opens this |
| `/privacy` | `app/privacy/page.tsx` + `RedMoonPrivacyBody.tsx`: App Review opens this too |
| `/manual`, `/manual/…` | `app/manual/`, rendered from `content/manual/` (below). **Off the site since 2026-11-24**: no link to it, and both addresses redirect to `/support` (`next.config.ts`, `HIDDEN`) |

Old `/redmoon/…` page addresses redirect to these (`next.config.ts`). Images and the manual's figures
are served from `/redmoon/…` on purpose: that is where they have always been.

The closed-beta guide lived at `/beta/14675668e46224e5773801fc` until it came down in December 2026
(ADR 0350 on `main`). Testers were sent that address, so it redirects to `/support` (`RETIRED`).

Nothing on the site takes input, and the privacy policy says so (§10). A page with a form changes that.

## Practice links

A routine, an exercise, a song's loops, a chord, a progression or a tab can be sent as a link with the whole
practice packed after the `#` (ADR 0392 on `main`). With Red Moon on the phone the link opens the app. Without
it, it opens one of six pages here, and the page draws what's inside.

| Path | For |
|---|---|
| `/r` `/e` `/s` `/c` `/p` `/t` | `app/[kind]/`: a routine, an exercise, a song's loops, a chord, a progression, a tab |
| `/.well-known/apple-app-site-association` | `app/.well-known/…/route.ts`: what lets a tapped link open the app |

- **The practice never reaches us.** A browser keeps what's after the `#` to itself, so `app/_practice/` reads it
  on the visitor's device. No script, font or picture from anybody else may go on these pages: a script there
  could read it.
- **`public/redmoon/practice-link-1.txt` is the app's**, byte for byte (`Pocket/Resources/` on `main`). It's what
  both ends know before they start, so a changed byte stops every link opening. Copy it, never edit it;
  `scripts/practice-link.test.mjs` holds its checksum.
- **No `canonical` and no `og:url`** on them, unlike every other page: an app that swaps a link for its canonical
  address would drop the practice. `check.sh` looks.
- **Everything in a practice was written by a stranger.** It's checked, cut to length and drawn as text.
- **They go live before the app release that sends links, not after:** phones fetch the association file as the
  app is installed or updated. Until then nothing links to them.

### The second address

A phone never opens an app from a link to the site its browser is already on. So the pages answer at a second
address, `open.redmoonpracticestudio.co.uk`, and *Open in Red Moon* on each of them is a link to whichever of the two
the page isn't at (`app/_practice/address.mjs`; ADR 0411 on `main`). Links are only ever written with `www.`.

- **It's a domain of the same Vercel project, serving `site` with no redirect set there**, and a `CNAME` for `open` at
  IONOS. A redirect in front of the association file stops links opening the app.
- **Only the six pages are at it.** Everything else asked of it goes to `www.` (`ONLY_LINKS` in `next.config.ts`).
  `scripts/open-address.test.mjs` serves the build and asks at both.
- **It has to answer before an app release that names it ships**, for the same reason as the pages.
- **Whether a tap opens the app can only be seen on an iPhone**, with a build that names both addresses.

## The manual is exported, never edited here

`content/manual/` and `public/redmoon/manual/` are written by `scripts/export-manual.py` on `main`,
from `docs/manual/` (ADR 0217). A hand edit here is overwritten by the next export. To publish:

```sh
cd ~/Documents/pocket-site && git switch -c pocket-0XX-manual-export site
cd <a checkout of main> && ./scripts/export-manual.py ~/Documents/pocket-site [--figures FILE]
```

then commit here and open a PR into `site`. `index.json` records the commit the copy came from.

## Design tokens

Red Moon's pages take the app's Blood Moon values (pocket-ios ADR 0292) as `--rm-*` tokens in
`app/globals.css`. Change them in the app first, then here.

| Token | Value | Use |
|-------|-------|-----|
| `--rm-red` | `#C24A2C` | The logo, byte for byte: marks and large type only |
| `--rm-ember` | `#E07E57` | Terracotta (dark): kickers and links on black |
| `--rm-rust` | `#B0391B` | Terracotta (light): links on cream |
| `--rm-cream` | `#F0E3D8` | Reading pages' background (the app's light background) |
| `--rm-ink` | `#000000` | Landing and story background; the app captures sit on it |

The landing page and the story are dark (`.rm-dark`); support, privacy and the manual are cream.

The landing page wears the moon picked in its *Pick your moon*: accents, logos and every phone's
screenshot. Each screen is in `app/_media/shots/<moon>/<screen>.png`, listed in `app/_media/shots.ts`
(a missing one fails the build), all from one shoot with each screen's eight moons from one seed, so
only the colours change; how to shoot them again is in pocket-ios's `docs/app-store-listing-copy.md`
(*The site's landing screens in each moon*). The pick is held in memory in the root layout (`app/_components/moon.tsx`), so it is
still there when a visitor comes back from another page by `<Link>`, and a reload or a new tab is Blood
Moon. It is never stored, so links, previews and the press kit are always Blood Moon. Every other page
stays Blood Moon, nav included: the story because it's the song's red moon, the cream pages because
they're for reading. A page wears the moon only by wrapping itself in `MoonPage`. `.rm-page` re-points the shared `--accent` and `--stone-*` tokens, so the prose classes
(`.privacy-*`, `.section-*`) take Red Moon's colours. The nav, footer, store button and phone frame
are shared, in `app/_components/brand.tsx`. The logo SVGs in `public/redmoon/` are the app's
(`scripts/derive-brand-svgs.py` on `main`): copy them, don't edit them.

## After a merge

Vercel deploys within a minute or two. Check the live site, not a preview (previews sit behind
Vercel's login, and are a different deployment):

```sh
for p in / /support /story /privacy; do
  curl -s -o /dev/null -w "%{http_code} $p\n" "https://www.redmoonpracticestudio.co.uk$p"
done
```

`/beta/14675668e46224e5773801fc` should answer `307` to `/support`, and so should `/manual` while the
manual is off the site.

Then the file that names the app, at both of its addresses. Each has to say `200` with nothing after it: a redirect
there stops practice links opening the app, and nothing else shows it.

```sh
for h in www open; do
  curl -s -o /dev/null -w "$h %{http_code} %{redirect_url}\n" "https://$h.redmoonpracticestudio.co.uk/.well-known/apple-app-site-association"
done
```

A phrase grepped in the live HTML appears twice: once in the page, once in the RSC payload. That is
normal.
