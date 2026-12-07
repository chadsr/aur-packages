#!/usr/bin/env bash
# herdr vendors ghostty as a git submodule: keep the tarball on the pin at tag v$pkgver
exec "$(dirname "$0")/_submodule-pin.sh" "$1" vendor/ghostty _ghostty_sha1
