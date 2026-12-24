#!/bin/sh
# Puts a built program and the files it reads into a folder of their own, so that
# later changes to the shaders and clips can't break it:
#
#     sh tools/pack.sh <program> <folder>
#
# What still changes is copied. The large art is only linked; a release will have
# to copy it too.
set -eu
program=${1:?program} folder=${2:?folder}
game=$(cd "$(dirname "$0")/.." && pwd)

if [ -e "$folder" ] && [ ! -e "$folder/moonslam" ]; then
  echo "$folder is there and isn't a packed game" >&2
  exit 1
fi

fresh=$(mktemp -d "$folder.XXXXXX")
trap 'rm -rf "${fresh:?}"' EXIT
chmod 755 "$fresh"
cp "$program" "$fresh/moonslam"
mkdir -p "$fresh/art" "$fresh/ui"
cp "$game/ui/drawings.txt" "$fresh/ui"
mkdir -p "$fresh/gfx/shaders/spv"
cp "$game/gfx/shaders/spv"/*.spv "$fresh/gfx/shaders/spv"
for part in clips comic cards pointers; do
  if [ -d "$game/art/$part" ]; then cp -r "$game/art/$part" "$fresh/art"; fi
done
for part in models cuts sounds.pack music fonts faces; do
  ln -s "$game/art/$part" "$fresh/art/$part"
done

# The old one goes only when the new one is whole.
if [ -e "$folder" ]; then
  mv "$folder" "$fresh.old"
  mv "$fresh" "$folder"
  rm -rf "${fresh:?}.old"
else
  mv "$fresh" "$folder"
fi
