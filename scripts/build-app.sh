#!/bin/bash
# Builds AgentDeck.app into ./build. Pass --install to also copy it to /Applications and open it.
# Set DEVELOPER_ID to sign it for release (see below); without it, it needs no Apple account.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
APP=build/AgentDeck.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/AgentDeck" "$APP/Contents/MacOS/AgentDeck"

# App icon: every size macOS wants, made from the one 1024 px PNG.
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>app.agentdeck.AgentDeck</string>
    <key>CFBundleName</key><string>Agent Deck</string>
    <key>CFBundleDisplayName</key><string>Agent Deck</string>
    <key>CFBundleExecutable</key><string>AgentDeck</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION:-0.1.0}</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSAppleEventsUsageDescription</key><string>Agent Deck brings the terminal tab of an agent session to the front.</string>
</dict>
</plist>
PLIST

# Signing, the first that applies:
# - DEVELOPER_ID set (release builds): that Developer ID certificate, with the hardened runtime and a
#   secure timestamp, which notarization needs. "Developer ID Application" is enough if the keychain
#   has only one. Then run scripts/notarize.sh on the app.
# - The local "Agent Deck Local" certificate if this Mac has one, so the app keeps the same identity
#   from build to build (macOS ties notification permission to it).
# - Otherwise ad hoc. Fine for running your own build; Gatekeeper blocks it on other Macs.
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    codesign --force --sign "$DEVELOPER_ID" --options runtime --timestamp \
        --entitlements Resources/AgentDeck.entitlements "$APP"
else
    IDENTITY="-"
    if security find-certificate -c "Agent Deck Local" >/dev/null 2>&1; then IDENTITY="Agent Deck Local"; fi
    codesign --force --sign "$IDENTITY" "$APP"
fi
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x AgentDeck || true
    while pgrep -x AgentDeck >/dev/null; do sleep 0.2; done   # wait until the old copy has quit
    rm -rf /Applications/AgentDeck.app
    # Move, not copy: with a second copy around, macOS can mix them up and block notifications.
    mv "$APP" /Applications/
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$PWD/$APP" 2>/dev/null || true
    open /Applications/AgentDeck.app
    echo "Installed to /Applications/AgentDeck.app"
fi
