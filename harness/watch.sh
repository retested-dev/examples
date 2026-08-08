#!/bin/bash
# Polls release feeds of watched tools. Prints repos whose latest release
# changed since the last run. Exit 0 = no changes, exit 10 = changes found.
# No AI involved; safe to run every 6 hours. State in harness/state/.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
STATE_DIR="$DIR/state"
mkdir -p "$STATE_DIR"

# repo -> watched via GitHub releases API (latest tag)
WATCHED=(
  "anthropics/claude-code"
  "openai/codex"
  "modelcontextprotocol/modelcontextprotocol"
)

changed=0
for repo in "${WATCHED[@]}"; do
  slug="${repo//\//_}"
  latest=$(curl -s --max-time 15 "https://api.github.com/repos/$repo/releases/latest" \
    | python3 -c 'import sys,json;print(json.load(sys.stdin).get("tag_name",""))' 2>/dev/null || echo "")
  [ -z "$latest" ] && { echo "warn: no release data for $repo" >&2; continue; }
  state_file="$STATE_DIR/$slug"
  prev=$(cat "$state_file" 2>/dev/null || echo "")
  if [ "$latest" != "$prev" ]; then
    echo "CHANGED $repo $prev -> $latest"
    echo "$latest" > "$state_file"
    changed=1
  fi
done

[ "$changed" -eq 1 ] && exit 10
exit 0
