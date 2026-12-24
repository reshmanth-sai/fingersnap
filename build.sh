#!/bin/zsh
# Builds, checks and installs /Applications/Snap.app, then opens it.
set -e
cd "${0:A:h}"
rm -rf .build
mkdir -p .build/Snap.app/Contents/MacOS
cat > .build/Snap.app/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.snap-toggle</string>
<key>CFBundleName</key><string>Snap</string>
<key>CFBundleExecutable</key><string>Snap</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSUIElement</key><true/>
<key>NSMicrophoneUsageDescription</key><string>Snap listens for finger snaps while its menu bar switch is on. Audio stays on this Mac and is not saved.</string>
<key>NSAppleEventsUsageDescription</key><string>Snap checks whether a slideshow is playing, so it never changes a deck you are editing.</string>
</dict></plist>
P
swiftc -O -suppress-warnings -o .build/Snap.app/Contents/MacOS/Snap Snap.swift
# The same certificate every time keeps macOS permissions across rebuilds. Without one, each build must be approved again.
identity="Snap Local Signing"
if ! security find-certificate -c "$identity" >/dev/null 2>&1; then
  identity="-"
  for service in Microphone Accessibility PostEvent AppleEvents; do tccutil reset $service local.snap-toggle >/dev/null 2>&1 || true; done
  echo "No \"Snap Local Signing\" certificate, so macOS will ask for permissions after every build. See README."
fi
codesign --force --sign "$identity" .build/Snap.app
.build/Snap.app/Contents/MacOS/Snap --check
pkill -f "Snap.app/Contents/MacOS/Snap" || true
rm -rf /Applications/Snap.app
ditto .build/Snap.app /Applications/Snap.app
rm -rf .build
open /Applications/Snap.app
echo "Installed /Applications/Snap.app"
