#!/bin/bash
# Proves: instruction files are paid for on every run, and a bloated one
# costs measurably more than a lean one for the same task. Records the
# baseline cost of a near-empty session. Handbook chapter 2 (2.1, 2.6).
# Costs three tiny Haiku calls.
set -euo pipefail

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

TASK="Reply with exactly: PROBE-OK"

probe() { # $1 = dir; prints "<total_input_tokens> <result>"
  local out
  out=$(cd "$1" && claude -p "$TASK" --model claude-haiku-4-5 \
    --output-format json --max-turns 1 2>/dev/null)
  printf '%s' "$out" | python3 -c '
import sys, json
d = json.load(sys.stdin)
u = d.get("usage", {})
total = (u.get("input_tokens", 0)
         + u.get("cache_creation_input_tokens", 0)
         + u.get("cache_read_input_tokens", 0))
print(total, d.get("result", "").strip())'
}

mkdir -p "$WORK/empty" "$WORK/lean" "$WORK/bloated"

printf 'Answer in one short line.\n' > "$WORK/lean/CLAUDE.md"

# ~400 lines of plausible but useless instruction bloat
python3 - "$WORK/bloated/CLAUDE.md" <<'PY'
import sys
lines = ["Answer in one short line.", ""]
for i in range(400):
    lines.append(
        f"- Legacy note {i}: keep function names in module {i} unchanged "
        f"unless ticket {1000+i} says otherwise. See wiki page {i} for "
        f"the full history of this rule.")
open(sys.argv[1], "w").write("\n".join(lines) + "\n")
PY

read -r base_tokens base_result <<< "$(probe "$WORK/empty")"
read -r lean_tokens lean_result <<< "$(probe "$WORK/lean")"
read -r fat_tokens  fat_result  <<< "$(probe "$WORK/bloated")"

echo "baseline (empty dir):    $base_tokens input tokens"
echo "lean CLAUDE.md:          $lean_tokens input tokens, result: $lean_result"
echo "bloated CLAUDE.md:       $fat_tokens input tokens, result: $fat_result"

fail=0
[ "$base_tokens" -gt 0 ] || { echo "FAIL: no baseline usage reported" >&2; fail=1; }
[ "$lean_result" = "PROBE-OK" ] || { echo "FAIL: lean run result: $lean_result" >&2; fail=1; }
[ "$fat_result" = "PROBE-OK" ] || { echo "FAIL: bloated run result: $fat_result" >&2; fail=1; }
[ "$fat_tokens" -gt "$lean_tokens" ] || {
  echo "FAIL: bloated ($fat_tokens) not more expensive than lean ($lean_tokens)" >&2
  fail=1
}
exit $fail
