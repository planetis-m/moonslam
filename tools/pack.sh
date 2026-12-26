#!/bin/sh
# Puts a built program and the files it reads into a folder of their own, so that
# later changes to the shaders and clips can't break it:
#
#     sh tools/pack.sh <program> <folder> [whole]
#
# What still changes is copied. The large art is only linked, unless the folder has to
# be whole, for a release.
set -eu
program=${1:?program} folder=${2:?folder} large=${3:-linked}
game=$(cd "$(dirname "$0")/.." && pwd)

if [ -e "$folder" ] && [ ! -e "$folder/moonslam" ] && [ ! -e "$folder/moonslam.exe" ]; then
  echo "$folder is there and isn't a packed game" >&2
  exit 1
fi

fresh=$(mktemp -d "$folder.XXXXXX")
trap 'rm -rf "${fresh:?}"' EXIT
chmod 755 "$fresh"
case $program in
  *.exe) cp "$program" "$fresh/moonslam.exe" ;;
  *) cp "$program" "$fresh/moonslam" ;;
esac
mkdir -p "$fresh/art" "$fresh/ui"
cp "$game/ui/drawings.txt" "$fresh/ui"
mkdir -p "$fresh/gfx/shaders"
cp -r "$game/gfx/shaders/spv" "$game/gfx/shaders/msl" "$fresh/gfx/shaders"
for part in baked clips comic cards pointers; do
  if [ -d "$game/art/$part" ]; then cp -r "$game/art/$part" "$fresh/art"; fi
done
for part in models cuts sounds.pack music fonts faces; do
  if [ "$large" = whole ]; then cp -r "$game/art/$part" "$fresh/art"
  else ln -s "$game/art/$part" "$fresh/art/$part"; fi
done
if [ "$large" = whole ]; then cp "$game/LICENSE" "$fresh"; cp "$game/art/CREDITS.md" "$fresh/art"; fi

# The old one goes only when the new one is whole.
if [ -e "$folder" ]; then
  mv "$folder" "$fresh.old"
  mv "$fresh" "$folder"
  rm -rf "${fresh:?}.old"
else
  mv "$fresh" "$folder"
fi
