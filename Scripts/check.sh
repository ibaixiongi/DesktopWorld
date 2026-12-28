#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift test
./Scripts/build.sh
APP="dist/桌面背后的世界.app"
OUT="$PWD/.build/verification-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
"$APP/Contents/MacOS/DesktopWorld" --smoke-test "$OUT"
grep -q '^Completed with 0 failures' "$OUT/report.txt"
echo "Screenshots and checks are in $OUT"
