#!/bin/sh
# Installs Moonslam from GitHub Releases on Linux.
#
#   curl -fsSL https://github.com/planetis-m/moonslam/releases/latest/download/install.sh | sh
#
# MOONSLAM_VERSION      release tag to install (default: the latest release)
# MOONSLAM_INSTALL_DIR  where to put the command (default: ~/.local/bin)
# MOONSLAM_DATA_DIR     where to put the game itself (default: ~/.local/share/moonslam)
set -eu

repo="planetis-m/moonslam"
version="${MOONSLAM_VERSION:-latest}"
dir="${MOONSLAM_INSTALL_DIR:-$HOME/.local/bin}"
data="${MOONSLAM_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/moonslam}"

die() { echo "moonslam install: $*" >&2; exit 1; }

case "$(uname -s)" in
  Linux) os=linux ;;
  # MACOS
  # Darwin) os=macos ;;
  *) die "unsupported OS: $(uname -s)" ;;
esac

case "$(uname -m)" in
  x86_64|amd64) arch=amd64 ;;
  # ARM, MACOS
  # aarch64|arm64) arch=arm64 ;;
  *) die "unsupported architecture: $(uname -m)" ;;
esac
# A shell running under Rosetta reports x86_64 on Apple silicon.
if [ "$os" = macos ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; then
  arch=arm64
fi
if [ "$os-$arch" = macos-amd64 ]; then
  die "no Intel macOS build is published; build from source"
fi

if [ "$version" = latest ]; then
  base="https://github.com/$repo/releases/latest/download"
else
  base="https://github.com/$repo/releases/download/$version"
fi
asset="moonslam-$os-$arch.tar.gz"

if command -v curl >/dev/null 2>&1; then
  fetch() { curl -fsSL -o "$2" "$1"; }
elif command -v wget >/dev/null 2>&1; then
  fetch() { wget -q -O "$2" "$1"; }
else
  die "curl or wget is required"
fi

if command -v sha256sum >/dev/null 2>&1; then
  sha256() { sha256sum "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null 2>&1; then
  sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }
else
  die "sha256sum or shasum is required"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT INT TERM

echo "Downloading $asset ($version)"
fetch "$base/$asset" "$tmp/$asset" || die "cannot download $base/$asset"
fetch "$base/SHA256SUMS" "$tmp/SHA256SUMS" || die "cannot download $base/SHA256SUMS"

expected="$(awk -v f="$asset" '$2 == f || $2 == "*" f { print $1 }' "$tmp/SHA256SUMS")"
[ -n "$expected" ] || die "$asset is not listed in SHA256SUMS"
[ "$(sha256 "$tmp/$asset")" = "$expected" ] || die "checksum mismatch for $asset"

if [ -e "$data" ] && [ ! -e "$data/moonslam" ]; then
  die "$data is there and isn't Moonslam"
fi
mkdir -p "$dir" "$(dirname "$data")"
data="$(cd "$(dirname "$data")" && pwd)/$(basename "$data")"
# The old game goes only when the new one is whole and runs.
new="$data.new.$$"
trap 'rm -rf "$tmp" "$new"' EXIT INT TERM
mkdir "$new"
tar -xzf "$tmp/$asset" -C "$new"
"$new/moonslam/moonslam" --help >/dev/null || die "the game does not run here"
rm -rf "$data"
mv "$new/moonslam" "$data"

printf '#!/bin/sh\nexec "%s/moonslam" "$@"\n' "$data" >"$dir/moonslam.new"
chmod 755 "$dir/moonslam.new"
mv -f "$dir/moonslam.new" "$dir/moonslam"
echo "Installed Moonslam to $data; start it with $dir/moonslam"

case ":$PATH:" in
  *":$dir:"*) ;;
  *) echo "Add $dir to your PATH, e.g.: export PATH=\"$dir:\$PATH\"" ;;
esac
