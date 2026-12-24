pkgname=mangowm-patched
pkgver=0.19.19
pkgrel=1
pkgdesc="MangoWM (latest release tag) with unfocused max_fps buffer pacing patch"
arch=('x86_64')
url="https://github.com/mangowm/mango"
license=('GPL-3.0-or-later')
depends=(
  'cairo' 'cjson' 'glib2' 'glibc' 'libdisplay-info' 'libdrm'
  'libinput' 'libliftoff' 'libxcb' 'libxkbcommon' 'pango'
  'pcre2' 'pixman' 'scenefx' 'seatd' 'wayland'
  'wlroots0.20' 'xcb-util-wm' 'xorg-xwayland'
)
makedepends=('git' 'meson' 'ninja' 'wayland-protocols')
provides=('mangowm')
conflicts=('mangowm')
source=(
  "git+https://github.com/mangowm/mango.git"
  "max_fps.patch"
)
sha256sums=('SKIP' 'SKIP')

prepare() {
  cd mango
  LATEST_TAG=$(git describe --tags --abbrev=0)
  git checkout "$LATEST_TAG"
  patch -Np1 -i "$srcdir/max_fps.patch"
}

pkgver() {
  cd mango
  git describe --tags --abbrev=0 | sed 's/^v//'
}

build() {
  # Avoid runner-specific CPU instructions (e.g. AVX-512) from -march=native.
  export CFLAGS="${CFLAGS//-march=native/} -march=x86-64-v3"
  export CXXFLAGS="${CXXFLAGS//-march=native/} -march=x86-64-v3"

  arch-meson mango build
  meson compile -C build
}

package() {
  meson install -C build --destdir "$pkgdir"
}
