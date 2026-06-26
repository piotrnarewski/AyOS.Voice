#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCHEME="AyOSVoice"
APP_NAME="AyOSVoice.app"
DERIVED_DATA="$ROOT_DIR/.xcodebuild"
PRODUCTS="$DERIVED_DATA/Build/Products/Release"
APP="$ROOT_DIR/.build/$APP_NAME"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
EXECUTABLE="$PRODUCTS/AyOSVoice"
INFO_PLIST="$ROOT_DIR/Sources/AyOSVoice/Resources/Info.plist"
ENTITLEMENTS="$ROOT_DIR/AyOSVoice.entitlements"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

cd "$ROOT_DIR"

xcodebuild \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  build 2>&1 | tee build.log

test -x "$EXECUTABLE" || {
  echo "ERROR: release executable was not built: $EXECUTABLE"
  exit 1
}

rm -rf "$APP"
mkdir -p "$MACOS" "$RESOURCES"

cp "$EXECUTABLE" "$MACOS/AyOSVoice"
cp "$INFO_PLIST" "$CONTENTS/Info.plist"
chmod 755 "$MACOS/AyOSVoice"

find "$PRODUCTS" -maxdepth 1 -name "*.bundle" -type d -exec cp -R {} "$RESOURCES/" \;

EXECUTABLE_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$CONTENTS/Info.plist")

test -x "$MACOS/$EXECUTABLE_NAME" || {
  echo "ERROR: app bundle is incomplete: missing executable: $MACOS/$EXECUTABLE_NAME"
  exit 1
}

test -d "$RESOURCES/mlx-swift_Cmlx.bundle" || {
  echo "ERROR: mlx-swift_Cmlx.bundle not found. MLX Metal shaders were not bundled."
  exit 1
}

test -f "$RESOURCES/mlx-swift_Cmlx.bundle/Contents/Resources/default.metallib" || {
  echo "ERROR: default.metallib is still missing from app bundle"
  exit 1
}

codesign --force --deep --sign "$SIGN_IDENTITY" --entitlements "$ENTITLEMENTS" "$APP"

echo "$APP"
