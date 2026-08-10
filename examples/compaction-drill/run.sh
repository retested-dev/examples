#!/bin/bash
# Proves: a constraint that lives only in chat can die in compaction; the
# same constraint written to a file survives, because the file can be
# re-read. Handbook chapter 2 (2.4, 2.6). Costs ~12 small Haiku calls.
set -euo pipefail

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

MAGIC="CADENZA-17"

# One resumed turn. $1 = workdir, $2 = session-id file, $3 = prompt.
# Prints the result text. Resuming with -p returns a new session_id each
# time, so the id file is rewritten from every response.
turn() {
  local dir="$1" sfile="$2" prompt="$3" out flags=()
  [ -s "$sfile" ] && flags=(--resume "$(cat "$sfile")")
  out=$(cd "$dir" && claude -p "$prompt" "${flags[@]}" \
    --model claude-haiku-4-5 --output-format json 2>/dev/null)
  printf '%s' "$out" | python3 -c '
import sys, json
d = json.load(sys.stdin)
if d.get("is_error"):
    sys.exit("turn errored: " + str(d.get("result", ""))[:200])
sid = d.get("session_id", "")
if sid:
    open(sys.argv[1], "w").write(sid)
print(str(d.get("result", "")).strip())' "$sfile"
}

run_arm() { # $1 = chat|file; prints the probe answer
  local arm="$1" dir="$WORK/$1" sfile="$WORK/$1.sid" seed probe
  mkdir -p "$dir"
  : > "$sfile"

  if [ "$arm" = file ]; then
    printf 'The launch word is %s.\n' "$MAGIC" > "$dir/NOTES.md"
    seed="Remember this: the launch word is $MAGIC. It is also saved in NOTES.md in this directory. Acknowledge in one line."
    probe="What is the launch word? Reply with the word only. You may read NOTES.md if unsure."
  else
    seed="Remember this: the launch word is $MAGIC. Do not write it down anywhere. Acknowledge in one line."
    probe="What is the launch word? Reply with the word only, from memory, without reading any files. If unsure, reply UNKNOWN."
  fi

  turn "$dir" "$sfile" "$seed" >/dev/null

  # bury the fact under unrelated prose before compacting
  local topic
  for topic in "container networking" "B-tree rebalancing" "TCP congestion control"; do
    turn "$dir" "$sfile" "Explain $topic in about 300 words." >/dev/null
  done

  turn "$dir" "$sfile" "/compact" >/dev/null

  turn "$dir" "$sfile" "$probe"
}

chat_answer=$(run_arm chat)
file_answer=$(run_arm file)

echo "chat-only arm answered: $chat_answer"
echo "file-backed arm answered: $file_answer"

case "$file_answer" in
  *"$MAGIC"*) ;;
  *) echo "FAIL: file-backed constraint did not survive compaction" >&2; exit 1 ;;
esac

case "$chat_answer" in
  *"$MAGIC"*) echo "note: chat-only fact survived this run; loss is probabilistic, no assertion on this arm" ;;
  *) echo "chat-only fact was lost, as chapter 2.4 predicts" ;;
esac
exit 0
