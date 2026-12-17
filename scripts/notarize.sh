#!/bin/bash
# Sends build/AgentSignal.app or build/AgentSignal.dmg to Apple's notary service, waits for the answer
# and staples the ticket to it, so Gatekeeper accepts it even offline. Sign it first (DEVELOPER_ID
# in build-app.sh and make-dmg.sh). Release runs it twice: on the app, then on the DMG made from it.
#
# Needs an App Store Connect API key (Developer role) in:
#   NOTARY_KEY_PATH   the AuthKey_XXXXXXXXXX.p8 file
#   NOTARY_KEY_ID     its 10-character Key ID
#   NOTARY_ISSUER_ID  the Issuer ID shown above the key list in App Store Connect
set -euo pipefail
cd "$(dirname "$0")/.."

TARGET="$1"
: "${NOTARY_KEY_PATH:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER_ID:?}"
AUTH=(--key "$NOTARY_KEY_PATH" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID")

# The notary service takes a zip, DMG or package, not a bare .app.
UPLOAD="$TARGET"
if [[ "$TARGET" == *.app ]]; then
    UPLOAD="build/notarize-upload.zip"
    ditto -c -k --keepParent "$TARGET" "$UPLOAD"
fi

echo "Sending $TARGET to Apple's notary service. This usually takes a few minutes."
RESULT=$(xcrun notarytool submit "$UPLOAD" "${AUTH[@]}" --wait --timeout 1h --output-format json)
STATUS=$(plutil -extract status raw - <<<"$RESULT")
if [[ "$STATUS" != "Accepted" ]]; then
    echo "Notarization ended with status: $STATUS. Apple's log:" >&2
    xcrun notarytool log "$(plutil -extract id raw - <<<"$RESULT")" "${AUTH[@]}" >&2
    exit 1
fi
rm -f build/notarize-upload.zip

xcrun stapler staple "$TARGET"
echo "Notarized and stapled $TARGET"
