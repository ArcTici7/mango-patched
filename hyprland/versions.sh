#!/usr/bin/env bash
# Write ./versions (latest release of each component) and ./build-id, which
# changes when a release, a patch, the PKGBUILD or a system library changes.
set -euo pipefail
cd "$(dirname "$0")"

latest() {
  local tag
  tag=$(git ls-remote --tags --refs "https://github.com/hyprwm/$1.git" |
    sed 's#.*refs/tags/##' | grep -E '^v[0-9]+(\.[0-9]+)+$' | sort -V | tail -n1)
  [[ -n $tag ]] || { echo "no release tag found for $1" >&2; exit 1; }
  echo "$tag"
}

: >versions
for repo in Hyprland aquamarine hyprutils hyprlang hyprcursor hyprgraphics \
  hyprwire hyprwayland-scanner hyprland-protocols hyprtoolkit \
  hyprland-guiutils xdg-desktop-portal-hyprland; do
  var=${repo^^}
  tag=$(latest "$repo")
  echo "${var//-/_}=$tag" >>versions
done
echo "PKGREL=${PKGREL:-1}" >>versions

# Needs a freshly synced pacman database.
# shellcheck disable=SC2016
system=$(bash -c 'source ./PKGBUILD; printf "%s\n" "${depends[@]}"')
{
  grep -v '^PKGREL=' versions
  cat PKGBUILD patches/*.patch
  # shellcheck disable=SC2086
  LC_ALL=C pacman -Si $system | awk '/^(Name|Version) /{print $3}'
} | sha256sum | cut -d' ' -f1 >build-id
cat versions build-id
