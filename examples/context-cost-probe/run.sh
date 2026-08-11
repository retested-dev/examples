#!/bin/bash
# Proves the chapter 2 cost claims: a fresh session already costs tens of
# thousands of input tokens, and a bloated CLAUDE.md makes every turn
# costlier while a lean one does the same job. Three tiny Haiku calls.
set -euo pipefail

MODEL=claude-haiku-4-5
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Runs the same one-word task in a dir, prints "<total input tokens> <result>".
# Total input = fresh + cache-written + cache-read tokens: the whole window.
ask() {
  local out
  out=$(cd "$1" && claude -p "Reply with exactly: PROBE-OK" \
    --model "$MODEL" --output-format json --max-turns 1 2>/dev/null)
  printf '%s' "$out" | python3 -c '
import sys, json
d = json.load(sys.stdin)
u = d["usage"]
total = (u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0)
         + u.get("cache_read_input_tokens", 0))
print(total, d.get("result", "").strip())'
}

mkdir "$work/base" "$work/lean" "$work/fat"
printf 'Answer in one word when possible.\n' > "$work/lean/CLAUDE.md"
python3 - "$work/fat/CLAUDE.md" <<'PY'
import sys
lines = [f"- Rule {i}: always remember consideration number {i} before acting.\n"
         for i in range(1500)]
open(sys.argv[1], "w").writelines(["# Project instructions\n"] + lines)
PY

read -r base_tokens _           <<<"$(ask "$work/base")"
read -r lean_tokens lean_result <<<"$(ask "$work/lean")"
read -r fat_tokens  fat_result  <<<"$(ask "$work/fat")"

echo "input tokens: baseline=$base_tokens lean=$lean_tokens fat=$fat_tokens"

fail() { echo "FAIL: $1" >&2; exit 1; }
[ "$lean_result" = "PROBE-OK" ] || fail "lean run did not complete task: $lean_result"
[ "$fat_result" = "PROBE-OK" ]  || fail "fat run did not complete task: $fat_result"
[ "$base_tokens" -ge 10000 ] || \
  fail "empty session cost only $base_tokens tokens; chapter claims tens of thousands"
[ "$fat_tokens" -gt "$lean_tokens" ] || \
  fail "bloated CLAUDE.md ($fat_tokens) not costlier than lean ($lean_tokens)"
