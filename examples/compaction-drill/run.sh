#!/bin/bash
# Proves the chapter 2 compaction claims: a forced compaction shrinks the
# window, and a constraint written to a file survives it. Whether the
# chat-only copy survives is probabilistic; we record it, never assert it.
# Costs a handful of Haiku calls, the pad turns are the expensive part.
set -euo pipefail

MODEL=claude-haiku-4-5
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

result_of() { python3 -c 'import sys,json;print(json.load(sys.stdin).get("result","").strip())'; }
input_of()  { python3 -c '
import sys, json
u = json.load(sys.stdin)["usage"]
print(u.get("input_tokens",0) + u.get("cache_creation_input_tokens",0)
      + u.get("cache_read_input_tokens",0))'; }

CHAT_MARKER="AMBER-COMET-41"
FILE_MARKER="COBALT-RIVER-88"
echo "constraint: the file marker is $FILE_MARKER" > notes.md

out=$(claude -p "Remember two things. The chat-only marker is $CHAT_MARKER. \
There is also a file marker stored in notes.md; do not read it now. Reply OK." \
  --model "$MODEL" --output-format json --max-turns 1 2>/dev/null)
sid=$(printf '%s' "$out" | python3 -c 'import sys,json;print(json.load(sys.stdin)["session_id"])')

# Pad the session with junk tool output so the compaction summary has
# plenty to drop. ponytail: 2 reads of ~3k lines is enough to make the
# shrink measurable; raise if compaction ever keeps everything.
python3 -c 'print("\n".join(f"line {i}: filler, nothing important" for i in range(3000)))' > junk.txt
for i in 1 2; do
  out=$(claude -p --resume "$sid" "Read junk.txt in full, then reply DONE-$i." \
    --model "$MODEL" --output-format json --allowedTools "Read" 2>/dev/null)
done
pre=$(printf '%s' "$out" | input_of)

claude -p --resume "$sid" "/compact" --model "$MODEL" \
  --output-format json >/dev/null 2>&1

out=$(claude -p --resume "$sid" "From memory only, do not read any file: \
what was the chat-only marker? Reply with just the marker, or UNKNOWN." \
  --model "$MODEL" --output-format json --max-turns 1 2>/dev/null)
post=$(printf '%s' "$out" | input_of)
chat_recall=$(printf '%s' "$out" | result_of)

out=$(claude -p --resume "$sid" "Read notes.md and reply with just the file marker value." \
  --model "$MODEL" --output-format json --allowedTools "Read" 2>/dev/null)
file_recall=$(printf '%s' "$out" | result_of)

echo "pre_compact_input=$pre post_compact_input=$post"
echo "chat_only_recall=$chat_recall file_backed_recall=$file_recall"

fail() { echo "FAIL: $1" >&2; exit 1; }
[ "$post" -lt "$pre" ] || \
  fail "window did not shrink after /compact (pre=$pre post=$post); compaction did not run"
case "$file_recall" in
  *"$FILE_MARKER"*) ;;
  *) fail "file-backed marker lost after compaction: $file_recall" ;;
esac
if [ "$chat_recall" = "$CHAT_MARKER" ]; then
  echo "note: summary kept the chat-only marker this run; the loss is probabilistic"
fi
