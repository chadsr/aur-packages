#!/usr/bin/env bash
set -euo pipefail

pkgdir="${1:-}"
if [[ -z "$pkgdir" ]]; then
	echo "usage: $0 <pkgdir>" >&2
	exit 2
fi

pkgbuild="${pkgdir}/PKGBUILD"
pkgver=$(sed -nE 's/^pkgver=([^ ]+).*/\1/p' "$pkgbuild")
[[ -n "$pkgver" ]] || {
	echo "could not find pkgver in $pkgbuild" >&2
	exit 1
}

release=$(curl -fsSL \
	-H "Authorization: Bearer ${GITHUB_TOKEN:?GITHUB_TOKEN is required}" \
	"https://api.github.com/repos/CrealityOfficial/CrealityPrint/releases/tags/v${pkgver}")

prefix="CrealityPrint-V${pkgver}."
suffix="-x86_64-Release.AppImage"
asset_name=$(jq -er --arg prefix "$prefix" --arg suffix "$suffix" '
	[.assets[] | select(.name | startswith($prefix) and endswith($suffix))]
	| if length > 0 then max_by(.created_at).name else error("no matching x86_64 AppImage") end
' <<<"$release")
build_id="${asset_name#"$prefix"}"
build_id="${build_id%"$suffix"}"
[[ "$build_id" =~ ^[0-9]+$ ]] || {
	echo "invalid build ID in asset name: $asset_name" >&2
	exit 1
}

if ! grep -qE '^_build_id=[0-9]+$' "$pkgbuild"; then
	echo "could not find _build_id in $pkgbuild" >&2
	exit 1
fi
sed -i -E "s/^_build_id=[0-9]+$/_build_id=${build_id}/" "$pkgbuild"
echo "Updated Creality Print build ID to $build_id for v$pkgver"
