#!/bin/bash
# Proves: Claude Code runs fully headless on subscription auth and returns
# parseable JSON. Handbook chapter 11. Costs one tiny Haiku call.
set -euo pipefail

out=$(claude -p "Reply with exactly: RETESTED-OK" \
  --model claude-haiku-4-5 --output-format json --max-turns 1 2>/dev/null)

result=$(printf '%s' "$out" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("result",""))')

if [ "$result" = "RETESTED-OK" ]; then
  exit 0
else
  echo "expected RETESTED-OK, got: $result" >&2
  exit 1
fi
