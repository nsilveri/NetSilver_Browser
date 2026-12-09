#!/bin/sh
# NetSilver updater. Checks the latest GitHub Release, verifies its SHA-256, installs it and keeps the
# previous version so it can be restored.   Usage: update.sh check | install [--force] | rollback
# Progress and result are written to $DIR/update/status (result=, remote=, msg=), which the browser reads.
# Your data (data/, .netsurf/, downloads/) is never touched: a release only holds the program, its libraries,
# resources and launchers.
#
# For testing, NETSILVER_ROOT (default /userdata) and NETSILVER_UPDATE_URL (default: the latest release of
# nsilveri/NetSilver_Browser; file:// URLs work too) can be overridden.

ROOT=${NETSILVER_ROOT:-/userdata}
DIR=${NETSILVER_DIR:-$ROOT/system/netsilver}
BASE=${NETSILVER_UPDATE_URL:-https://github.com/nsilveri/NetSilver_Browser/releases/latest/download}
UP=$DIR/update
STATUS=$UP/status
PKG=netsilver-batocera.tgz
mkdir -p "$UP"

status() {	# result remote message
	printf 'result=%s\nremote=%s\nmsg=%s\n' "$1" "$2" "$3" > "$STATUS.tmp" && mv -f "$STATUS.tmp" "$STATUS"
}
fail() { status error "$REMOTE" "$1"; rm -rf "$UP/stage"; exit 1; }
fetch() {	# file-on-server destination max-seconds
	curl -fsSL --connect-timeout 15 --max-time "${3:-60}" -o "$2" "$BASE/$1" 2>/dev/null
}
LOCAL=$(tr -d ' \r\n' < "$DIR/version" 2>/dev/null)
[ -n "$LOCAL" ] || LOCAL=0.0.0
REMOTE=

num() { n=${1%%[!0-9]*}; echo "${n:-0}"; }
ver_gt() {	# is version $1 newer than $2 ?
	a=${1#v}; b=${2#v}
	for _ in 1 2 3 4; do
		x=$(num "${a%%.*}"); y=$(num "${b%%.*}")
		[ "$x" -gt "$y" ] && return 0
		[ "$x" -lt "$y" ] && return 1
		case $a in *.*) a=${a#*.} ;; *) a=0 ;; esac
		case $b in *.*) b=${b#*.} ;; *) b=0 ;; esac
	done
	return 1
}

put() { cp -a "$1" "$2.new" && mv -f "$2.new" "$2"; }	# rename over the old file: works while it is running

apply_tree() {	# tree containing system/netsilver (and the launchers that are installed here)
	S=$1; N=$S/system/netsilver
	[ -f "$N/nsfb" ] || return 1
	put "$N/nsfb" "$DIR/nsfb" && chmod 755 "$DIR/nsfb" || return 1
	for f in "$N"/libSDL*; do
		if [ -e "$f" ] || [ -L "$f" ]; then rm -f "$DIR/${f##*/}"; cp -a "$f" "$DIR/${f##*/}" || return 1; fi
	done
	if [ -d "$N/res" ]; then
		rm -rf "$DIR/res.old"; [ -d "$DIR/res" ] && mv "$DIR/res" "$DIR/res.old"
		cp -a "$N/res" "$DIR/res" || { rm -rf "$DIR/res"; mv "$DIR/res.old" "$DIR/res"; return 1; }
		rm -rf "$DIR/res.old"
	fi
	[ -d "$N/defaults" ] && { mkdir -p "$DIR/defaults"; cp -a "$N/defaults/." "$DIR/defaults/"; }
	for rel in roms/netsilver/NetSilver.sh roms/ports/NetSilver.sh system/configs/emulationstation/es_systems_netsilver.cfg; do
		[ -f "$ROOT/$rel" ] && [ -f "$S/$rel" ] && put "$S/$rel" "$ROOT/$rel"
	done
	[ -f "$N/update.sh" ] && put "$N/update.sh" "$DIR/update.sh" && chmod 755 "$DIR/update.sh"
	[ -f "$N/version" ] && put "$N/version" "$DIR/version"
	return 0
}

make_prev() {	# what is installed now, for the rollback
	cd "$ROOT" || return 1
	set --
	for p in system/netsilver/nsfb system/netsilver/res system/netsilver/defaults system/netsilver/version \
	         system/netsilver/update.sh system/netsilver/libSDL* roms/netsilver/NetSilver.sh \
	         roms/ports/NetSilver.sh system/configs/emulationstation/es_systems_netsilver.cfg; do
		{ [ -e "$p" ] || [ -L "$p" ]; } && set -- "$@" "$p"
	done
	tar czf "$UP/prev.tgz.tmp" -C "$ROOT" "$@" && mv -f "$UP/prev.tgz.tmp" "$UP/prev.tgz" && echo "$LOCAL" > "$UP/prev.version"
}

do_check() {
	status running "" "Checking for updates"
	fetch version.txt "$UP/version.txt" 30 || fail "Cannot reach the update server"
	REMOTE=$(tr -d ' \r\n' < "$UP/version.txt")
	case $REMOTE in ''|*[!0-9.v]*) fail "Invalid version on the server" ;; esac
	rm -f "$UP/changelog.txt"
	if ver_gt "$REMOTE" "$LOCAL"; then
		# what is new, shown in the popup; optional, a release without it is fine
		fetch changelog.txt "$UP/changelog.txt.tmp" 20 && head -c 2000 "$UP/changelog.txt.tmp" | tr -d '\r' > "$UP/changelog.txt"
		rm -f "$UP/changelog.txt.tmp"
		status available "$REMOTE" "Version $REMOTE is available (installed: $LOCAL)"
	else status uptodate "$REMOTE" "NetSilver $LOCAL is up to date"; fi
}

do_install() {
	do_check
	[ "$FORCE" = 1 ] || grep -q '^result=available' "$STATUS" || exit 0
	status running "$REMOTE" "Downloading $REMOTE"
	fetch "$PKG" "$UP/pkg.tgz" 900 || fail "Download failed"
	fetch "$PKG.sha256" "$UP/pkg.sha256" 30 || fail "Checksum file missing from the release"
	want=$(awk '{print tolower($1); exit}' "$UP/pkg.sha256")
	have=$(sha256sum "$UP/pkg.tgz" | awk '{print tolower($1)}')
	[ -n "$want" ] && [ "$want" = "$have" ] || { rm -f "$UP/pkg.tgz"; fail "Checksum mismatch: the download is corrupt, nothing was changed"; }
	status running "$REMOTE" "Checking the package"
	tar tzf "$UP/pkg.tgz" 2>/dev/null | grep -q '^system/netsilver/nsfb$' || fail "The package is not a NetSilver release"
	rm -rf "$UP/stage"; mkdir -p "$UP/stage"
	tar xzf "$UP/pkg.tgz" -C "$UP/stage" || fail "Cannot unpack the package"
	[ -f "$UP/stage/system/netsilver/nsfb" ] || fail "The package has no program"
	got=$(tr -d ' \r\n' < "$UP/stage/system/netsilver/version" 2>/dev/null)
	[ "$got" = "$REMOTE" ] || fail "The package version ($got) does not match the release ($REMOTE)"
	status running "$REMOTE" "Installing $REMOTE"
	make_prev || fail "Cannot save the current version, nothing was changed"
	if ! apply_tree "$UP/stage"; then
		rm -rf "$UP/stage2"; mkdir -p "$UP/stage2"; tar xzf "$UP/prev.tgz" -C "$UP/stage2" && apply_tree "$UP/stage2"
		rm -rf "$UP/stage2"
		fail "Installation failed, the previous version was restored"
	fi
	rm -rf "$UP/stage" "$UP/pkg.tgz" "$UP/pkg.sha256"
	status installed "$REMOTE" "Installed $REMOTE"
}

do_rollback() {
	[ -f "$UP/prev.tgz" ] || fail "There is no previous version to restore"
	status running "" "Restoring the previous version"
	rm -rf "$UP/stage"; mkdir -p "$UP/stage"
	tar xzf "$UP/prev.tgz" -C "$UP/stage" || fail "Cannot read the saved version"
	apply_tree "$UP/stage" || fail "Restoring failed"
	REMOTE=$(tr -d ' \r\n' < "$DIR/version" 2>/dev/null)
	rm -rf "$UP/stage" "$UP/prev.tgz" "$UP/prev.version"
	status rolledback "$REMOTE" "Restored $REMOTE"
}

FORCE=0
case $1 in
	check) do_check ;;
	install) [ "$2" = "--force" ] && FORCE=1; do_install ;;
	rollback) do_rollback ;;
	*) echo "usage: $0 check | install [--force] | rollback" >&2; exit 2 ;;
esac
