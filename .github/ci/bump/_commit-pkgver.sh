#!/usr/bin/env bash
set -euo pipefail

# usage: _commit-pkgver.sh <pkgdir>
# Rewrites pkgver to 0.0.0.r<commit date>.<short sha> from the _commit pin in <pkgdir>/PKGBUILD.
pkgdir=$1

pkgbuild="$pkgdir/PKGBUILD"
repo=$(sed -nE "s|^url=['\"]https://github.com/([^'\"]+)['\"]|\1|p" "$pkgbuild")
commit=$(awk '/^_commit=/{sub(/^_commit=/,""); print $1; exit}' "$pkgbuild")
auth=()
[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
read -r sha date < <(curl -fsSL "${auth[@]}" \
	"https://api.github.com/repos/$repo/commits/$commit" |
	jq -r '[.sha, (.commit.committer.date | split("T")[0] | gsub("-"; ""))] | join(" ")') || true
[[ $sha == "$commit" ]] || {
	echo "commit-pkgver: no commit $commit at $repo" >&2
	exit 1
}
sed -i "s/^pkgver=.*/pkgver=0.0.0.r${date}.${sha:0:12}/" "$pkgbuild"
