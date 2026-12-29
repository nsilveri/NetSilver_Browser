# NetSilver for Batocera: source and build notes

**NetSilver** is a modified build of **NetSurf 3.11** (the framebuffer frontend). The `nsfb`
binary shipped in `netsilver-batocera.tgz` is that build. NetSurf is licensed under the
**GNU GPL v2**; this folder provides the corresponding source changes. NetSilver is not
an official NetSurf release and is not endorsed by the NetSurf project; the engine, its name
and the `about:` pages remain credited to NetSurf.

Names kept from upstream on purpose: the `nsfb` binary, the hidden `.netsurf/` configuration
folder inside the data directory, the `NETSURFRES` / `NETSURF_DOWNLOAD_DIR` environment variables and
the browser's user-agent string.

## Upstream

- NetSurf: <https://www.netsurf-browser.org/> (release tarball `netsurf-all-3.11`)
- Everything outside `netsurf/frontends/framebuffer/` is unmodified upstream
  (libcss, libdom, libhubbub, libnsfb, ... are identical to the tarball).

## What the patch changes

`netsurf-3.11-framebuffer-joypad.patch` (applies with `patch -p1` to the
`netsurf-all-3.11` tree) touches 9 files in `netsurf/frontends/framebuffer/`
and adds `rompatch.c` and `rompatch.h`:
`Makefile`, `gui.c`, `framebuffer.c`, `framebuffer.h`, `clipboard.c`, `clipboard.h`, `fbtk.h`,
`fbtk/text.c`, `fbtk/scroll.c`. It adds:

- gamepad control of the browser: an on-screen menu and a virtual keyboard driven by the
  joypad (F-key based helpers such as "select field", "clear field", "dump field");
- configurable navigation buttons (`pad_<action>=<button|none>`, see below);
- a hints strip under the status bar, like the EmulationStation help bar;
- an interface language setting (Italian, English, Spanish, French, German);
- a redesigned toolbar: vector icons drawn at any size, a rounded URL field, a ring throbber
  and rounded scrollbars, coloured by the selected theme;
- a simple `key=value` settings file, `/userdata/system/netsilver/data/settings.conf`,
  shared with the joypad menu (e.g. `homepage=`); the directory can be overridden at build
  time with `-DNSFB_DATA_DIR=\"...\"` (used for a local preview build);
- download handling: finished downloads are sorted into `/userdata/roms/<system>/` by extension (rules in
  `data/download_rules.conf`), zips are extracted with `unzip` first, and the joypad menu has a rules editor
  (Settings > Download rules) with a folder picker (browse the roms directory and its sub-folders, or create a new one)
  and a list of the formats no rule recognised (files from a zip that no rule matched are kept in `downloads/unsorted/`;
  from that list they can get a rule or just be moved once) (`data/download_unknown.tsv`, with
  `data/download_ignore.conf` for the ones the user dismissed);
- over-the-air updates: Settings > Updates runs `update.sh` (from `tools/`, installed next to `nsfb`), which checks the
  latest GitHub Release, verifies its SHA-256, installs it keeping the previous version for a rollback, and reports in
  `update/status`; the browser only shows that status and closes after an update (see `RELEASING.md`);
- a ROM patcher (Menu > Patch ROM): `rompatch.c` applies IPS, BPS and UPS patches (format detected from the contents, every
  offset bounds-checked, 128 MB limit) and reads patches and ROMs straight from zips (zlib). The page in `gui.c` compares the
  CRC-32 of the base ROM with the one in the patch; for IPS it looks for the ROM's CRC-32, MD5 or SHA-1 (OpenSSL) in the texts of the
  patch's zip. The result is a new file next to the ROM; downloaded zips with patches are kept in `downloads/patches/`.
  Its name can be typed before applying, and changed later from the previous patches (the history follows; saves are not renamed).
  What was used is remembered in `data/patch_history.tsv` (base ROM, its CRC-32, patch, name in the zip, ROM created, copy of the base ROM; 100 at most) and
  `data/patch_roms.tsv` (base ROMs, 20 at most), to find the base ROM again when a patch is updated. Copies of
  the base ROMs are kept in `base_roms/<SHA-1>.<ext>`;
- clipboard and text-field tweaks needed by the virtual keyboard.

### Settings keys (in `settings.conf`)

| Key | Values | Meaning |
|---|---|---|
| `language` | `it` (default), `en`, `es`, `fr`, `de` | interface language (also in Settings > Language) |
| `hints` | `1` (default), `0` | show or hide the hints strip |
| `pad_layout` | `xbox` (default), `nintendo`, `playstation` | letters and colours of the face buttons in the strip |
| (menu) Impostazioni > Pulsanti | | the same `pad_*` and `pad_layout` keys, editable from the gamepad menu (conflicts swap the two actions) |
| `pad_click`, `pad_rclick`, `pad_back`, `pad_forward`, `pad_pagedown`, `pad_pageup`, `pad_keyboard`, `pad_menu`, `pad_quick`, `pad_bookmark`, `pad_zoom`, `pad_scrollup`, `pad_scrolldown`, `pad_slow` | `south east north west l1 r1 l2 r2 select start mode l3 r3` or `none` | button of each browsing action (`pad_quick` = popup with back, forward, reload, stop, home, add bookmark, set current page as home; default `select`; `pad_rclick` defaults to none); the menu action can never be lost |
| `download_sort` | `1` (default), `0` | sort finished downloads into the roms folders |
| `keep_base_roms` | `1` (default), `0` | ROM patcher: keep a copy of the base ROMs that were patched |
| `roms_dir` | path (default `/userdata/roms`) | where the sorted ROMs go |
| `download_dir` | path | where downloads are saved |
| `bar_theme` | `0`-`4` | colour theme of bars, icons, scrollbars, the menu and the on-screen keyboard |
| `bar_scale` | `1`-`3` | size of the bars (applied at start) |
| `bar_icons` | `modern` (default), `classic` | vector icons or the original NetSurf bitmaps |

## Testing without a joypad

Start the build with the environment variable `NSFB_PAD_KEYS=1` and the keyboard emulates the pad
(the on-screen menu, keyboard and browsing all go through the normal evdev code paths):

| Keyboard | Pad |
|---|---|
| arrow keys | stick |
| `Z` `X` `A` `S` | south (A), east (B), west (X), north (Y) |
| `Q` `W` | L1, R1 |
| `1` `2` | L2, R2 |
| `Enter` | START |
| `Tab` | SELECT |
| `M` | MODE (HK) |

While it is on, those keys are not delivered to the page or the URL field.

## SDL 1.2

The framebuffer frontend uses SDL 1.2. The package bundles **sdl12-compat 1.2.79**
(<https://github.com/libsdl-org/sdl12-compat>, zlib license, unmodified), which runs SDL 1.2
programs on top of SDL2 (Wayland on Batocera).

## Fonts

`res/fonts/` contains the DejaVu fonts (free license, see <https://dejavu-fonts.github.io/>).

## Building

`build-netsilver.sh` rebuilds `nsfb` from the pristine tarball plus the patch, cross-compiling
with `aarch64-linux-gnu-gcc` 15.2 on Ubuntu (WSL2). The build embeds the build directory path, so it is
not bit-for-bit reproducible.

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
`/userdata/system/netsilver/` (`res/` as `res`), as the installer does.
