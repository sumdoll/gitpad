#!/usr/bin/env bash
set -euo pipefail

# Builds the Debian package for Gitpad from an already-built binary.
#
#   scripts/package-gitpad-deb.sh --binary target/release/gitpad \
#       --version 0.3.0 --revision 1 --arch amd64 --out dist
#
# The payload follows ../packaging/gitpad/debian-control.in: binary, desktop
# entry, hicolor icons, README and the Debian copyright file. Shared library
# dependencies come from dpkg-shlibdeps, so the build host must have the same
# distribution as the target.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TEMPLATE_DIR="${REPO_ROOT}/packaging/gitpad"
ASSETS_DIR="${REPO_ROOT}/crates/gitpad/assets"

ICON_SIZES=(32 48 128 256 512)

fail() {
  echo "$*" >&2
  exit 1
}

require_tool() {
  command -v "$1" >/dev/null 2>&1 || fail "Required tool not found: $1"
}

usage() {
  cat <<'EOF'
Usage: scripts/package-gitpad-deb.sh --binary PATH --version VERSION [--revision N]
                                     [--arch DEB_ARCH] [--out DIR]

  --binary PATH     release binary to package (usually target/release/gitpad)
  --version VERSION product version, e.g. 0.3.0
  --revision N      Debian revision, default 1
  --arch DEB_ARCH   Debian architecture, default the host's (amd64 or arm64)
  --out DIR         output directory, default ./dist

Writes DIR/gitpad_<version>-<revision>_<arch>.deb.
EOF
}

binary=""
version=""
revision=1
arch="$(dpkg --print-architecture)"
out="${REPO_ROOT}/dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --binary) binary="${2:?--binary requires a path}"; shift 2 ;;
    --version) version="${2:?--version requires a value}"; shift 2 ;;
    --revision) revision="${2:?--revision requires a value}"; shift 2 ;;
    --arch) arch="${2:?--arch requires a value}"; shift 2 ;;
    --out) out="${2:?--out requires a path}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown argument: $1 (see --help)" ;;
  esac
done

[[ -n "$binary" ]] || { usage >&2; fail "--binary is required."; }
[[ -n "$version" ]] || { usage >&2; fail "--version is required."; }
[[ -f "$binary" ]] || fail "Binary not found: $binary"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Invalid --version '$version'. Expected 1.2.3."
[[ "$revision" =~ ^[1-9][0-9]*$ ]] || fail "Invalid --revision '$revision'. Expected a positive integer."
[[ -f "$ASSETS_DIR/linux/gitpad.desktop" ]] || fail "Missing desktop entry: $ASSETS_DIR/linux/gitpad.desktop"

for tool in dpkg dpkg-deb dpkg-shlibdeps dpkg-gencontrol desktop-file-validate; do
  require_tool "$tool"
done

mkdir -p "$out"
out="$(cd "$out" && pwd)"

deb_version="${version}-${revision}"
pkg_file="$out/gitpad_${deb_version}_${arch}.deb"

work="$(mktemp -d "${TMPDIR:-/tmp}/gitpad-deb.XXXXXX")"
trap 'rm -rf "$work"' EXIT

pkg_root="$work/debian/gitpad"
mkdir -p "$pkg_root/DEBIAN" \
  "$pkg_root/usr/bin" \
  "$pkg_root/usr/share/applications" \
  "$pkg_root/usr/share/doc/gitpad"

install -Dm755 "$binary" "$pkg_root/usr/bin/gitpad"
install -Dm644 "$ASSETS_DIR/linux/gitpad.desktop" \
  "$pkg_root/usr/share/applications/gitpad.desktop"
desktop-file-validate "$pkg_root/usr/share/applications/gitpad.desktop"

for size in "${ICON_SIZES[@]}"; do
  install -Dm644 "$ASSETS_DIR/linux/hicolor/${size}x${size}/apps/gitpad.png" \
    "$pkg_root/usr/share/icons/hicolor/${size}x${size}/apps/gitpad.png"
done
install -Dm644 "$ASSETS_DIR/logo.svg" \
  "$pkg_root/usr/share/icons/hicolor/scalable/apps/gitpad.svg"

install -Dm644 "$REPO_ROOT/README.md" "$pkg_root/usr/share/doc/gitpad/README.md"

# Debian keeps the licence text in /usr/share/doc/<package>/copyright.
{
  cat "$REPO_ROOT/NOTICE"
  echo
  cat "$REPO_ROOT/LICENSE-AGPL-3.0"
} > "$pkg_root/usr/share/doc/gitpad/copyright"
chmod 644 "$pkg_root/usr/share/doc/gitpad/copyright"

sed "s/@DEB_ARCH@/${arch}/" "$TEMPLATE_DIR/debian-control.in" > "$work/debian/control"
{
  echo "gitpad (${deb_version}) unstable; urgency=medium"
  echo
  echo "  * Release ${version}."
  echo
  echo " -- Gitpad contributors <sumdoll@163.com>  $(date -Ru)"
} > "$work/debian/changelog"

(
  cd "$work"
  dpkg-shlibdeps -Tdebian/substvars "$pkg_root/usr/bin/gitpad"
  dpkg-gencontrol -pgitpad -P"$pkg_root" -Tdebian/substvars
)
dpkg-deb --root-owner-group --build "$pkg_root" "$pkg_file" >/dev/null

name="$(dpkg-deb -f "$pkg_file" Package)"
got_version="$(dpkg-deb -f "$pkg_file" Version)"
got_arch="$(dpkg-deb -f "$pkg_file" Architecture)"
depends="$(dpkg-deb -f "$pkg_file" Depends)"
echo "Depends: $depends"
[[ "$name" == gitpad ]] || fail "Unexpected package name: $name"
[[ "$got_version" == "$deb_version" ]] || fail "Unexpected version: $got_version"
[[ "$got_arch" == "$arch" ]] || fail "Unexpected architecture: $got_arch"
grep -Eq '(^|, )git($|, )' <<<"$depends" || fail "Missing git dependency: $depends"
grep -q 'libc6' <<<"$depends" || fail "Missing shared library dependencies: $depends"
echo "Wrote $pkg_file"
