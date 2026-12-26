#!/bin/sh
# Are main's UI jobs green? The release rule from ADR 0255, as a check.
#
#   scripts/main-ui-green.sh
#
# Since ADR 0255 the UI tests run in their own CI job, `UI tests`, which is not a
# required check, and since ADR 0294 the whole suite runs on pushes to `main` only: a
# pull request runs a smoke, under the name `UI smoke`. So nothing stops a red suite
# reaching `main`, and the rule is **no release build until main's UI jobs are green**.
# This is the check `/ready-to-ship` runs before an archive. Exits 0 only when it passes.
#
# There are two of them since ADR 0413: the App Store's build is for the iPad as well, so
# `iPad smoke` has to have passed on `main` too. An iPhone pass never counts for the iPad.
#
# For each it walks back from main's head to the newest commit whose job actually ran,
# because a docs-only commit skips the jobs, and the code at the head is the code that
# commit tested. That run must have passed. A cancelled, failed, timed-out or
# still-running result is not green; push again or re-run it. So is no answer from GitHub.
#
# Since ADR 0377 a green `UI tests` on main may not have run the suite itself: when a
# dispatched run already passed it on the commit's exact tree, the job names that run
# (in its log and summary) and reports success. Either way, green means that tree
# passed the whole suite.

set -eu

git fetch -q origin main
REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)

# green <the job's name>
green() {
  QUERY=$(echo "$1" | sed 's/ /%20/g')
  for SHA in $(git rev-list --max-count=30 origin/main); do
    SUBJECT=$(git log -1 --format='%h %s' "$SHA")
    RESULT=$(gh api "repos/$REPO/commits/$SHA/check-runs?check_name=$QUERY" \
      --jq '[.check_runs[] | .conclusion // .status] | first // "none"') || RESULT="unknown: GitHub didn't answer"
    case "$RESULT" in
      skipped) continue ;;   # docs-only: the commit below it tested the same code
      none) continue ;;      # no such job: a commit from before it, or CI never ran
      success)
        echo "✅ $1: green on main, on $SUBJECT"
        return 0 ;;
      *)
        echo "❌ $1: '$RESULT' on main, on $SUBJECT"
        echo "   No release build until it passes (ADR 0255)."
        return 1 ;;
    esac
  done
  echo "❌ $1: no result in main's last 30 commits. No release build until it passes there (ADR 0255)."
  return 1
}

STATUS=0
green "UI tests" || STATUS=1
green "iPad smoke" || STATUS=1
exit $STATUS
