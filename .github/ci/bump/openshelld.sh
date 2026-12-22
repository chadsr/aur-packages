#!/usr/bin/env bash
set -euo pipefail

# usage: openshelld.sh <pkgdir>
# copy the pins upstream's packaging repo locked for v$pkgver
pkgbuild=$1/PKGBUILD
pkgver=$(awk '/^pkgver=/{sub(/^pkgver=/,""); print $1; exit}' "$pkgbuild")
ver=$(sed -E 's/^([0-9.]*[0-9])([a-z].*)$/\1-\2/' <<<"$pkgver")
raw=https://raw.githubusercontent.com/ai-openshell
src=$raw/packages/v$ver

pin() {
	[[ -n $2 && $2 != null ]] || {
		echo "openshelld bump: $1 not found upstream" >&2
		exit 1
	}
	sed -i "s/^$1=.*/$1=$2/" "$pkgbuild"
}

# until upstream tags each version, the moving prereleases tag names the commit
if ! curl -fsSL "$src/flake.lock" >/dev/null; then
	auth=()
	[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
	rev=$(curl -fsSL "${auth[@]}" https://api.github.com/repos/ai-openshell/packages/commits/prereleases | jq -r .sha)
	src=$raw/packages/$rev
	pin _packages_rev "$rev"
fi
pin _umoci_ver "$(curl -fsSL "$raw/desktop/v$ver/crates/openshell-driver-vm/runtime/pins.env" | grep -oP 'UMOCI_VERSION:-v\K[^"}]+')"
