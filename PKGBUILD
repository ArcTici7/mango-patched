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

  if ! grep -q "throttle.c" meson.build src/meson.build 2>/dev/null; then
    find . -name "meson.build" -exec grep -l "client.c" {} + | xargs sed -i "s|'src/manage/client.c'|'src/manage/client.c', 'src/manage/throttle.c'|g; s|'manage/client.c'|'manage/client.c', 'manage/throttle.c'|g"
  fi
}

pkgver() {
  cd mango
  git describe --tags --abbrev=0 | sed 's/^v//'
}

build() {
  arch-meson mango build
  meson compile -C build
}

package() {
  meson install -C build --destdir "$pkgdir"
}
