#!/bin/bash
# Runs one example (or all) and appends a JSONL row per example to
# results/log.jsonl. Usage: ./harness/run-example.sh [example-name|all]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-all}"
LOG="$ROOT/results/log.jsonl"
mkdir -p "$ROOT/results"

CLAUDE_VERSION=$(claude --version 2>/dev/null | head -1 || echo "unknown")

run_one() {
  local name="$1" dir="$ROOT/examples/$1"
  [ -x "$dir/run.sh" ] || { echo "skip $name: no run.sh" >&2; return; }
  local start end pass
  start=$(date +%s)
  if (cd "$dir" && ./run.sh >/dev/null 2>&1); then pass=true; else pass=false; fi
  end=$(date +%s)
  python3 - "$name" "$pass" "$((end-start))" "$CLAUDE_VERSION" <<'PY' >> "$LOG"
import json, sys, datetime
name, passed, secs, ver = sys.argv[1:5]
print(json.dumps({
  "ts": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
  "example": name, "pass": passed == "true", "duration_s": int(secs),
  "claude_version": ver}))
PY
  echo "$name: pass=$pass"
}

if [ "$TARGET" = "all" ]; then
  for d in "$ROOT"/examples/*/; do run_one "$(basename "$d")"; done
else
  run_one "$TARGET"
fi
