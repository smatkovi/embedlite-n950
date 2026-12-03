#!/bin/bash
# Packs the EmbedLite browser as an armhf .deb for a release (tools/mkdeb.sh,
# no dpkg needed). Dependencies are the packages of SYSROOT (the armhf root the
# engine was built against) that hold the libraries the binaries need.
#
#   SYSROOT=<armhf root> bash make-debs.sh embedlite VERSION OUTDIR
#     STAGE        engine installed by build.sh install
#     COMPONENTS   embedlite-components installed (mozembedlite-next153)
#     QTMOZEMBED   qtmozembed build tree (src/, qmlplugin5/)
#     SHELL_BIN    the shell built from shell/
#     SHADER_CACHE .tgz of shader-cache/ made by gen-shader-cache.sh on the phone
#     ADBLOCK_LIST optional: a copy of Peter Lowe's host list (else fetched)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
WHAT=${1:?usage: make-debs.sh embedlite VERSION OUTDIR}
VERSION=${2:?version}
OUT=$(realpath -m "${3:?outdir}")
SYSROOT=$(cd "${SYSROOT:?set SYSROOT=<armhf root>}" && pwd)
LIB=usr/lib/arm-linux-gnueabihf
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
R=$W/root
mkdir -p "$R" "$W/DEBIAN" "$OUT"

depends() { bash "$HERE/tools/debdeps.sh" "$1" "$SYSROOT"; }

strip_elves() {
	find "$1" -type f \( -name '*.so' -o -name '*.so.*' -o -perm -u+x \) -print0 |
	while IFS= read -r -d '' f; do
		if [ "$(head -c4 "$f" | od -An -c | tr -d ' ')" = '177ELF' ]; then llvm-strip --strip-unneeded "$f"; fi
	done
}

case $WHAT in
embedlite)
	G=$LIB/xulrunner-qt5-153.6.0
	mkdir -p "$R/$G" "$R/$LIB/qt5/qml/Qt5MozillaNext153" "$R/usr/bin" \
		"$R/usr/share/applications/hildon" \
		"$R/usr/share/icons/hicolor/48x48/apps" "$R/usr/share/icons/hicolor/64x64/apps"
	cp -a "${STAGE:?}/$G"/. "$R/$G/"
	tar -xzf "${SHADER_CACHE:?}" -C "$R/$G"
	# the stamp names the build ID compiled into libxul (PlatformBuildID), which
	# can differ from platform.ini's; a wrong one makes every profile compile
	# the programs again. It is the latest date-shaped string in libxul that is
	# not in the future (BUILD_ID overrides).
	now=$(date +%Y%m%d%H%M%S)
	bid=$(grep -a -o -E '20[2-9][0-9](0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9][0-5][0-9]' "$R/$G/libxul.so" |
		awk -v now="$now" '$1 <= now' | sort -n | tail -1)
	bid=${BUILD_ID:-$bid}
	[ -n "$bid" ] || { echo "no build ID in libxul.so" >&2; exit 1; }
	echo "shader cache stamp: $bid" >&2
	printf '%s\n4\n\n\n' "$bid" > "$R/$G/shader-cache/stamp"
	cp -a "${COMPONENTS:?}/$LIB/mozembedlite-next153" "$R/$LIB/"
	cp -a "${QTMOZEMBED:?}"/src/libqt5embedwidget-next153.so.1* "$R/$LIB/"
	cp -a "$QTMOZEMBED"/qmlplugin5/libqmlmozembedpluginqt5.so "$QTMOZEMBED"/qmlplugin5/qmldir \
		"$R/$LIB/qt5/qml/Qt5MozillaNext153/"
	install -m 755 "${SHELL_BIN:?}" "$R/usr/bin/embedlite-shell"
	# the ad blocker's host list (EmbedLiteAdBlock.sys.mjs reads every .txt in
	# this directory): Peter Lowe's ad and tracking server list, fetched here
	# with its header, or ADBLOCK_LIST=<a copy of it>
	mkdir -p "$R/usr/share/embedlite-n950/adblock"
	if [ -n "${ADBLOCK_LIST:-}" ]; then
		install -m 644 "$ADBLOCK_LIST" "$R/usr/share/embedlite-n950/adblock/pgl.txt"
	else
		curl -fsSL -o "$R/usr/share/embedlite-n950/adblock/pgl.txt" \
			'https://pgl.yoyo.org/adservers/serverlist.php?hostformat=hosts&showintro=1&mimetype=plaintext'
	fi
	[ "$(grep -c '^127\.0\.0\.1 ' "$R/usr/share/embedlite-n950/adblock/pgl.txt")" -gt 1000 ] ||
		{ echo "the ad block list looks incomplete" >&2; exit 1; }
	install -m 644 "$HERE/shell/embedlite-shell.desktop" "$R/usr/share/applications/hildon/"
	install -m 644 "$HERE/shell/embedlite-shell-48.png" "$R/usr/share/icons/hicolor/48x48/apps/embedlite-shell.png"
	install -m 644 "$HERE/shell/embedlite-shell-64.png" "$R/usr/share/icons/hicolor/64x64/apps/embedlite-shell.png"
	strip_elves "$R"
	cat > "$W/DEBIAN/control" <<CTL
Package: embedlite-n950
Version: $VERSION
Architecture: armhf
Maintainer: Sebastian Matkovich <smatkovi@users.noreply.github.com>
Depends: $(depends "$R")
Recommends: sgx-ddk-um-n950
Section: web
Priority: optional
Homepage: https://github.com/smatkovi/embedlite-n950
Description: Gecko ESR 153 browser engine (EmbedLite) and test shell for the N950 and N9
 The EmbedLite engine with WebRender on the SGX530 (OpenGL ES 2.0), its
 Qt 5 binding qtmozembed and QML plugin, and "Browser (EmbedLite)", a
 minimal browser shell: address line, back/forward/reload, a button for
 Hildon's task switcher (the N9 has no keyboard), switches for
 animations, ad blocking (by host name, Peter Lowe's list), JavaScript
 per site and data saving on 2G. WebRender's shader programs come
 compiled for the SGX530.
CTL
	;;
*) echo "make-debs.sh: embedlite" >&2; exit 2 ;;
esac
cat > "$W/DEBIAN/postinst" <<'SH'
#!/bin/sh
set -e
[ -x /usr/bin/gtk-update-icon-cache ] && gtk-update-icon-cache -q -f /usr/share/icons/hicolor || true
SH
bash "$HERE/tools/mkdeb.sh" "$R" "$W/DEBIAN" "$OUT/$WHAT-n950_${VERSION}_armhf.deb"
