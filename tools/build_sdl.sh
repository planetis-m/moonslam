#!/bin/sh
# Builds the SDL libraries a release carries, into a folder of their own:
#
#     sh tools/build_sdl.sh <folder>
#
# Needs git, cmake, ninja and a C and C++ compiler; on Linux also the packages that
# SDL's docs/README-linux.md lists. Afterwards <folder> has `include`, the libraries
# and `licences`.
set -eu
prefix=${1:?folder}
mkdir -p "$prefix/licences"
prefix=$(cd "$prefix" && pwd)
# CMake on Windows doesn't know Git Bash's /c/ paths.
if command -v cygpath >/dev/null 2>&1; then prefix=$(cygpath -m "$prefix"); fi
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT

build() {
  name=$1 tag=$2
  shift 2
  git clone -q -c advice.detachedHead=false --depth 1 -b "$tag" \
    --recurse-submodules --shallow-submodules \
    "https://github.com/libsdl-org/$name" "$work/$name"
  cmake -S "$work/$name" -B "$work/$name/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_PREFIX_PATH="$prefix" \
    -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=ON "$@"
  cmake --build "$work/$name/build"
  cmake --install "$work/$name/build"
}

build SDL release-3.4.22 -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF
build SDL_ttf release-3.2.2 -DSDLTTF_VENDORED=ON -DSDLTTF_SAMPLES=OFF
build SDL_net release-3.2.0 -DSDLNET_SAMPLES=OFF

# On a Mac what is linked with them finds them where they are.
if [ "$(uname -s)" = Darwin ]; then
  for name in SDL3 SDL3_ttf SDL3_net; do
    lib="$prefix/lib/lib$name.0.dylib"
    install_name_tool -id "$lib" \
      -change @rpath/libSDL3.0.dylib "$prefix/lib/libSDL3.0.dylib" "$lib"
    codesign -f -s - "$lib"
  done
fi

for name in SDL SDL_ttf SDL_net; do
  cp "$work/$name/LICENSE.txt" "$prefix/licences/$name.txt"
done
# SDL_ttf has these inside.
cp "$work/SDL_ttf/external/freetype/docs/FTL.TXT" "$prefix/licences/freetype.txt"
cp "$work/SDL_ttf/external/harfbuzz/COPYING" "$prefix/licences/harfbuzz.txt"
cp "$work/SDL_ttf/external/plutosvg/LICENSE" "$prefix/licences/plutosvg.txt"
cp "$work/SDL_ttf/external/plutovg/LICENSE" "$prefix/licences/plutovg.txt"
