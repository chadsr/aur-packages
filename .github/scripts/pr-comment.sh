#!/usr/bin/env bash
set -euo pipefail

# Upserts one PR comment per <marker>; deletes it once <file> is empty.
# No-op without PR_NUMBER.
[[ $# -eq 2 ]] || {
	echo "Usage: $0 <marker> <file>" >&2; exit 2
}
[[ -n "${PR_NUMBER:-}" ]] || exit 0

api="repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments"
id=$(gh api "$api" --paginate -q ".[] | select(.body | startswith(\"$1\")).id")
# edit/delete are keyed by comment id, not issue
comment="repos/$GITHUB_REPOSITORY/issues/comments/$id"
body="$1
$(cat "$2")"

if [[ ! -s $2 ]]; then
	if [[ -n $id ]]; then gh api -X DELETE "$comment"; fi
elif [[ -n $id ]]; then
	gh api -X PATCH "$comment" -f body="$body"
else
	gh api -X POST "$api" -f body="$body"
fi
