#!/bin/sh
# Gathers the shared code and one platform's files into a build folder.
#   assemble.sh windows|unix DEST
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$2"
rm -f "$2"/*.blood
cp "$here"/src/*.blood "$here/platform/$1"/*.blood "$2"/
