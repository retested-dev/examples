# context-cost-probe

Runs the same one-line task three times headless: in an empty directory,
with a lean CLAUDE.md, and with a deliberately bloated CLAUDE.md. Parses
token usage from the JSON output and asserts the bloated run pays more
input tokens than the lean run while both still complete the task. Also
prints the baseline cost of a near-empty session, the "cost at hello"
number in handbook chapter 2.

Notes:
- "Empty" is not truly empty: the user's global config and the harness
  system prompt are still in the window. That is the point of the number.
- The comparison holds because all three runs share the same global setup;
  only the project CLAUDE.md differs.
