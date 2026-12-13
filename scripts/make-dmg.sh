#!/bin/bash
# Packs build/AgentDeck.app into build/AgentDeck.dmg: a window with AgentDeck, an arrow to
# Applications (scripts/dmg/settings.py). Run scripts/build-app.sh first, with the same DEVELOPER_ID.
# Needs dmgbuild: pip3 install dmgbuild==2.0.0
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v dmgbuild >/dev/null; then
    echo "dmgbuild is missing. Install it with: pip3 install dmgbuild==2.0.0" >&2
    exit 1
fi
rm -f build/AgentDeck.dmg
dmgbuild -s scripts/dmg/settings.py "Agent Deck" build/AgentDeck.dmg
# Release builds sign the DMG too, so it can be notarized and stapled (scripts/notarize.sh).
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    codesign --sign "$DEVELOPER_ID" --timestamp build/AgentDeck.dmg
fi
echo "Built build/AgentDeck.dmg"
