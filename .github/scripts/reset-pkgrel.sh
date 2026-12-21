#!/usr/bin/env bash
set -euo pipefail

pkgdir="${1:-}"
base_sha="${2:-}"

if [[ -z "$pkgdir" ]]; then
	echo "usage: $0 <pkgdir> [base-sha]" >&2
	exit 2
fi

pkgbuild="${pkgdir}/PKGBUILD"

if [ ! -f "$pkgbuild" ]; then
	echo "reset-pkgrel: ${pkgbuild} not found" >&2
	exit 1
fi

new_pkgver=$(awk '/^pkgver=/{sub(/^pkgver=/,""); print $1; exit}' "$pkgbuild")
new_commit=$(awk '/^_commit=/{sub(/^_commit=/,""); print $1; exit}' "$pkgbuild")
new_vars=$(awk '/^_[a-zA-Z0-9_]+=/{sub(/[[:space:]]+#.*/, ""); print}' "$pkgbuild")
new_pkgrel=$(awk '/^pkgrel=/{sub(/^pkgrel=/,""); print; exit}' "$pkgbuild")

if [[ -z "$base_sha" ]]; then
	echo "no base sha given; leaving pkgrel unchanged"
	exit 0
fi

if base_pkgbuild=$(git show "${base_sha}:${pkgbuild}" 2>/dev/null); then
	old_pkgver=$(printf '%s\n' "$base_pkgbuild" | awk '/^pkgver=/{sub(/^pkgver=/,""); print $1; exit}')
	old_commit=$(printf '%s\n' "$base_pkgbuild" | awk '/^_commit=/{sub(/^_commit=/,""); print $1; exit}')
	old_vars=$(printf '%s\n' "$base_pkgbuild" | awk '/^_[a-zA-Z0-9_]+=/{sub(/[[:space:]]+#.*/, ""); print}')
	old_pkgrel=$(printf '%s\n' "$base_pkgbuild" | awk '/^pkgrel=/{sub(/^pkgrel=/,""); print; exit}')
else
	old_pkgver=""
	old_commit=""
	old_vars=""
	old_pkgrel=""
fi

if [[ -z "$old_pkgver" ]]; then
	echo "no base PKGBUILD at ${base_sha}; leaving pkgrel unchanged"
elif [ "$old_pkgver" != "$new_pkgver" ] || [ "$old_commit" != "$new_commit" ]; then
	sed -i 's/^pkgrel=.*/pkgrel=1/' "$pkgbuild"
	echo "version changed (${old_pkgver} -> ${new_pkgver}${old_commit:+, _commit ${old_commit:0:12} -> ${new_commit:0:12}}): reset pkgrel to 1"
	echo "version_bumped=true" >>"${GITHUB_OUTPUT:-/dev/null}"
elif [ "$old_vars" != "$new_vars" ] && [ "$old_pkgrel" = "$new_pkgrel" ]; then
	# a changed custom variable alters the build, so it is a rebuild, not a new version
	names=$(comm -3 <(printf '%s\n' "$old_vars" | sort) <(printf '%s\n' "$new_vars" | sort) | tr -d '\t' | cut -d= -f1 | sort -u | paste -sd, -)
	sed -i "s/^pkgrel=.*/pkgrel=$((old_pkgrel + 1))/" "$pkgbuild"
	echo "custom variable changed (${names}): pkgrel ${old_pkgrel} -> $((old_pkgrel + 1))"
else
	echo "pkgver unchanged (${new_pkgver}); leaving pkgrel"
fi
