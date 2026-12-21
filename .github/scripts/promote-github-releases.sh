#!/usr/bin/env bash
set -euo pipefail

pkgdir="${1:-}"

if [[ -z "$pkgdir" ]]; then
	echo "usage: $0 <pkgdir>" >&2
	exit 2
fi

pkgbuild="${pkgdir}/PKGBUILD"
dep=$(sed -nE 's|^pkgver=[^ ]+ # renovate: datasource=github-tags depName=(\S+).*$|\1|p' "$pkgbuild")
pkgver=$(awk '/^pkgver=/{sub(/^pkgver=/,""); print $1; exit}' "$pkgbuild")
[[ $dep =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || exit 0
tag="${pkgver//_/-}"

released() {
	curl -fsSL -o /dev/null -H "Authorization: Bearer $GITHUB_TOKEN" "https://api.github.com/repos/$dep/releases/tags/$1"
}

# no Release under v<tag> or <tag> (or the lookup failed): stay on tags
released "v$tag" || released "$tag" || exit 0
echo "Release published for $dep $tag: following github-releases from now on"
sed -i -E '/^pkgver=[^ ]+ # renovate: datasource=github-tags depName=/s/datasource=github-tags/datasource=github-releases/' "$pkgbuild"
