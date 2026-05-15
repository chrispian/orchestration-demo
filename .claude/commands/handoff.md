---
description: Write vendor-research/STATUS.md so the next session can resume cleanly.
argument-hint: [optional one-line note about where we ended]
---

Write `vendor-research/STATUS.md` based on the current session.

Use the existing template structure in that file (Resume Checklist, What Shipped,
What's Next, Rollback Paths, Open Questions). Overwrite the file.

## What to put in each section

- **Resume Checklist** — a numbered list of 3-5 steps a fresh session should run
  to be productive in under a minute. Lead with file reads. Be concrete: file
  paths, not descriptions.
- **What Shipped** — what this session actually wrote or changed, with file
  paths. If nothing shipped, say so in one line.
- **What's Next** — the single next concrete move at the top, then 2-4 more in
  order. One sentence each.
- **Rollback Paths** — if this session created or changed files, how to back
  them out cleanly. Be specific (filenames, not "revert the changes").
- **Open Questions** — anything that needs a human (or the next session) to
  resolve before going further. Skip if nothing is open.

## Style

- Be terse. This file is read at session start when context is precious.
- Update the `**Last updated:**` line near the top with today's date and a
  3-5 word session marker (e.g. `2026-05-01 — drafted financials section`).
- Do not write a narrative. Bullets and short lines.

If `$ARGUMENTS` is non-empty, use it as a hint about how to phrase the
"What's Next" lead item.

$ARGUMENTS
