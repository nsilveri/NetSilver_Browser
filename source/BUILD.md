# NetSurf for Batocera: source and build notes

The `nsfb` binary shipped in `netsurf-batocera.tgz` is **NetSurf 3.11** (the framebuffer
frontend) with local modifications. NetSurf is licensed under the **GNU GPL v2**; this
folder provides the corresponding source changes.

## Upstream

- NetSurf: <https://www.netsurf-browser.org/> (release tarball `netsurf-all-3.11`)
- Everything outside `netsurf/frontends/framebuffer/` is unmodified upstream
  (libcss, libdom, libhubbub, libnsfb, ... are identical to the tarball).

## What the patch changes

`netsurf-3.11-framebuffer-joypad.patch` (applies with `patch -p1` to the
`netsurf-all-3.11` tree) touches 7 files in `netsurf/frontends/framebuffer/`:
`gui.c`, `framebuffer.c`, `framebuffer.h`, `clipboard.c`, `clipboard.h`, `fbtk.h`,
`fbtk/text.c`. It adds:

- gamepad control of the browser: an on-screen menu and a virtual keyboard driven by the
  joypad (F-key based helpers such as "select field", "clear field", "dump field");
- a simple `key=value` settings file, `/userdata/system/netsurf/data/settings.conf`,
  shared with the joypad menu (e.g. `homepage=`);
- clipboard and text-field tweaks needed by the virtual keyboard.

## SDL 1.2

The framebuffer frontend uses SDL 1.2. The package bundles **sdl12-compat 1.2.79**
(<https://github.com/libsdl-org/sdl12-compat>, zlib license, unmodified), which runs SDL 1.2
programs on top of SDL2 (Wayland on Batocera).

## Fonts

`res/fonts/` contains the DejaVu fonts (free license, see <https://dejavu-fonts.github.io/>).

## Building

`build-netsurf.sh` rebuilds `nsfb` from the pristine tarball plus the patch. It was run
from scratch on Ubuntu (WSL2), cross-compiling with `aarch64-linux-gnu-gcc` 15.2, and produced a
working `nsfb`: stripped, it has the same size as the shipped binary and its executable code
differs by only 2 bytes. The rest of the difference is in `.rodata` and the build-id (the
build directory path is embedded in the binary); the cause of the `.rodata` differences was not
investigated, so the build is not bit-for-bit reproducible.

Requirements (set the paths in the CONFIG block of the script):

- `aarch64-linux-gnu-gcc`, `make`, `flex`, `bison`, `perl`, `patch`.
- An **aarch64 sysroot** with headers and libraries for SDL 1.2 (sdl12-compat), freetype2, libcurl,
  openssl, libpng, libjpeg, expat and zlib. Two tweaks were applied to its pkg-config files:
  the `Requires.private` lines were removed from `libcurl.pc` and `freetype2.pc`, and an `sdl.pc`
  for sdl12-compat was added (`libSDL-1.2.so` and `usr/include/SDL`).
- **Host tools** (x86_64): `gperf`, plus host libpng headers and `libpng.so` for the build-time tools.
- sdl12-compat 1.2.79 built with CMake for aarch64 (its `libSDL-1.2.so*` is shipped next to `nsfb`).

Key build settings: `TARGET=framebuffer`, `NETSURF_FB_FRONTEND=sdl`, Duktape JavaScript on,
FreeType fonts (DejaVu), WebP/video/SVG/BMP/GIF/PDF off, serial `-j1`, and an empty `libiconv.a`
stub (glibc provides iconv).

To install: copy the stripped `nsfb` and `netsurf/frontends/framebuffer/res/` to
`/userdata/system/netsurf/` (`res/` as `res`), as the installer does.
