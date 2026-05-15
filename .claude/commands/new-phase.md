---
description: Print the exact `claude` invocation to launch the next pipeline phase. Pure helper — does not run anything.
argument-hint: <phase-name> (one of: research, draft, review)
---

You are a printer. Do not invoke `claude`. Do not write files. Just print the
shell command the user should run to launch the next phase of the pipeline.

The phase is `$ARGUMENTS`. If empty or not one of `research`, `draft`, `review`,
ask for clarification once and stop.

## What to print

A single fenced bash block with the exact command, followed by 1-2 lines
explaining what that phase reads and what it writes. Nothing else.

The pipeline is the same one `orchestrate.sh` runs, so the commands should
match what that script does — just printed here for ad-hoc / manual runs.

### Phase: research

```bash
claude -p "You are a research analyst. For each file in vendor-research/sources/, produce a structured summary (key claims, numbers, risks, open questions). Merge the three summaries into a single document and write it to vendor-research/output/research-merged.md."
```

Reads: `vendor-research/sources/*.md`. Writes: `vendor-research/output/research-merged.md`.

### Phase: draft

```bash
claude -p "Read vendor-research/output/research-merged.md and vendor-research/BRIEF.md. Use the @drafter agent to produce vendor-research/output/brief-final.md."
```

Reads: `research-merged.md`, `BRIEF.md`. Writes: `output/brief-final.md`.

### Phase: review

```bash
claude -p "Use the @reviewer agent on vendor-research/output/brief-final.md. Edit in place. Return change notes."
```

Reads + edits: `output/brief-final.md`.

## Style

- Print the block for the requested phase only. Not all three.
- Do not add extra commentary beyond the one-liner about reads/writes.
