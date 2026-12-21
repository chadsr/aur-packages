#!/usr/bin/env bash
set -euo pipefail

# usage: openshell-vm-kernel.sh <pkgdir>
# copy the sandbox-kernels rev upstream's packaging repo locks
pkgbuild=$1/PKGBUILD
auth=()
[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
api=https://api.github.com/repos/ai-openshell/packages
rev=$(curl -fsSL "${auth[@]}" "$api/commits/prereleases" | jq -r .sha)
lock=$(curl -fsSL "https://raw.githubusercontent.com/ai-openshell/packages/$rev/flake.lock")
kernels=$(jq -r '.nodes["sandbox-kernels"].locked.rev' <<<"$lock")
locked=$(jq -r '.nodes["sandbox-kernels"].locked.lastModified' <<<"$lock")
[[ $kernels =~ ^[0-9a-f]{40}$ && $locked =~ ^[0-9]+$ ]] || {
	echo "openshell-vm-kernel bump: sandbox-kernels not locked upstream" >&2
	exit 1
}
# the hash, and the lock time Renovate compares by
sed -i -E "s/^(_kernels_rev=)[0-9a-f]+/\1$kernels/; s/(currentValue=)[0-9]+/\1$locked/" "$pkgbuild"
