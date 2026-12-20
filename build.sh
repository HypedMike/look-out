#!/bin/zsh
# Builds LookOut.app. Pass "install" to copy it to ~/Applications and launch it.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/LookOut.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -swift-version 5 \
  -target "$(uname -m)-apple-macos13.0" \
  -o "$APP/Contents/MacOS/LookOut" \
  Sources/*.swift

# App icon (also used by notifications).
ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"
swift Tools/make-icon.swift "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Look Out</string>
  <key>CFBundleDisplayName</key><string>Look Out</string>
  <key>CFBundleIdentifier</key><string>local.lookout.app</string>
  <key>CFBundleExecutable</key><string>LookOut</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "install" ]]; then
  mkdir -p ~/Applications
  pkill -x LookOut 2>/dev/null || true
  rm -rf ~/Applications/LookOut.app
  cp -R "$APP" ~/Applications/
  # Make Launch Services / Notification Center pick up the new icon.
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f ~/Applications/LookOut.app
  open ~/Applications/LookOut.app
  echo "Installed to ~/Applications/LookOut.app and launched"
fi
