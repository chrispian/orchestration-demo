#!/usr/bin/env bash
# start.sh — create the `multi-agent` tmux session with three side-by-side panes.
#
# Layout (vertical splits, top-to-bottom):
#   pane 0.0  orchestrator   (you paste orchestrator/PROMPT.md here)
#   pane 0.1  alice
#   pane 0.2  bob
#
# Why panes (not windows): the audience needs to see all three lighting up at
# once during the talk. Tmux pane titles are display-only — targeting still
# happens by index (multi-agent:0.0, :0.1, :0.2), which is what the orchestrator
# prompt uses.

set -euo pipefail

SESSION="multi-agent"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Refuse to clobber an existing session — kill explicitly via stop.sh.
if tmux has-session -t "$SESSION" 2>/dev/null; then
  echo "tmux session '$SESSION' already exists. Run ./stop.sh first." >&2
  exit 1
fi

# Pane 0.0 — orchestrator. Created with the session.
tmux new-session -d -s "$SESSION" -n main -c "$SCRIPT_DIR/orchestrator"

# Pane 0.1 — alice. Split below pane 0, cd into alice/.
tmux split-window -v -t "$SESSION:0.0" -c "$SCRIPT_DIR/alice"

# Pane 0.2 — bob. Split below the new alice pane, cd into bob/.
tmux split-window -v -t "$SESSION:0.1" -c "$SCRIPT_DIR/bob"

# Even out the vertical space so all three panes are roughly equal.
tmux select-layout -t "$SESSION:0" even-vertical

# Set pane titles for visual identification (display-only; targeting is by index).
tmux select-pane -t "$SESSION:0.0" -T "orchestrator"
tmux select-pane -t "$SESSION:0.1" -T "alice"
tmux select-pane -t "$SESSION:0.2" -T "bob"

# Show pane borders with titles so the audience can read which is which.
tmux set-option -t "$SESSION" pane-border-status top
tmux set-option -t "$SESSION" pane-border-format " #{pane_index}: #{pane_title} "

# Park focus on the orchestrator pane — that's where the user starts typing.
tmux select-pane -t "$SESSION:0.0"

cat <<EOF
tmux session '$SESSION' is up with three panes:
  0.0  orchestrator   ($SCRIPT_DIR/orchestrator)
  0.1  alice          ($SCRIPT_DIR/alice)
  0.2  bob            ($SCRIPT_DIR/bob)

Next steps:
  1. tmux attach -t $SESSION
  2. In each of the three panes, run:  claude
  3. In the orchestrator pane (top), paste the contents of:
       $SCRIPT_DIR/orchestrator/PROMPT.md
  4. Watch. ~60-90 seconds for 3 rounds.
  5. When done:  ./stop.sh
EOF
