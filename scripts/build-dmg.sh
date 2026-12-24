#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

ARCH=""
MPV_APP=""
OUT_DMG=""

usage() {
  cat <<'EOF'
Usage: build-dmg.sh --arch <intel|arm64> --mpv-app <path-to-mpv.app> [--out <output.dmg>]

Options:
  --arch     Target architecture: intel or arm64
  --mpv-app  Path to source mpv.app bundle (treated as strictly read-only)
  --out      Output .dmg path (defaults to ./dist/MasterPlayer-Intel.dmg or ./dist/MasterPlayer-AppleSilicon.dmg)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --arch)
      ARCH="${2:-}"
      shift 2
      ;;
    --mpv-app)
      MPV_APP="${2:-}"
      shift 2
      ;;
    --out)
      OUT_DMG="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -z "$ARCH" || -z "$MPV_APP" ]]; then
  echo "Error: --arch and --mpv-app are required." >&2
  usage >&2
  exit 1
fi

case "$ARCH" in
  intel)
    SWIFT_TARGET="x86_64-apple-macosx12.0"
    DEFAULT_OUT="$ROOT_DIR/dist/MasterPlayer-Intel.dmg"
    ;;
  arm64)
    SWIFT_TARGET="arm64-apple-macosx12.0"
    DEFAULT_OUT="$ROOT_DIR/dist/MasterPlayer-AppleSilicon.dmg"
    ;;
  *)
    echo "Error: --arch must be 'intel' or 'arm64' (got '$ARCH')." >&2
    exit 1
    ;;
esac

if [[ -z "$OUT_DMG" ]]; then
  OUT_DMG="$DEFAULT_OUT"
fi

if [[ ! -d "$MPV_APP" ]]; then
  echo "Error: Source mpv app bundle not found: $MPV_APP" >&2
  exit 1
fi

if [[ ! -d "$ROOT_DIR/config" ]]; then
  echo "Error: Config directory not found: $ROOT_DIR/config" >&2
  exit 1
fi

if [[ ! -f "$ROOT_DIR/src/main.swift" ]]; then
  echo "Error: Swift launcher source not found: $ROOT_DIR/src/main.swift" >&2
  exit 1
fi

# Resolve output path cleanly and ensure destination directory exists.
OUT_DIR="$(dirname "$OUT_DMG")"
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
OUT_DMG="$OUT_DIR/$(basename "$OUT_DMG")"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/master-player-build.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

STAGE_DIR="$TMP_DIR/stage"
DMG_DIR="$TMP_DIR/dmg"
STAGED_APP="$STAGE_DIR/Master Player.app"
mkdir -p "$STAGE_DIR" "$DMG_DIR"

echo "==> Staging mpv.app (read-only copy)..."
ditto --noqtn "$MPV_APP" "$STAGED_APP"

# Remove any Finder custom icon file ("Icon\r") or detritus metadata on the staged copy.
find "$STAGED_APP" -type f -name $'Icon\r' -delete
xattr -cr "$STAGED_APP" 2>/dev/null || true

# Embed ./config/ into Contents/Resources/config/
echo "==> Embedding config/..."
mkdir -p "$STAGED_APP/Contents/Resources"
rm -rf "$STAGED_APP/Contents/Resources/config"
mkdir -p "$STAGED_APP/Contents/Resources/config"
rsync -a \
  --exclude='watch_later/' \
  --exclude='disabled-scripts/' \
  --exclude='.DS_Store' \
  "$ROOT_DIR/config/" "$STAGED_APP/Contents/Resources/config/"
chmod -R u+rwX,go+rX "$STAGED_APP/Contents/Resources/config"

# Build or copy app icon if present in ./assets/
if [[ -f "$ROOT_DIR/assets/logo.icns" ]]; then
  echo "==> Copying assets/logo.icns..."
  cp "$ROOT_DIR/assets/logo.icns" "$STAGED_APP/Contents/Resources/icon.icns"
elif [[ -f "$ROOT_DIR/assets/logo.png" ]]; then
  echo "==> Generating icon.icns from assets/logo.png..."
  ICONSET_DIR="$TMP_DIR/icon.iconset"
  mkdir -p "$ICONSET_DIR"
  SRC_PNG="$ROOT_DIR/assets/logo.png"
  for size in 16 32 128 256 512; do
    double=$((size * 2))
    sips -s format png -z "$size" "$size" "$SRC_PNG" --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
    sips -s format png -z "$double" "$double" "$SRC_PNG" --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET_DIR" -o "$STAGED_APP/Contents/Resources/icon.icns"
else
  echo "==> No assets/logo.{icns,png} found; keeping existing icon.icns from source bundle."
fi

# Compile native Swift AppKit launcher
echo "==> Compiling MasterPlayerLauncher for $SWIFT_TARGET..."
swiftc -O -target "$SWIFT_TARGET" \
  "$ROOT_DIR/src/main.swift" \
  -o "$STAGED_APP/Contents/MacOS/MasterPlayerLauncher"
chmod 755 "$STAGED_APP/Contents/MacOS/MasterPlayerLauncher"

# Update Info.plist while preserving mpv CFBundleDocumentTypes
PLIST="$STAGED_APP/Contents/Info.plist"
echo "==> Updating Info.plist..."
plutil -replace CFBundleExecutable -string "MasterPlayerLauncher" "$PLIST"
plutil -replace CFBundleIdentifier -string "com.masterplayer.app" "$PLIST"
plutil -replace CFBundleName -string "Master Player" "$PLIST"
plutil -replace CFBundleDisplayName -string "Master Player" "$PLIST"
plutil -replace CFBundleIconFile -string "icon.icns" "$PLIST"

for key in LSEnvironment CFBundleIconName; do
  if plutil -extract "$key" xml1 -o /dev/null "$PLIST" 2>/dev/null; then
    plutil -remove "$key" "$PLIST"
  fi
done
plutil -lint "$PLIST"

# Sign inside-out (ad-hoc)
echo "==> Signing bundle inside-out..."
if [[ -d "$STAGED_APP/Contents/MacOS/lib" ]]; then
  while IFS= read -r -d '' dylib; do
    codesign --force --sign - "$dylib"
  done < <(find "$STAGED_APP/Contents/MacOS/lib" -type f -name '*.dylib' -print0)
fi
if [[ -d "$STAGED_APP/Contents/Frameworks" ]]; then
  while IFS= read -r -d '' item; do
    codesign --force --sign - "$item"
  done < <(find "$STAGED_APP/Contents/Frameworks" -maxdepth 2 \( -type f -name '*.dylib' -o -type d -name '*.framework' \) -print0)
fi

codesign --force --sign - "$STAGED_APP/Contents/MacOS/mpv"
codesign --force --sign - "$STAGED_APP/Contents/MacOS/MasterPlayerLauncher"
codesign --force --sign - -i "com.masterplayer.app" "$STAGED_APP"

echo "==> Verifying code signature..."
codesign --verify --deep --strict --verbose=2 "$STAGED_APP"

# Build compressed UDZO DMG with /Applications symlink
echo "==> Creating compressed UDZO DMG: $OUT_DMG"
ditto "$STAGED_APP" "$DMG_DIR/Master Player.app"
ln -s /Applications "$DMG_DIR/Applications"
rm -f "$OUT_DMG"
hdiutil create \
  -volname "Master Player" \
  -srcfolder "$DMG_DIR" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$OUT_DMG"

SIZE="$(du -sh "$OUT_DMG" | awk '{print $1}')"
echo "==> Done: $OUT_DMG ($SIZE)"
