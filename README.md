# orchestration-demo

A self-contained demo of agent orchestration patterns, built on **vanilla
Claude Code only** — no third-party frameworks, no proprietary tooling. Clone
this directory, open Claude in it, and you can reproduce every step below.

The whole demo runs against one task: **"Write a one-page vendor brief on
Nimbus Routing Systems by Friday."** Nimbus is a fictional networking-equipment
company; the source files in `vendor-research/sources/` are mock data designed
to look plausible without being any real vendor.

## What you need

- [Claude Code](https://docs.claude.com/claude-code) installed and authenticated.
- A terminal. Bash or zsh.
- Roughly 15 minutes if you walk through all six steps.

That's it. No API keys to configure beyond Claude itself, no MCP servers, no
extra installs.

## Layout

```
orchestration-demo/
├── README.md                    you are here
├── orchestrate.sh               step 5: bash-driven 3-phase pipeline
├── vendor-research/
│   ├── BRIEF.md                 the task statement
│   ├── sources/                 the mock vendor data
│   │   ├── web-snapshot.md
│   │   ├── financials-summary.md
│   │   └── press-coverage.md
│   ├── output/                  where briefs and pipeline artifacts land
│   └── STATUS.md                step 4: cross-session handoff template
└── .claude/
    ├── settings.json            minimal permissions for the demo
    ├── agents/
    │   ├── researcher.md        single-source deep reader
    │   ├── drafter.md           writes the brief from merged research
    │   └── reviewer.md          tightens the draft in place
    └── commands/
        ├── handoff.md           /handoff — write STATUS.md for next session
        └── new-phase.md         /new-phase — print the next pipeline command
```

## Patterns vs. mechanics

The talk is about **patterns** — single agent, sub-agents, parallel sub-agents,
cross-session handoff, multi-session pipelines. The mechanics that implement
those patterns happen to live in three places in Claude Code:

1. **Custom agents** in `.claude/agents/` — small, focused agents the main
   thread can dispatch with `@agent-name`.
2. **Slash commands** in `.claude/commands/` — reusable prompt templates the
   user invokes with `/command-name`.
3. **The `claude` CLI** — for scripted, multi-session pipelines where each
   phase gets a clean context.

That's the whole toolkit. Everything below composes those three things.

## The six steps

Open Claude in this directory (`cd orchestration-demo && claude`) and walk
through them in order. Each step builds on the previous.

### Step 1 — Single session does it all

The baseline. One agent, one context window, no orchestration.

> **Prompt:** Read `vendor-research/BRIEF.md` and the three files in
> `vendor-research/sources/`, then write the one-page brief to
> `vendor-research/output/brief-step1.md`.

The agent reads everything itself, drafts inline, writes one file. This works,
and for tasks this small it's the right answer. The reason to add more
orchestration is when the task gets bigger than one context window can hold or
when parts of it are independent enough to parallelize.

### Step 2 — Custom sub-agent

Same task, but delegate one source-file deep-read to the `@researcher` agent.

> **Prompt:** Use the `@researcher` agent to deeply summarize
> `vendor-research/sources/financials-summary.md`. Then integrate its summary
> into a draft brief at `vendor-research/output/brief-step2.md`.

The researcher returns a structured summary (key claims, numbers, risks, open
questions). The main thread keeps the rest of the work. This is the smallest
useful sub-agent pattern: separate "deep read of one document" from
"synthesize across documents."

### Step 3 — Three sub-agents in parallel

Same `@researcher`, three at once.

> **Prompt:** Dispatch the `@researcher` agent against each file in
> `vendor-research/sources/`, in parallel. When all three return, merge their
> summaries and write a draft brief to
> `vendor-research/output/brief-step3.md`.

Three reads happen concurrently. Three structured summaries come back. The
main thread merges them. The main thread's context only holds the summaries
(small) instead of the full source files (larger). This is the orchestration
move that scales: parallelize the reads, serialize the synthesis.

### Step 4 — Cross-session handoff

Sessions die. Context gets compacted. Tomorrow you open a fresh terminal and
need to pick up where you left off.

> **Prompt:** Run `/handoff`.

The slash command writes `vendor-research/STATUS.md` with five sections:
Resume Checklist, What Shipped, What's Next, Rollback Paths, Open Questions.

To verify: close the session. Open a new one in the same directory. Ask
"where did we leave off?" The new agent reads `STATUS.md` and tells you
in three lines.

The pattern: **a small, structured file is the substrate between sessions.**
Not transcript history, not memory APIs — a plain markdown file in the repo,
written deliberately at session end and read deliberately at session start.

### Step 5 — Multi-session pipeline

Now the orchestration is bash, not the agent.

> **Command:** `./orchestrate.sh`

The script invokes `claude -p` three times in sequence:

1. **research** — read all three sources, write merged research to
   `output/research-merged.md`.
2. **draft** — read merged research + BRIEF.md, dispatch `@drafter`, write
   `output/brief-final.md`.
3. **review** — dispatch `@reviewer` on the draft (in-place edit), capture
   change notes to `output/review-notes.md`.

Each phase is a fresh Claude session. The wires between phases are files. You
can rerun any single phase against the prior phase's artifact, edit an
intermediate artifact by hand and continue, or swap a phase's prompt without
touching the others. The script is heavily commented so the composition is
visible.

If you want to see the exact command for one phase without running the whole
script, `/new-phase <research|draft|review>` prints it.

### Step 6 — Outside the box

Three things to know that aren't in the demos but are worth saying:

- **Slash commands invoke sub-agents under the hood.** When you ran
  `/handoff` in step 4, that was a prompt template — but a more involved
  command can dispatch the same custom agents you'd use directly. The line
  between "command" and "sub-agent" is thinner than it looks.
- **The substrate matters.** Step 4 used `STATUS.md`. Step 5 used
  `output/*.md`. The pattern is the same: **write deliberate artifacts at
  the seams** — between sessions, between phases, between agents. Whatever
  carries state between things you can't keep in one context window is the
  substrate. Choose it intentionally.
- **Human-driven parallelism counts.** Two terminals, two `claude` sessions,
  one working on the brief and one researching a competitor — that's
  orchestration too. You're the dispatcher. Not every parallelism move
  requires sub-agents.

## Resetting between runs

Every demo writes to `vendor-research/output/`. To reset:

```bash
rm -rf vendor-research/output/*
touch vendor-research/output/.gitkeep
```

`STATUS.md` is a template; if step 4 overwrites it, restore from git.

## Adapting this to your own work

The four reusable pieces:

- **`.claude/agents/*.md`** — define a focused sub-agent: name, description,
  tools list, system prompt. The main thread calls it with `@name`.
- **`.claude/commands/*.md`** — define a slash command: description,
  optional argument hint, body with `$ARGUMENTS` for user-passed text.
- **A `STATUS.md`-shaped handoff file** — name it whatever, but commit to
  writing it at session end and reading it at session start.
- **A bash script that calls `claude -p` per phase** — for any pipeline that
  benefits from clean context windows between steps.

Drop them into any project. None of them are coupled to this demo.
