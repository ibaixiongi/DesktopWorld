#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./Scripts/build.sh
open "dist/桌面背后的世界.app"
