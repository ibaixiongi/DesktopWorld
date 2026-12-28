#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./Scripts/build.sh release universal
NAME="桌面背后的世界"
APP="dist/$NAME.app"
ARCHIVE="dist/$NAME-macOS.zip"
BINARY="Contents/MacOS/DesktopWorld"
STAGE="$(mktemp -d "$PWD/.build/package.XXXXXX")"
for ARCH in arm64 x86_64; do
    lipo "$APP/$BINARY" -verify_arch "$ARCH"
done
python3 Scripts/make_archive.py "$APP" "$STAGE/application.zip"
ditto -x -k "$STAGE/application.zip" "$STAGE/check"
codesign --verify --all-architectures --strict --verbose=1 "$STAGE/check/$NAME.app"
cmp "$APP/$BINARY" "$STAGE/check/$NAME.app/$BINARY"
mv -f "$STAGE/application.zip" "$ARCHIVE"
echo "Verified $STAGE/check/$NAME.app"
echo "$PWD/$ARCHIVE"
