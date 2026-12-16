#!/usr/bin/env bash
# desktop has no releases: pkgver comes from the commit date
exec "$(dirname "$0")/_commit-pkgver.sh" "$1"
