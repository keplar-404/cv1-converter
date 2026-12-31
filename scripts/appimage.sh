#!/bin/sh
# Packs dist/converter into dist/CV1-Converter-<arch>.AppImage.
# APPIMAGETOOL names the appimagetool program.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
dir=$(mktemp -d)/CV1.AppDir
mkdir -p "$dir/usr/bin" "$dir/usr/lib"
cp "$here/dist/converter" "$dir/usr/bin/"
# Only what a desktop system is unlikely to have; the graphics driver stays the host's.
for lib in libwgpu_native.so libxkbcommon.so.0; do
    path=$(ldd "$here/dist/converter" | awk -v l="$lib" '$1 == l { print $3 }')
    [ -n "$path" ] || { echo "missing $lib" >&2; exit 1; }
    cp -L "$path" "$dir/usr/lib/"
done
cp "$here/packaging/linux/AppRun" "$here/packaging/linux/cv1-converter.desktop" "$dir/"
cp "$here/packaging/icon.svg" "$dir/cv1-converter.svg"
sed -i 's/\r$//' "$dir/AppRun" "$dir/cv1-converter.desktop"
chmod +x "$dir/AppRun"
arch=$(uname -m)
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=$arch "${APPIMAGETOOL:-appimagetool}" "$dir" "$here/dist/CV1-Converter-$arch.AppImage"
