#!/usr/bin/env bash
# Write ./versions and ./build-id. Takes the latest SwayFX release, then the
# newest scenefx and wlroots releases in the series that SwayFX release asks for.
# build-id changes when a release, a patch, the PKGBUILD or a system library does.
set -euo pipefail
cd "$(dirname "$0")"

tags() { git ls-remote --tags --refs "$1" | sed 's#.*refs/tags/##'; }

newest() { # <url> <regex>
  local tag
  tag=$(tags "$1" | grep -E "$2" | sort -V | tail -n1)
  [[ -n $tag ]] || { echo "no tag matching $2 in $1" >&2; exit 1; }
  echo "$tag"
}

swayfx=$(newest https://github.com/WillPower3309/swayfx.git '^[0-9]+(\.[0-9]+)+$')
meson=$(curl -fsSL "https://raw.githubusercontent.com/WillPower3309/swayfx/$swayfx/meson.build")

fx_series=$(sed -nE "s/.*dependency\('scenefx-([0-9]+\.[0-9]+)'.*/\1/p" <<<"$meson" | head -n1)
wlr_series=$(sed -nE "s/.*dependency\('wlroots-([0-9]+\.[0-9]+)'.*/\1/p" <<<"$meson" | head -n1)
[[ -n $fx_series && -n $wlr_series ]] ||
  { echo "could not read required versions from SwayFX $swayfx" >&2; exit 1; }

scenefx=$(newest https://github.com/wlrfx/scenefx.git "^${fx_series//./\\.}(\.[0-9]+)?$")
wlroots=$(newest https://gitlab.freedesktop.org/wlroots/wlroots.git "^${wlr_series//./\\.}\.[0-9]+$")

printf '%s\n' "SWAYFX=$swayfx" "SCENEFX=$scenefx" "WLROOTS=$wlroots" "PKGREL=${PKGREL:-1}" >versions

# Needs a freshly synced pacman database.
# shellcheck disable=SC2016
system=$(bash -c 'source ./PKGBUILD; printf "%s\n" "${depends[@]}"' | grep -vx ttf-font)
{
  grep -v '^PKGREL=' versions
  cat PKGBUILD
  shopt -s nullglob
  for p in patches/*.patch; do echo "${p##*/}"; cat "$p"; done
  # shellcheck disable=SC2086
  LC_ALL=C pacman -Si $system | awk '/^(Name|Version) /{print $3}'
} | sha256sum | cut -d' ' -f1 >build-id
cat versions build-id
