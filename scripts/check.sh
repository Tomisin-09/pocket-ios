#!/bin/sh
# The site's check. CI runs it on every pull request into `site` and every push to it
# (.github/workflows/site.yml), and scripts/pre-push.sh runs it before a push leaves this machine.
#
#   1. The build: TypeScript, every page rendered, and the manual's own checks (a link to a page that
#      doesn't exist or an #anchor that names no heading fails it — ADR 0217 D3).
#   2. Joined words in the rendered HTML: `</strong>—` where the source had `</strong> —`. JSX eats a
#      space before a line break, and on the same line before an HTML entity, so write the character
#      (—) rather than the entity (&mdash;). The class names what is WRONG after a closing tag.
#   3. Red Moon, never Pocket: `Pocket` is the app's internal target name, never a name it goes by
#      (the same rule the app repo's SwiftLint enforces on Swift).
#   4. Practice links (ADR 0392 on `main`): what the page reads out of one, against the words the app was built
#      with and a link the app made. It runs first, since it takes a second and needs no build. Then, on the
#      built pages, that none of them names an address of its own: an app that swaps a link for its canonical
#      address would drop the practice after the `#`.
#   5. The second address, `open.` (ADR 0411 on `main`): the built site is served here and asked for at both. The file
#      that names the app has to answer at each with no redirect in front of it, or links stop opening the app.
#
# Both scans read the rendered pages, so each first checks there are pages to read: a scan over
# nothing passes.
set -eu
cd "$(dirname "$0")/.."

node --test scripts/practice-link.test.mjs

npm run build

OUT=.next/server/app
RENDERED=$(find "$OUT" -name '*.html' | wc -l | tr -d ' ')
if [ "$RENDERED" -lt 20 ]; then
  echo "check: only $RENDERED rendered pages under $OUT; the scans below would prove nothing." >&2
  exit 1
fi

JOINED=$(grep -rhoE '</(strong|em|code|a)>[A-Za-z0-9—–(]' "$OUT" --include='*.html' || true)
if [ -n "$JOINED" ]; then
  echo "check: words joined to the tag before them (a space lost to a line break or an entity):" >&2
  grep -rnoE '.{0,40}</(strong|em|code|a)>[A-Za-z0-9—–(].{0,20}' "$OUT" --include='*.html' >&2 || true
  exit 1
fi

NAMED=$(grep -rlw 'Pocket' "$OUT" --include='*.html' || true)
if [ -n "$NAMED" ]; then
  echo "check: user-facing copy says Pocket; the app is Red Moon:" >&2
  echo "$NAMED" >&2
  exit 1
fi

for KIND in r e s c p t m; do
  if [ ! -f "$OUT/$KIND.html" ]; then
    echo "check: /$KIND, where a practice link opens, wasn't built." >&2
    exit 1
  fi
  if grep -qE 'rel="canonical"|property="og:url"' "$OUT/$KIND.html"; then
    echo "check: /$KIND names an address of its own, and a link swapped for it would lose its practice." >&2
    exit 1
  fi
done

node --test scripts/open-address.test.mjs

echo "check: built; $RENDERED pages scanned, no joined words, no 'Pocket'; practice links read, their pages and both addresses checked."
