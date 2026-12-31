#!/bin/sh
# Builds the program for Linux or macOS into dist/converter.
# BUILD_DIR (default ~/.blood-work/cv1) is where Blood works.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
work=${BUILD_DIR:-$HOME/.blood-work/cv1}
sh "$here/scripts/assemble.sh" unix "$work"
cd "$work"
blood pkg lock
blood build -o converter
mkdir -p "$here/dist"
cp converter "$here/dist/converter"
