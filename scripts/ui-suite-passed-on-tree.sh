#!/bin/sh
# Has the whole UI suite already passed on this exact tree? (ADR 0377)
#
#   scripts/ui-suite-passed-on-tree.sh <tree-sha> [<owner/repo>]
#
# Prints the URL of a CI run that ran the whole suite (`PocketUI`, the job named
# `UI tests`) on a commit with this tree and passed, or prints nothing. CI's
# `scope` job asks it on a push to `main`: a squash merge of a branch that was up
# to date has the tree the branch's dispatched run already tested, and running
# the suite again tests nothing new (ADR 0294 made the same argument for the
# required job).
#
# What counts, and why:
# - **Manual dispatches only** (`gh workflow run CI --ref <branch>`). A push to
#   `main` can itself be answered by this script, so counting one as proof could
#   chain a skip on a skip with no suite at the root. A dispatch always runs it.
# - **The run concluded `success`**, and its `UI tests` job's `Build & UI test`
#   step did. The job name rules out the PR smoke (`UI smoke`); the step rules out
#   a job that reported green without running the suite.
# - **The tree, not the commit.** The merge commit is new; its tree is not.
#
# Silent on any doubt: no match, an API error, or a field that isn't there all
# print nothing, and the caller runs the suite. The cost of a needless run is an
# hour and a half; the cost of a wrongly skipped one is a gate that lies.

set -eu

TREE="${1:-}"
REPO="${2:-${GITHUB_REPOSITORY:-}}"
[ -n "$TREE" ] || { echo "usage: $0 <tree-sha> [owner/repo]" >&2; exit 2; }
[ -n "$REPO" ] || REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)

RUNS=$(gh api "repos/$REPO/actions/workflows/ci.yml/runs?event=workflow_dispatch&status=success&per_page=100" \
  --jq ".workflow_runs[] | select(.head_commit.tree_id == \"$TREE\") | .id")

for RUN in $RUNS; do
  RAN=$(gh api "repos/$REPO/actions/runs/$RUN/jobs" \
    --jq '[.jobs[] | select(.name == "UI tests") | .steps[]
           | select(.name == "Build & UI test" and .conclusion == "success")] | length')
  if [ "$RAN" -gt 0 ]; then
    gh api "repos/$REPO/actions/runs/$RUN" --jq .html_url
    exit 0
  fi
done
