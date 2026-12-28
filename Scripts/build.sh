#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
CONFIG="${1:-release}"
APP="$ROOT/dist/桌面背后的世界.app"
CONTENTS="$APP/Contents"
ICONSET="$ROOT/.build/City.iconset"
BUILD_ARGS=(--configuration "$CONFIG")
if [[ "${2:-native}" == "universal" ]]; then
    BUILD_ARGS+=(--arch arm64 --arch x86_64)
fi
swift build "${BUILD_ARGS[@]}"
BIN="$(swift build "${BUILD_ARGS[@]}" --show-bin-path)"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources" "$ICONSET"
cp Resources/Info.plist "$CONTENTS/Info.plist"
plutil -lint "$CONTENTS/Info.plist"
"$BIN/WorldPreview" "$ICONSET/icon_512x512@2x.png" icon
for SIDE in 16 32 128 256 512; do
    sips -z "$SIDE" "$SIDE" "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_${SIDE}x$SIDE.png" >/dev/null
    if [[ "$SIDE" != 512 ]]; then
        PIXELS="$((SIDE*2))"
        sips -z "$PIXELS" "$PIXELS" "$ICONSET/icon_512x512@2x.png" --out "$ICONSET/icon_${SIDE}x$SIDE@2x.png" >/dev/null
    fi
done
iconutil --convert icns -o "$CONTENTS/Resources/City.icns" "$ICONSET"
xcrun swift -module-cache-path "$ROOT/.build/modules" Scripts/StripMetadata.swift "$CONTENTS/Resources/City.icns"
if [[ "$CONFIG" == "release" ]]; then
    # SwiftPM leaves object paths in the Mach-O symbol table. Work on a copy
    # so local debugging and the original build products stay intact.
    STAGING="$(mktemp -d "$ROOT/.build/stripped.XXXXXX")"
    xcrun strip -S -x -o "$STAGING/DesktopWorld" "$BIN/DesktopWorld"
    install -m 755 "$STAGING/DesktopWorld" "$CONTENTS/MacOS/DesktopWorld"
else
    install -m 755 "$BIN/DesktopWorld" "$CONTENTS/MacOS/DesktopWorld"
fi
codesign --force --sign - --timestamp=none "$APP"
codesign --verify --strict --verbose=1 "$APP"
echo "$APP"
