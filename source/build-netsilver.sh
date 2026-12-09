#!/bin/bash
# Rebuild nsfb (NetSilver = NetSurf 3.11 framebuffer/SDL, aarch64) from the pristine tarball + the patch.
# Usage: ./build-netsilver.sh /path/to/netsurf-all-3.11.tar.gz /path/to/netsurf-3.11-framebuffer-joypad.patch
# Verified on Ubuntu (WSL2) with aarch64-linux-gnu-gcc 15.2. Adjust the paths in the CONFIG block.
set -e
TARBALL=$(realpath "$1"); PATCH=$(realpath "$2")

# ---- CONFIG -------------------------------------------------------------------------------
W=$HOME/nsbuild                 # work directory (wiped on each run)
S=$HOME/ns/sysroot              # aarch64 sysroot: headers + libs for SDL(1.2 via sdl12-compat), freetype2, curl, openssl, png, jpeg, expat, zlib
HOST_TOOLS=$HOME/ns/host        # x86_64 helper tools: gperf in usr/bin, host libpng headers in usr/include, libpng symlinks in lib/
# ---------------------------------------------------------------------------------------------
# Sysroot notes: 'Requires.private' lines were removed from libcurl.pc and freetype2.pc, and an
# sdl.pc pointing at sdl12-compat (libSDL-1.2.so + headers in usr/include/SDL) was added.
L=$S/usr/lib/aarch64-linux-gnu

if [ -z "$RESUME" ]; then
  rm -rf "$W"; mkdir -p "$W"; cd "$W"
  tar xzf "$TARBALL"; cd netsurf-all-3.11
  patch -p1 < "$PATCH"
fi
cd "$W/netsurf-all-3.11"
I=$PWD/inst-framebuffer

export PATH=$HOST_TOOLS/usr/bin:$PATH
export PKG_CONFIG_SYSROOT_DIR=$S PKG_CONFIG_LIBDIR=$L/pkgconfig:$S/usr/lib/pkgconfig:$S/usr/share/pkgconfig
export PKG_CONFIG_PATH=$I/lib/pkgconfig
export CFLAGS="-I$I/include -idirafter $S/usr/include -idirafter $S/usr/include/aarch64-linux-gnu -idirafter $S/usr/include/freetype2 -O2"
export LDFLAGS="-L$I/lib -L$L -Wl,-rpath-link,$L -Wl,--allow-shlib-undefined"
export BUILD_CFLAGS="-O2 -I$HOST_TOOLS/usr/include -I$HOST_TOOLS/usr/include/x86_64-linux-gnu" BUILD_LDFLAGS="-L$HOST_TOOLS/lib" BUILD_CC=gcc

# empty libiconv stub: the framebuffer link line asks for -liconv, glibc provides iconv itself
mkdir -p "$I/lib"; [ -f "$I/lib/libiconv.a" ] || printf '!<arch>\n' > "$I/lib/libiconv.a"

# serial build (-j1): the library phase races when parallel
make CC=aarch64-linux-gnu-gcc TARGET=framebuffer HOST=aarch64-linux-gnu -j1 \
  BUILD_LIBPNG_CFLAGS="-I$HOST_TOOLS/usr/include" BUILD_LIBPNG_LDFLAGS="-L$HOST_TOOLS/lib -lpng" \
  NETSURF_USE_DUKTAPE=YES NETSURF_USE_JS=YES NETSURF_USE_MOZJS=NO \
  NETSURF_FB_FRONTEND=sdl NETSURF_FB_FONTLIB=freetype \
  NETSURF_FB_FONTPATH=/usr/share/fonts/dejavu:/userdata/system/netsilver/res/fonts:/usr/share/fonts/truetype/dejavu \
  NETSURF_FB_FONT_CURSIVE=DejaVuSerif.ttf NETSURF_FB_FONT_FANTASY=DejaVuSans-Bold.ttf \
  NETSURF_USE_WEBP=NO NETSURF_USE_VIDEO=NO NETSURF_USE_RSVG=NO NETSURF_USE_NSSVG=NO NETSURF_USE_BMP=NO \
  NETSURF_USE_GIF=NO NETSURF_USE_HARU_PDF=NO NETSURF_USE_LIBICONV_PLUG=NO

aarch64-linux-gnu-strip -o "$W/nsfb" netsurf/nsfb
echo "Done: $W/nsfb  (resources: $W/netsurf-all-3.11/netsurf/frontends/framebuffer/res)"
