# Multi-agent relay (bonus / push-the-limits)

Three Claude Code sessions in three tmux panes. The middle one is an
orchestrator that relays messages between the other two using `tmux send-keys`
and `tmux capture-pane`. ~60-90 seconds for three rounds of dialogue.

This is a **bonus demo** for a conference talk — separate from, and not part
of, the main demo at the repo root. It exists to show one workable approach to
inter-session communication in vanilla Claude Code, which is genuinely an open
problem. It is not a recommendation for production use.

## Why this is interesting

Claude Code sessions don't have a built-in way to talk to each other. The main
demo at the repo root uses **files at the seams** as the substrate (STATUS.md,
output/*.md). This bonus demo uses **the terminal itself** as the substrate:
one Claude drives the keyboard of two others, captures what they say from the
screen, and relays. No frameworks, no MCP servers, no extra processes — just
tmux, bash, and three plain Claude sessions.

It's a hack. It works. It also breaks in interesting ways. Both are the point.

## Prereqs

- macOS or Linux.
- `tmux` (any 3.x). Test: `tmux -V`.
- `claude` CLI installed and authenticated. Test: `claude --version`.
- A terminal window tall enough for three stacked panes (60+ rows is comfortable).

`tmux` is the one extra dependency beyond what the main demo needs. Install
with `brew install tmux` (macOS) or your distro's package manager.

## Layout

```
extras/multi-agent/
├── README.md                       you are here
├── start.sh                        creates the tmux session with 3 panes
├── stop.sh                         tears it down
├── orchestrator/
│   ├── .claude/settings.json       allows tmux send-keys / capture-pane / sleep
│   └── PROMPT.md                   paste this into the orchestrator pane
├── alice/
│   ├── .claude/settings.json
│   └── CLAUDE.md                   "you are Alice, 2-3 sentences"
└── bob/
    ├── .claude/settings.json
    └── CLAUDE.md                   "you are Bob, 2-3 sentences"
```

The three subdirectories are three independent Claude project roots. Each
gets its own `.claude/settings.json` and `CLAUDE.md`. Nothing is shared.

## Run order

```bash
# 1. From this directory:
./start.sh
```

This creates a detached tmux session named `multi-agent` with three vertically
stacked panes. Each pane is `cd`'d into its working directory.

```bash
# 2. Attach to the session so you (and the audience) can watch:
tmux attach -t multi-agent
```

You'll see three panes top-to-bottom. The pane border at the top of each shows
which one is which: `0: orchestrator`, `1: alice`, `2: bob`.

```text
3. In each of the three panes, run:

     claude
```

To switch panes inside tmux: `Ctrl-b` then arrow keys, or `Ctrl-b q <number>`.
You should end up with a Claude prompt in all three panes.

```text
4. In the orchestrator pane (top), paste the contents of:

     orchestrator/PROMPT.md

   The orchestrator will start sending tmux commands. You'll see Alice and
   Bob's panes light up as the orchestrator types into them and reads back
   their responses.
```

```text
5. Watch. Three rounds of dialogue (~60-90 seconds total). The orchestrator
   summarizes what Alice and Bob agreed on, then stops.
```

```bash
# 6. When done:
./stop.sh
```

## What to expect

- The orchestrator prints a short status line per relay ("sent to alice",
  "alice idle, capturing", etc).
- Alice and Bob each get a message, generate a 2-3 sentence reply, then sit
  idle until the orchestrator pokes them again.
- Total runtime: ~60-90 seconds for 3 rounds. Sometimes 2 minutes if either
  Claude takes its time.
- Final output in the orchestrator pane: a short bulleted summary of what
  Alice and Bob agreed on for the imaginary vacation.

## Caveats (read these before demoing live)

This demo is a hack on top of an interactive TUI. The mechanics are not robust.

- **The wait-for-idle is a heuristic.** It polls the pane and assumes "two
  identical captures with the prompt indicator visible" means done. This is
  usually right. It is not always right. If Claude pauses mid-stream (network
  blip, long tool call) the orchestrator may decide it's done before it is.
- **`send-keys` lands wherever the cursor is.** If the receiving Claude is
  still generating, the keystrokes can land in odd places — sometimes ignored,
  sometimes appended to a draft message, sometimes interpreted as commands by
  the TUI. The wait-for-idle mitigates this but cannot eliminate it.
- **Quoting is shell quoting.** The orchestrator wraps the relayed text in
  double quotes for `send-keys`. If the relay text contains characters that
  break shell quoting, the message will arrive mangled. The orchestrator is
  prompted to rephrase rather than ship broken quotes, but it can still slip.
- **Pane targeting is by index, not name.** Tmux pane titles are display-only,
  so the orchestrator addresses panes as `multi-agent:0.0`, `multi-agent:0.1`,
  `multi-agent:0.2`. If you reorder panes manually, the orchestrator will send
  to the wrong place.
- **It can stall.** If a pane never goes idle, the orchestrator's wait loop
  hits its 60-second cap and bails. To recover: cancel the orchestrator's
  current turn (`Ctrl-c` in the orchestrator pane) and re-prompt it to
  continue from the last successful relay.
- **No backpressure.** The orchestrator doesn't know if Alice "received" the
  message in any meaningful sense — it only knows the keystrokes were
  delivered to the pane and that the pane eventually went quiet.

If a live demo stalls, don't fight it. Cancel and explain that's exactly the
class of failure mode this approach has. That's a more honest demo than a
clean run.

## Resetting between runs

```bash
./stop.sh
./start.sh
```

The session is fully ephemeral. Nothing on disk needs cleaning up.

## What this is and isn't

- **Is**: a working proof that one Claude session can drive two others through
  the terminal layer, with no framework. Useful as a thinking tool for what
  inter-session communication could look like.
- **Isn't**: a recommended pattern for real work. For real work, use files at
  the seams (the main demo at the repo root) or an actual orchestration layer.
  The terminal is a bad communication channel; this demo proves you can use it
  while also showing you why you mostly shouldn't.
