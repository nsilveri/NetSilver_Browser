# NetSilver Browser

A lightweight web browser for [Batocera](https://batocera.org/), controlled entirely with the joypad.
NetSilver is a modified build of the [NetSurf](https://www.netsurf-browser.org/) 3.11 framebuffer
frontend (SDL), cross-compiled for aarch64 (tested on a Raspberry Pi 3 A+).

It is not an official NetSurf release and is not endorsed by the NetSurf project.

## Install (from Windows)

1. Clone or download this repository.
2. Make sure Batocera is on and reachable on your network (SSH password: `linux` by default).
3. Double-click `Installa-NetSilver.bat` and follow the menu: install/update, uninstall, test the
   connection, back up or restore your data.
4. Choose whether NetSilver appears as a system on the main screen or in the Ports menu.

Requires Windows 10/11 with the OpenSSH client. More details in [LEGGIMI.txt](LEGGIMI.txt).

If you used this browser when it was still called NetSurf, just run the installer: the old
`/userdata/system/netsurf` folder (history, bookmarks, settings, downloads) is moved to
`/userdata/system/netsilver` and the old launchers are removed.

## Repository layout

| Path | Content |
|---|---|
| `Installa-NetSilver.bat`, `installa-netsilver.ps1` | Windows installer (over SSH) |
| `netsilver-batocera.tgz` | Ready-to-install package: `nsfb` binary, libraries, resources, launchers |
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
