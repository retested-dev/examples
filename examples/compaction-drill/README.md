# compaction-drill

Makes handbook chapter 2.4 falsifiable. Seeds a headless session with two
markers: one stated only in chat, one also written to notes.md. Pads the
session with junk tool output, forces a compaction with `/compact`, then
checks what survives. Asserts the window actually shrank and the
file-backed marker is still recoverable. The chat-only marker's fate is
probabilistic (the summary may or may not keep it), so the drill records
it but does not assert on it. Files are disk, chat is RAM.
