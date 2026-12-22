#!/usr/bin/env bash
# makepkg checks the .asc source with the builder's own keyring, not pacman's
# shellcheck disable=SC2154  # assigned by the PKGBUILD the entrypoint sources first
gpg --recv-keys "${validpgpkeys[@]}"
