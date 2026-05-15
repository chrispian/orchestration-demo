#!/usr/bin/env bash
# stop.sh — tear down the `multi-agent` tmux session.

set -euo pipefail

SESSION="multi-agent"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  tmux kill-session -t "$SESSION"
  echo "Killed tmux session '$SESSION'."
else
  echo "No tmux session named '$SESSION' is running."
fi
