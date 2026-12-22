#!/usr/bin/env bash
set -euo pipefail

# Builds the AppImage for Gitpad from an already-built binary.
#
#   scripts/package-gitpad-appimage.sh --binary target/release-local/gitpad \
#       --version 0.3.0 --arch x86_64 --appimagetool /path/to/appimagetool-x86_64.AppImage \
#       --out dist
#
# The AppDir follows crates/gitpad/assets/linux: the binary, desktop entry,
# hicolor icons and README. Like upstream GitComet's AppImage, it does not
# bundle system libraries; AppRun execs usr/bin/gitpad from the mounted image.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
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
Usage: scripts/package-gitpad-appimage.sh --binary PATH --version VERSION
                                         --appimagetool PATH [--arch ARCH] [--out DIR]

  --binary PATH       release binary to package (usually target/release-local/gitpad)
  --version VERSION   product version, e.g. 0.3.0
  --appimagetool PATH appimagetool AppImage (run with --appimage-extract-and-run)
  --arch ARCH         AppImage architecture, default the host's mapping (x86_64 or aarch64)
  --out DIR           output directory, default ./dist

Writes DIR/gitpad-<version>-linux-<arch>.AppImage.
EOF
}

binary=""
version=""
appimagetool=""
case "$(uname -m)" in
  x86_64) arch="x86_64" ;;
  aarch64|arm64) arch="aarch64" ;;
  *) arch="$(uname -m)" ;;
esac
out="${REPO_ROOT}/dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --binary) binary="${2:?--binary requires a path}"; shift 2 ;;
    --version) version="${2:?--version requires a value}"; shift 2 ;;
    --appimagetool) appimagetool="${2:?--appimagetool requires a path}"; shift 2 ;;
    --arch) arch="${2:?--arch requires a value}"; shift 2 ;;
    --out) out="${2:?--out requires a path}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown argument: $1 (see --help)" ;;
  esac
done

[[ -n "$binary" ]] || { usage >&2; fail "--binary is required."; }
[[ -n "$version" ]] || { usage >&2; fail "--version is required."; }
[[ -n "$appimagetool" ]] || { usage >&2; fail "--appimagetool is required."; }
[[ -f "$binary" ]] || fail "Binary not found: $binary"
[[ -x "$appimagetool" ]] || fail "appimagetool not found or not executable: $appimagetool"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Invalid --version '$version'. Expected 1.2.3."
[[ -f "$ASSETS_DIR/linux/gitpad.desktop" ]] || fail "Missing desktop entry: $ASSETS_DIR/linux/gitpad.desktop"

for tool in desktop-file-validate; do
  require_tool "$tool"
done

mkdir -p "$out"
out="$(cd "$out" && pwd)"

appimage="$out/gitpad-${version}-linux-${arch}.AppImage"

work="$(mktemp -d "${TMPDIR:-/tmp}/gitpad-appimage.XXXXXX")"
trap 'rm -rf "$work"' EXIT

appdir="$work/AppDir"
mkdir -p "$appdir/usr/bin" \
  "$appdir/usr/share/applications" \
  "$appdir/usr/share/icons/hicolor" \
  "$appdir/usr/share/doc/gitpad"

install -Dm755 "$binary" "$appdir/usr/bin/gitpad"
install -Dm644 "$ASSETS_DIR/linux/gitpad.desktop" \
  "$appdir/usr/share/applications/gitpad.desktop"
install -Dm644 "$ASSETS_DIR/linux/gitpad.desktop" "$appdir/gitpad.desktop"
desktop-file-validate "$appdir/gitpad.desktop"

for size in "${ICON_SIZES[@]}"; do
  install -Dm644 "$ASSETS_DIR/linux/hicolor/${size}x${size}/apps/gitpad.png" \
    "$appdir/usr/share/icons/hicolor/${size}x${size}/apps/gitpad.png"
done
install -Dm644 "$ASSETS_DIR/logo.svg" \
  "$appdir/usr/share/icons/hicolor/scalable/apps/gitpad.svg"
install -Dm644 "$ASSETS_DIR/linux/hicolor/512x512/apps/gitpad.png" "$appdir/gitpad.png"

install -Dm644 "$REPO_ROOT/README.md" "$appdir/usr/share/doc/gitpad/README.md"
install -Dm644 "$REPO_ROOT/NOTICE" "$appdir/usr/share/doc/gitpad/NOTICE"
install -Dm644 "$REPO_ROOT/LICENSE-AGPL-3.0" "$appdir/usr/share/doc/gitpad/LICENSE-AGPL-3.0"

cat > "$appdir/AppRun" <<'APPRUN'
#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "${HERE}/usr/bin/gitpad" "$@"
APPRUN
chmod +x "$appdir/AppRun"

ARCH="$arch" "$appimagetool" --appimage-extract-and-run \
  "$appdir" "$appimage"
[[ -s "$appimage" ]] || fail "appimagetool did not produce $appimage"
echo "Wrote $appimage"
