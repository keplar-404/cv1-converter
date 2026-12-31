#!/bin/sh
# Packs dist/converter into dist/CV1-Converter-macos-<arch>.zip. Needs rsvg-convert.
#   macos-app.sh VERSION
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
app="$tmp/CV-1 Converter.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$tmp/icon.iconset"
cp "$here/dist/converter" "$here/packaging/macos/launch" "$app/Contents/MacOS/"
chmod +x "$app/Contents/MacOS/launch"
sed "s/@VERSION@/${1:-0.1.0}/g" "$here/packaging/macos/Info.plist" > "$app/Contents/Info.plist"
for s in 16 32 128 256 512; do
    rsvg-convert -w $s -h $s "$here/packaging/icon.svg" -o "$tmp/icon.iconset/icon_${s}x${s}.png"
    rsvg-convert -w $((s * 2)) -h $((s * 2)) "$here/packaging/icon.svg" -o "$tmp/icon.iconset/icon_${s}x${s}@2x.png"
done
iconutil -c icns "$tmp/icon.iconset" -o "$app/Contents/Resources/icon.icns"
# An ad-hoc signature: enough to run on Apple Silicon, not notarised.
codesign --force --deep --sign - "$app"
ditto -c -k --keepParent "$app" "$here/dist/CV1-Converter-macos-$(uname -m).zip"
