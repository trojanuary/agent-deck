#!/bin/bash
# Fails if a tracked file looks like it holds a secret or personal data.
# CI runs it on every push. Run it yourself before pushing too.
set -euo pipefail
cd "$(dirname "$0")/.."

# Made-up values the tests, demo data and docs are allowed to use.
ALLOWED='/Users/(you|me|x|runner|Shared)$|@(([a-z]+\.)?example\.(com|org)|company\.com|anthropic\.com|users\.noreply\.github\.com|github\.com)$|@[0-9]+x\.(png|jpg)$'

SECRETS='sk-ant-[A-Za-z0-9_-]{10,}|sk-[A-Za-z0-9]{32,}|gh[pousr]_[A-Za-z0-9]{30,}|xox[abp]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.|BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY'
PERSONAL='/Users/[A-Za-z0-9._-]+|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}'

files() { git ls-files -z | { grep -zv "^scripts/check-leaks.sh$" || true; }; }

git ls-files --error-unmatch README.md >/dev/null   # stop if this is not a git checkout
secrets=$(files | xargs -0 grep -nIE "$SECRETS" -- 2>/dev/null || true)
personal=$(files | xargs -0 grep -nIoE "$PERSONAL" -- 2>/dev/null | grep -vE "$ALLOWED" || true)

if [ -n "$secrets$personal" ]; then
    echo "❌ Found what looks like secrets or personal data:"
    [ -n "$secrets" ] && echo "$secrets"
    [ -n "$personal" ] && echo "$personal"
    exit 1
fi
echo "✅ No secrets or personal data found in tracked files."
