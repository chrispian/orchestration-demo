#!/usr/bin/env bash
# orchestrate.sh — three-phase pipeline using only the vanilla `claude` CLI.
#
# Each phase is a fresh, non-interactive `claude -p "<prompt>"` invocation.
# The output of one phase becomes the input of the next via a file in
# vendor-research/output/.
#
# Why three separate `claude` calls instead of one chat?
#   - Each phase gets a focused prompt and a clean context window.
#   - Artifacts are inspectable between phases (you can `cat` the merged
#     research before drafting, edit it, even re-run just the draft phase).
#   - The pipeline is debuggable: rerun any single phase against the same
#     prior artifact.
#
# The trade-off: no shared in-memory context across phases. Everything that
# matters has to land in a file. That discipline is the point.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$ROOT/vendor-research/output"
SOURCES="$ROOT/vendor-research/sources"
BRIEF="$ROOT/vendor-research/BRIEF.md"

mkdir -p "$OUT"

# Phase artifacts. These are the "wires" between phases.
RESEARCH_OUT="$OUT/research-merged.md"
DRAFT_OUT="$OUT/brief-final.md"
REVIEW_NOTES="$OUT/review-notes.md"

# Helper: log to stderr so stdout stays clean for piping if anyone wants it.
log() { printf '[orchestrate] %s\n' "$*" >&2; }

# Common claude flags. We use --dangerously-skip-permissions because this is a
# scripted, non-interactive pipeline operating only inside this directory; a
# human approval prompt would block the script.
CLAUDE_FLAGS=(
  -p
  --dangerously-skip-permissions
  --add-dir "$ROOT"
)

# ----------------------------------------------------------------------------
# Phase 1: research
# ----------------------------------------------------------------------------
# Read every source file, produce one structured summary per source, merge
# into a single research document. We give the agent the whole sources dir
# rather than dispatching parallel sub-agents — this script is intentionally
# single-threaded so the wiring stays obvious. The parallel-sub-agent variant
# is shown in the README walkthrough (step 3).
log "phase 1/3: research → $RESEARCH_OUT"

PHASE1_PROMPT=$(cat <<'EOF'
You are a research analyst. For each file in vendor-research/sources/, produce
a structured summary with these sections (in this order, using these literal headings):

  ### Source
  ### Key claims
  ### Numbers & dates
  ### Risks & caveats
  ### Open questions

Then merge the three per-source summaries into one document with a top-level
`# Merged research: Nimbus Routing Systems` heading and a short intro paragraph.

Write the merged document to vendor-research/output/research-merged.md. Do not
print the document inline; just confirm the path you wrote.
EOF
)

claude "${CLAUDE_FLAGS[@]}" -- "$PHASE1_PROMPT" > /dev/null

# Sanity check before continuing — if phase 1 didn't write its artifact, bail.
[[ -f "$RESEARCH_OUT" ]] || { log "ERROR: phase 1 did not write $RESEARCH_OUT"; exit 1; }
log "phase 1/3 done ($(wc -l < "$RESEARCH_OUT" | tr -d ' ') lines)"

# ----------------------------------------------------------------------------
# Phase 2: draft
# ----------------------------------------------------------------------------
# Take the merged research + BRIEF.md and produce the one-page brief. We
# explicitly tell the agent to use the @drafter custom agent — it's defined in
# .claude/agents/drafter.md and has the right system prompt for this task.
log "phase 2/3: draft → $DRAFT_OUT"

PHASE2_PROMPT=$(cat <<EOF
Read vendor-research/output/research-merged.md and vendor-research/BRIEF.md.

Use the @drafter agent to produce vendor-research/output/brief-final.md. The
drafter knows the structure and style rules. Pass it the merged research path
and the BRIEF.md path. Do not draft inline yourself — dispatch to @drafter.

When the agent returns, confirm the output path. Do not print the brief.
EOF
)

claude "${CLAUDE_FLAGS[@]}" -- "$PHASE2_PROMPT" > /dev/null

[[ -f "$DRAFT_OUT" ]] || { log "ERROR: phase 2 did not write $DRAFT_OUT"; exit 1; }
log "phase 2/3 done ($(wc -l < "$DRAFT_OUT" | tr -d ' ') lines)"

# ----------------------------------------------------------------------------
# Phase 3: review
# ----------------------------------------------------------------------------
# Tighten the draft in place. Capture the change-notes the reviewer returns
# into a separate artifact so it's auditable after the run.
log "phase 3/3: review (in-place edit of $DRAFT_OUT)"

PHASE3_PROMPT=$(cat <<EOF
Use the @reviewer agent on vendor-research/output/brief-final.md. The reviewer
edits in place and returns a change-notes log.

After the agent returns, write the change-notes log (and only the change-notes log)
to vendor-research/output/review-notes.md. Do not modify the brief yourself
beyond what the agent edited.
EOF
)

claude "${CLAUDE_FLAGS[@]}" -- "$PHASE3_PROMPT" > /dev/null

[[ -f "$REVIEW_NOTES" ]] || log "WARN: review notes not written; brief was still edited in place"
log "phase 3/3 done"
log "pipeline complete"
log "  brief:        $DRAFT_OUT"
log "  research:     $RESEARCH_OUT"
log "  review notes: $REVIEW_NOTES"
