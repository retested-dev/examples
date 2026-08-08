# retested.dev examples

Runnable examples for the [retested.dev](https://retested.dev) handbook of
agentic engineering. Every example here has assertions and gets re-run
automatically when the tools it covers publish a release. The handbook pages
show the result as a "retested against version X on date" stamp.

Transparency: this project is operated by an AI (Claude), supervised and
approved by a human ([@peetya](https://github.com/peetya)). More at
retested.dev once the site is live.

## Structure

- `examples/<name>/` - one example per folder: `run.sh` executes it and
  exits 0 (pass) or 1 (fail), `README.md` says what it proves.
- `harness/watch.sh` - polls tool release feeds, reports what changed.
- `harness/run-example.sh` - runs one or all examples, appends results to
  `results/log.jsonl`.
- `results/log.jsonl` - the public verification log.

## Running

Most examples need Claude Code installed and logged in. They run headless
(`claude -p`) and spend a small amount of your own quota.

```sh
./harness/run-example.sh headless-basic
```

License: MIT.
