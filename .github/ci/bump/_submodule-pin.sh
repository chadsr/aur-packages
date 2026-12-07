#!/usr/bin/env bash
set -euo pipefail

# usage: _submodule-pin.sh <pkgdir> <submodule path> <PKGBUILD variable>
# Rewrites <variable> to the commit <submodule path> is pinned to in the upstream
# repo (url=) at tag v$pkgver.
pkgdir=$1
path=$2
var=$3

pkgbuild="$pkgdir/PKGBUILD"
repo=$(sed -nE "s|^url=['\"]https://github.com/([^'\"]+)['\"]|\1|p" "$pkgbuild")
pkgver=$(awk '/^pkgver=/{sub(/^pkgver=/,""); print $1; exit}' "$pkgbuild")
auth=()
[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
sha=$(curl -fsSL "${auth[@]}" \
	"https://api.github.com/repos/$repo/contents/$path?ref=v$pkgver" | jq -r .sha)
[[ $sha =~ ^[0-9a-f]{40}$ ]] || {
	echo "submodule-pin: no $path pin at $repo v$pkgver" >&2
	exit 1
}
sed -i "s/^$var=.*/$var=$sha/" "$pkgbuild"
