#!/bin/bash
# Installs build/AgentSignal.dmg the way the README says, and checks what a person will see: the
# drag-to-Applications window, a valid signature, and Gatekeeper's verdict on first launch.
#
# By default it expects a release build: Developer ID, hardened runtime, notarized and stapled,
# so Gatekeeper opens it without a prompt. Pass --unsigned to check a build made without
# DEVELOPER_ID instead: then Gatekeeper must block it, as it would on someone else's Mac.
set -euo pipefail
cd "$(dirname "$0")/.."

UNSIGNED=false
if [[ "${1:-}" == "--unsigned" ]]; then UNSIGNED=true; fi

# With Gatekeeper turned off, spctl accepts everything, so its answer would prove nothing.
GATEKEEPER=$(spctl --status || true)   # it exits non-zero when assessments are off
if [[ "$GATEKEEPER" != *"assessments enabled"* ]]; then
    echo "Gatekeeper is turned off on this Mac (spctl --status: $GATEKEEPER)."
    echo "This check can't tell what a person will see. Turn it on with: sudo spctl --global-enable"
    exit 1
fi

MOUNT=/Volumes/AgentSignalCheck
hdiutil attach build/AgentSignal.dmg -nobrowse -mountpoint "$MOUNT" >/dev/null
trap 'hdiutil detach -force "$MOUNT" >/dev/null' EXIT
test -L "$MOUNT/Applications" || { echo "The DMG has no Applications shortcut"; exit 1; }
test -f "$MOUNT/.background.tiff" || { echo "The DMG has no window background"; exit 1; }
rm -rf build/installed && mkdir -p build/installed
ditto "$MOUNT/AgentSignal.app" build/installed/AgentSignal.app
APP=build/installed/AgentSignal.app
codesign --verify --deep --strict "$APP"

if $UNSIGNED; then
    if spctl --assess --type execute "$APP" 2>/dev/null; then
        echo "Gatekeeper accepted an unsigned build. Expected it to block the first launch."
        exit 1
    fi
    echo "DMG checks passed (unsigned build: Gatekeeper blocks it, as expected)"
    exit 0
fi

SIGNATURE=$(codesign --display --verbose=2 "$APP" 2>&1)
grep -q "^Authority=Developer ID Application" <<<"$SIGNATURE" || { echo "The app isn't signed with a Developer ID"; exit 1; }
grep -q "flags=.*runtime" <<<"$SIGNATURE" || { echo "The app isn't signed with the hardened runtime"; exit 1; }
xcrun stapler validate build/AgentSignal.dmg
xcrun stapler validate "$APP"

# Gatekeeper's verdict, as on first launch: "source=Notarized Developer ID" means it opens without
# a prompt. Anything else means the person would see a warning.
VERDICT=$(spctl --assess --type execute --verbose=2 "$APP" 2>&1) || { echo "Gatekeeper rejected the app: $VERDICT"; exit 1; }
grep -q "source=Notarized Developer ID" <<<"$VERDICT" || { echo "Gatekeeper didn't see a notarized app: $VERDICT"; exit 1; }
VERDICT=$(spctl --assess --type open --context context:primary-signature --verbose=2 build/AgentSignal.dmg 2>&1) \
    || { echo "Gatekeeper rejected the DMG: $VERDICT"; exit 1; }
grep -q "source=Notarized Developer ID" <<<"$VERDICT" || { echo "Gatekeeper didn't see a notarized DMG: $VERDICT"; exit 1; }
echo "DMG checks passed (Developer ID, notarized and stapled: Gatekeeper accepts it)"
