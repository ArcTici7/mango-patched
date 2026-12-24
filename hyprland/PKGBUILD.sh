# Hyprland and its Hypr libraries, built together and installed privately under
# /opt/hyprland-patched. Stock Hyprland can stay installed next to it.
# Component versions come from ./versions, which the workflow generates.
source "$(dirname "${BASH_SOURCE[0]}")/versions"

pkgname=hyprland-patched
pkgver=${HYPRLAND#v}
pkgrel=${PKGREL}
pkgdesc="Hyprland, portal and dialogs with bundled Hypr libraries, patched"
arch=('x86_64')
url="https://github.com/hyprwm/Hyprland"
license=('BSD-3-Clause')
options=('!debug' '!lto')
# The portal's service files live in /usr, so it replaces the stock package.
provides=('xdg-desktop-portal-hyprland')
conflicts=('xdg-desktop-portal-hyprland')

# System libraries only. The Hypr libraries are inside the package.
depends=(
  cairo file gcc-libs giflib glib2 glibc glslang hwdata lcms2 libcanberra
  libdisplay-info libdrm libei libffi libglvnd libheif libinput libjpeg-turbo
  libjxl libpng librsvg libwebp libx11 libxcb libxcomposite libxcursor
  libxfixes libxkbcommon libxrender libzip lua mesa muparser pango pixman
  pugixml re2 readline seatd systemd-libs tomlplusplus util-linux-libs wayland
  abseil-cpp iniparser pipewire sdbus-cpp xdg-desktop-portal
  wayland-protocols xcb-proto xcb-util xcb-util-errors xcb-util-image
  xcb-util-keysyms xcb-util-renderutil xcb-util-wm xorg-xwayland
)
makedepends=(cmake git glaze ninja pkgconf python xorgproto)
optdepends=(
  'uwsm: for the uwsm session entry'
)

_prefix=/opt/hyprland-patched
# Build order matters: each one may need those before it.
_libs=(hyprwayland-scanner hyprland-protocols hyprutils hyprlang hyprcursor
       hyprgraphics hyprwire aquamarine)
# Built after Hyprland.
_extras=(hyprtoolkit hyprland-guiutils xdg-desktop-portal-hyprland)

source=(
  "hyprwayland-scanner::git+https://github.com/hyprwm/hyprwayland-scanner.git#tag=$HYPRWAYLAND_SCANNER"
  "hyprland-protocols::git+https://github.com/hyprwm/hyprland-protocols.git#tag=$HYPRLAND_PROTOCOLS"
  "hyprutils::git+https://github.com/hyprwm/hyprutils.git#tag=$HYPRUTILS"
  "hyprlang::git+https://github.com/hyprwm/hyprlang.git#tag=$HYPRLANG"
  "hyprcursor::git+https://github.com/hyprwm/hyprcursor.git#tag=$HYPRCURSOR"
  "hyprgraphics::git+https://github.com/hyprwm/hyprgraphics.git#tag=$HYPRGRAPHICS"
  "hyprwire::git+https://github.com/hyprwm/hyprwire.git#tag=$HYPRWIRE"
  "aquamarine::git+https://github.com/hyprwm/aquamarine.git#tag=$AQUAMARINE"
  "Hyprland::git+https://github.com/hyprwm/Hyprland.git#tag=$HYPRLAND"
  "hyprtoolkit::git+https://github.com/hyprwm/hyprtoolkit.git#tag=$HYPRTOOLKIT"
  "hyprland-guiutils::git+https://github.com/hyprwm/hyprland-guiutils.git#tag=$HYPRLAND_GUIUTILS"
  "xdg-desktop-portal-hyprland::git+https://github.com/hyprwm/xdg-desktop-portal-hyprland.git#tag=$XDG_DESKTOP_PORTAL_HYPRLAND"
)
sha256sums=(SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP)

prepare() {
  git -C aquamarine apply "$startdir/patches/aquamarine-async-modeset.patch"
  git -C Hyprland apply "$startdir/patches/hyprland-max-fps.patch"
  git -C Hyprland submodule update --init --recursive
  # Upstream fix for hyprtoolkit v0.8.0 under GCC 16 (hyprwm/hyprtoolkit#219).
  sed -i 's/std::expected<SPixelBuffer,/std::expected<Hyprtoolkit::SPixelBuffer,/' \
    hyprtoolkit/src/screencopy/WaylandScreencopyFrame.cpp
}

build() {
  # Avoid runner-specific CPU instructions (e.g. AVX-512) from -march=native.
  export CFLAGS="${CFLAGS//-march=native/} -march=x86-64-v3"
  export CXXFLAGS="${CXXFLAGS//-march=native/} -march=x86-64-v3"

  # Libraries are installed into the prefix as they're built, so later ones link
  # to them. It must be writable; the workflow creates it in a fresh container.
  export PATH="$_prefix/bin:$PATH"
  export PKG_CONFIG_PATH="$_prefix/lib/pkgconfig:$_prefix/share/pkgconfig"
  export CMAKE_PREFIX_PATH="$_prefix"

  local name
  for name in "${_libs[@]}" Hyprland "${_extras[@]}"; do
    msg2 "Building $name"
    cmake -S "$name" -B "$name/build" -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX="$_prefix" \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DCMAKE_INSTALL_RPATH="$_prefix/lib" \
      -DBUILD_TESTING=OFF \
      -DNO_HYPRPM=true
    cmake --build "$name/build"
    cmake --install "$name/build"
  done
}

package() {
  mkdir -p "$pkgdir/opt"
  cp -a "$_prefix" "$pkgdir/opt/"

  # Named start-hyprland so uwsm treats it like the stock one.
  install -Dm755 /dev/stdin "$pkgdir$_prefix/session/start-hyprland" <<WRAP
#!/bin/sh
export PATH="$_prefix/bin:\$PATH"
exec $_prefix/bin/start-hyprland --path $_prefix/bin/Hyprland "\$@"
WRAP

  # The system only finds portal files under /usr.
  local file
  for file in share/xdg-desktop-portal/portals/hyprland.portal \
    share/dbus-1/services/org.freedesktop.impl.portal.desktop.hyprland.service \
    lib/systemd/user/xdg-desktop-portal-hyprland.service; do
    install -Dm644 "$_prefix/$file" "$pkgdir/usr/$file"
  done
  # So the portal can find the bundled share picker.
  sed -i "/^\[Service\]/a Environment=PATH=$_prefix/bin:/usr/local/bin:/usr/bin" \
    "$pkgdir/usr/lib/systemd/user/xdg-desktop-portal-hyprland.service"

  local sessions="$pkgdir/usr/share/wayland-sessions"
  install -Dm644 /dev/stdin "$sessions/hyprland-patched.desktop" <<ENTRY
[Desktop Entry]
Name=Hyprland (patched)
Exec=$_prefix/session/start-hyprland
Type=Application
DesktopNames=Hyprland
ENTRY
  install -Dm644 /dev/stdin "$sessions/hyprland-patched-uwsm.desktop" <<ENTRY
[Desktop Entry]
Name=Hyprland (patched, uwsm)
Exec=uwsm start -e -D Hyprland -- $_prefix/session/start-hyprland
TryExec=uwsm
Type=Application
DesktopNames=Hyprland
ENTRY
}