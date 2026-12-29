#!/usr/bin/env bash
# Write ./versions (latest Umbriel release) and ./build-id, which changes when
# the release, a patch, the PKGBUILD or a system library changes.
set -euo pipefail
cd "$(dirname "$0")"

tag=$(git ls-remote --tags --refs https://github.com/noctalia-dev/umbriel.git |
  sed 's#.*refs/tags/##' | grep -E '^v[0-9]+(\.[0-9]+)+$' | sort -V | tail -n1)
[[ -n $tag ]] || { echo "no release tag found" >&2; exit 1; }
printf 'UMBRIEL=%s\nPKGREL=%s\n' "$tag" "${PKGREL:-1}" >versions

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
