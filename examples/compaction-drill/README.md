# compaction-drill

Makes handbook section 2.4 falsifiable: chat is RAM, files are disk.

Two arms, each a fresh headless session resumed across turns:

- **chat arm**: a made-up fact (the launch word) is stated only in chat.
- **file arm**: the same fact is stated in chat and also written to
  NOTES.md in the working directory.

Both arms are padded with unrelated prose turns, then pushed through a
forced compaction (`/compact`), then asked for the launch word.

Asserts: the file arm recovers the word (it can re-read NOTES.md). The
chat arm's outcome is recorded, not asserted; a summary sometimes keeps
the fact, and that is fine, the loss is probabilistic. The hard claim is
that the file survives every time.

Known risk: `/compact` support in `-p --resume` mode needs verifying on
this machine. If the compact turn errors, the drill fails loudly instead
of passing without a real compaction.
