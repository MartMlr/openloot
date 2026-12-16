#!/usr/bin/env sh
# Release build: dist/openloot-<version>.zip, holding one openloot/ folder
# ready to drop into Interface/AddOns. The demo is a development tool, so the
# release leaves out Demo.lua and the "## X-Demo: 1" line that turns it on.
# Run from Git Bash: ./build.sh
set -eu

root=$(cd "$(dirname "$0")" && pwd)
src="$root/openloot"
version=$(sed -n 's/^## Version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$src/openloot.toc" | tr -d '\r')
[ -n "$version" ] || { echo "No ## Version in openloot.toc" >&2; exit 1; }

dist="$root/dist"
stage="$dist/stage"
rm -rf "$stage"
mkdir -p "$stage/openloot"

for file in "$src"/*; do
	name=$(basename "$file")
	case "$name" in
		Demo.lua) ;;
		*) cp "$file" "$stage/openloot/$name" ;;
	esac
done
# Keep the toc's line endings; drop the demo's lines.
sed -i -e '/^## X-Demo:/d' -e '/^Demo\.lua\r\?$/d' "$stage/openloot/openloot.toc"

if grep -q 'Demo\.lua\|X-Demo' "$stage/openloot/openloot.toc"; then
	echo "The release toc still mentions the demo" >&2
	exit 1
fi

zip="$dist/openloot-$version.zip"
rm -f "$zip"
# Windows' own tar (bsdtar) writes real, deflated zips with forward-slash
# paths, which WoW and CurseForge expect. Git Bash's GNU tar cannot write zips.
bsdtar=/c/Windows/System32/tar.exe
[ -x "$bsdtar" ] || bsdtar=tar
(cd "$stage" && "$bsdtar" -a -c -f "$(cygpath -w "$zip" 2>/dev/null || echo "$zip")" openloot)
unzip -tq "$zip" >/dev/null 2>&1 || "$bsdtar" -tf "$(cygpath -w "$zip" 2>/dev/null || echo "$zip")" >/dev/null
rm -rf "$stage"
echo "$zip"
