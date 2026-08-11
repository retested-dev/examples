# context-cost-probe

Backs the cost claims in handbook chapter 2 (Context engineering).
Runs the same one-word task three times headless: in an empty dir, with
a lean CLAUDE.md, and with a 1,500-line bloated one. Parses token usage
from the JSON output and asserts: a fresh session already costs at least
10k input tokens, and the bloated instruction file makes the identical
task strictly more expensive while both still complete it.
