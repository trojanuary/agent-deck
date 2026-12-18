#!/bin/bash
# Runs all tests and writes a pass/fail table to build/TEST-REPORT.md.
# Works the same on your Mac and on a GitHub Actions macOS runner.
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p build

swift test 2>&1 | tee build/test-output.txt
status=${PIPESTATUS[0]}

{
    echo "# AgentSignal test report"
    echo
    echo "Run: $(date '+%Y-%m-%d %H:%M %Z') on $(sw_vers -productName) $(sw_vers -productVersion), $(swift --version 2>&1 | head -1)"
    echo
    passed=$(grep -cE "Test Case .* passed" build/test-output.txt)
    failed=$(grep -cE "Test Case .* failed" build/test-output.txt)
    echo "**$passed passed, $failed failed**"
    echo
    echo "| Result | Group | Test | Time |"
    echo "| --- | --- | --- | --- |"
    # Lines look like: Test Case '-[AgentSignalTests.StatusTests test_S01_claudeEvents…]' passed (0.001 seconds).
    grep -E "Test Case '-\[.*\]' (passed|failed)" build/test-output.txt \
      | sed -E "s/.*'-\[AgentSignalTests\.([A-Za-z]+) (test_[A-Za-z0-9_]+)\]' (passed|failed) \(([0-9.]+) seconds\).*/\3|\1|\2|\4s/" \
      | awk -F'|' '{ mark = ($1 == "passed") ? "✅ pass" : "❌ FAIL"; print "| " mark " | " $2 " | " $3 " | " $4 " |" }'
    if [ "$failed" != "0" ]; then
        echo
        echo "## Failures"
        echo
        echo '```'
        grep -E "error: .*XCTAssert|: error: " build/test-output.txt | head -50
        echo '```'
    fi
} > build/TEST-REPORT.md

echo
echo "Report: build/TEST-REPORT.md"
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    echo "::notice title=XCTest results::$passed passed, $failed failed"
fi
if [[ "$status" == 0 && "$passed" == 0 ]]; then
    echo "No passing XCTest cases found. Check build/test-output.txt before releasing." >&2
    exit 1
fi
exit $status
