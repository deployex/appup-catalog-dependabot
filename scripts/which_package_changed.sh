#!/bin/bash
# Prints which single packages/<library>/ directory changed between two
# commits, or fails if it's not exactly one. Every appup-on-bump PR here is
# expected to touch one isolated package, never more than one - each has its
# own mix.exs/mix.lock with no shared state across packages, so there is no
# single build that could make sense of more than one changing at once.
set -euo pipefail

base="$1"
head="$2"

changed=$(git diff --name-only "$base" "$head" -- 'packages/*/mix.exs' 'packages/*/mix.lock' |
  sed -E 's#^(packages/[^/]+)/.*#\1#' | sort -u)
count=$(printf '%s\n' "$changed" | grep -c . || true)

if [ "$count" -ne 1 ]; then
  echo "::error title=Expected exactly one package to change::Found: ${changed:-none}. Each PR here is expected to touch exactly one packages/<library>/ project - split a multi-package change into separate PRs." >&2
  exit 1
fi

echo "$changed"
