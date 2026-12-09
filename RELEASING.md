# Publishing a release

NetSilver updates itself from GitHub Releases (Settings > Updates). The browser asks for these files of the
**latest** release (the changelog is optional):

| File | What it is |
|---|---|
| `netsilver-batocera.tgz` | the package: program, libraries, resources, launchers, `version` and `update.sh` |
| `netsilver-batocera.tgz.sha256` | its SHA-256 (the browser refuses a package that does not match) |
| `version.txt` | the version number, for example `1.0.1` |
| `changelog.txt` | what is new, one line per change (6 at most), shown in the update popup; written by `make-release.sh` from the matching section of `CHANGELOG.md` |

## Steps

1. Rebuild `nsfb` if the code changed (`source/build-netsilver.sh`) and refresh the package
   `netsilver-batocera.tgz` in the repository root.
2. Add a `## 1.0.1` section with a few short lines to `CHANGELOG.md`, then run `bash tools/make-release.sh 1.0.1`. It stamps the package with the version and `update.sh`, writes the files
   into `dist/` and refreshes the package in the repository root, so a fresh install gets the same version.
3. Commit and push.
4. On GitHub: **Releases > Draft a new release**, tag `v1.0.1` (same number as `version.txt`), attach the
   files from `dist/`, publish. Do not mark it as a pre-release: only the latest full release is used.

Devices compare `version.txt` with their installed version (numbers like `1.2.3`, compared part by part) and offer the
update only when the release is newer.

## Testing without GitHub

The updater accepts two environment variables: `NETSILVER_ROOT` (default `/userdata`) and `NETSILVER_UPDATE_URL`
(default the latest release; `file://` and `http://` work). Point the second one at a folder with the three files:

```
NETSILVER_ROOT=/tmp/test/userdata NETSILVER_UPDATE_URL=file:///tmp/test/server sh update.sh check
```
