# NetSilver Browser

<p align="center"><img src="logo.svg" width="160" alt="NetSilver logo"></p>

A lightweight web browser for [Batocera](https://batocera.org/), controlled entirely with the joypad.
NetSilver is a modified build of the [NetSurf](https://www.netsurf-browser.org/) 3.11 framebuffer
frontend (SDL), cross-compiled for aarch64 (tested on a Raspberry Pi 3 A+).

It is not an official NetSurf release and is not endorsed by the NetSurf project.

## Features

- **Full joypad control**: START opens the menu, a virtual keyboard fills text fields and URLs, SELECT opens a
  quick actions popup, and a hints strip at the bottom shows what each button does. Every browsing action can
  be remapped, and the strip can use Xbox, Nintendo or PlayStation button names and colours.
- **Overview zoom** (HK button) to move around big pages with the stick, see [Overview zoom](#overview-zoom).
- **Bookmarks, history and downloads** from the menu, a choice of search engines, a home page setting and a
  JavaScript on/off switch (off by default, for speed).
- **Five colour themes**, adjustable bar size, and an interface in Italian, English, Spanish, French or German.
- **Automatic ROM sorting**: a downloaded file whose extension is recognised (`.gba`, `.nes`, `.sfc`, `.md`,
  `.n64`, `.nds`, `.pce`, ...) is moved straight into the matching folder under `/userdata/roms/` (for example
  `.sfc` into `snes`, `.md` into `megadrive`). Files are never overwritten: a name clash gets a numeric prefix.
  Turn it off in Settings > "Sort downloads into roms"; other downloads stay in the downloads folder (also configurable).
- **Automatic ZIP extraction**: a downloaded `.zip` is unpacked with `unzip` and every ROM inside is sorted with the
  same rules. If at least one ROM was recognised the zip is deleted; otherwise it is kept and the status bar says so.
  A message in the status bar reports what happened (for example "Zip extracted: 3 files in roms/snes").
- **Download rules editor** (Settings > "Download rules"), all from the joypad:
  - the list shows every `extension -> folder` rule (about 50 systems by default);
  - **A** on a rule changes its folder, **Delete** removes it (press twice to confirm), **+ Add rule** creates a new
    one (you type the extension with the on-screen keyboard, then pick the folder);
  - the folder picker browses the roms directory (`/userdata/roms/`): **A** chooses the highlighted folder, **X** (or
    the stick to the right) opens it to look inside, **B** (or the stick to the left) goes one level up, **Use this
    folder** confirms the one you are in, and **+ New folder** types a new name inside the current folder (a name
    like `psx/hacks` creates both levels). Rules can therefore point to sub-folders such as `psx/hacks`; the picker
    never leaves the roms directory, and when you edit a rule it opens on the rule's current folder;
  - **Unrecognised formats** lists the extensions of downloads (and of files inside zips) that no rule matched, so
    nothing is silently left behind. For each one: **A** creates a rule (you pick or create the folder, and files
    already downloaded are sorted right away), **X** only moves the files that are there now into a folder you choose,
    without creating a rule, and **Y** ignores that format for good. Obvious non-ROM files (`.txt`, `.png`, `.pdf`,
    `.nfo`, ...) are never listed;
  - nothing is thrown away: when a zip holds some recognised ROMs and some files no rule matches, the ROMs are sorted
    and the other files that could be ROMs are kept in `downloads/unsorted/` until you choose their folder from that
    list (the zip is deleted as usual, but nothing that could be a ROM is lost);
  - the rules live in `/userdata/system/netsilver/data/download_rules.conf` (one `extension=folder` per line),
    so they can also be edited by hand.

- **Over-the-air updates** (Settings > "Updates"): the browser checks the latest
  [GitHub Release](https://github.com/nsilveri/NetSilver_Browser/releases) of this repository, shows the available
  version and installs it. The download is verified against the release's SHA-256 checksum before anything is
  touched, the version being replaced is saved so **Restore previous version** can bring it back, and your data
  (bookmarks, history, settings, rules, downloads) is never modified. Installing asks for confirmation first, and
  when it is done the browser asks again before restarting itself. A few seconds after start-up it also checks in
  the background and, if a newer version exists, shows a popup with what is new (Install now / Later / Skip this version); this
  check can be switched off in Updates > "Check at startup". The device needs internet access.

## Screenshots

The browser with its joypad hints strip, the menu (dark and light themes) and the on-screen keyboard.
The interface is available in Italian, English, Spanish, French and German. Captured from a desktop test build.

<p align="center"><img src="screenshots/device-photo.jpg" width="420" alt="NetSilver running on a Raspberry Pi 3 A+ handheld"></p>

NetSilver running on a real handheld (Raspberry Pi 3 A+ with Batocera).

![NetSilver showing DuckDuckGo](screenshots/browser-duckduckgo.png)

| Menu (dark) | Menu (light) |
|---|---|
| ![Menu, dark theme](screenshots/menu-dark.png) | ![Menu, light theme](screenshots/menu-light.png) |

![On-screen keyboard](screenshots/keyboard-dark.png)

The SELECT button opens the quick actions popup (back, forward, reload, stop, home, add bookmark, set the current page as home):

![Quick actions popup](screenshots/actions-select.png)

The download rules editor: the rules, the formats nothing recognised yet, and the folder picker:

| Download rules | Unrecognised formats | Folder picker |
|---|---|---|
| ![Download rules](screenshots/download-rules.png) | ![Unrecognised formats](screenshots/unknown-formats.png) | ![Folder picker](screenshots/folder-picker.png) |

Over-the-air updates: the popup shown at start-up when a newer version exists, the Updates page, the confirmation before installing, and the one before restarting:

| New version popup | Updates page |
|---|---|
| ![New version available](screenshots/update-available.png) | ![Updates page](screenshots/update-menu.png) |

| Confirm install | Confirm restart |
|---|---|
| ![Install confirmation](screenshots/update-confirm.png) | ![Restart confirmation](screenshots/update-restart.png) |

The About popup (Settings > About) shows the logo, the installed version and the project address; the logo also sits in the top bar and turns into a spinning ring while a page loads:

![About](screenshots/about.png)


## Overview zoom

Big pages are hard to read on a small screen, so the **HK** button shows the whole page zoomed out (40% by default,
changeable in Settings > Overview zoom). A red rectangle shows the part of the page you would see at normal size;
move it with the stick and press **A** to zoom in on that spot. Press **HK** again to go back to where you were.

| Overview: the red rectangle marks the area | After A: the page at normal size, centred on that area |
|---|---|
| ![Overview zoom](screenshots/zoom-overview.png) | ![Zoomed in](screenshots/zoom-in.png) |

## Install (from Windows)

1. Clone or download this repository.
2. Make sure Batocera is on and reachable on your network (SSH password: `linux` by default).
3. Double-click `Install-NetSilver.bat` and follow the menu: install/update, uninstall, test the
   connection, back up or restore your data.
4. NetSilver is installed in the Ports menu (the standalone system mode doesn't start yet, so it is disabled for now).

Requires Windows 10/11 with the OpenSSH client. More details in [LEGGIMI.txt](LEGGIMI.txt).

## Repository layout

| Path | Content |
|---|---|
| `Install-NetSilver.bat`, `install-netsilver.ps1` | Windows installer (over SSH) |
| `netsilver-batocera.tgz` | Ready-to-install package: `nsfb` binary, libraries, resources, launchers |
| `tools/` | `update.sh` (the on-device updater) and `make-release.sh` (prepares a release, see [RELEASING.md](RELEASING.md)) |
| `source/` | Patch against `netsurf-all-3.11`, build script and [build notes](source/BUILD.md) |
| `logo.svg` | NetSilver logo |

## Building from source

See [source/BUILD.md](source/BUILD.md). In short: `source/build-netsilver.sh` applies
`netsurf-3.11-framebuffer-joypad.patch` to the pristine `netsurf-all-3.11` tarball and
cross-compiles `nsfb` for aarch64.

## License

- NetSurf, the patch and the resulting `nsfb` binary: **GNU GPL v2** (see [COPYING](COPYING)).
  The corresponding source changes are in `source/`.
- The installer scripts and the logo: [MIT](LICENSE).
- The package also includes sdl12-compat (zlib license) and the DejaVu fonts (their own free licenses).
