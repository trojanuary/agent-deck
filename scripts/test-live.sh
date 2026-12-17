#!/bin/bash
# Checks that need your real logins: live Claude and Codex usage, cloud sessions,
# Claude app records, hooks and opencode. Run it on your own Mac, never in CI.
# It prints pass or fail with counts only, never tokens, emails or account ids.
# Antigravity is not checked online, on purpose (see "Antigravity safety" in docs/privacy.md).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
"$(swift build -c release --show-bin-path)/AgentSignal" check
