#!/bin/bash
# Build MikroTikMonitor and assemble "MikroTik Monitor.app" in ./build
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/MikroTik Monitor.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp .build/release/MikroTikMonitor "$APP/Contents/MacOS/MikroTikMonitor"
cp Info.plist "$APP/Contents/Info.plist"
if [ -f AppIcon.icns ]; then
    cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

codesign --force --sign - "$APP"

echo "Built: $APP"
