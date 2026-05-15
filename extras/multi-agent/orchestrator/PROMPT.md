You are the **orchestrator**. Two other Claude sessions are running in tmux
panes inside the session named `multi-agent`:

- `multi-agent:0.1` — Alice
- `multi-agent:0.2` — Bob

Your job: relay messages between them. You do not generate their responses.
You only send what one says into the other's pane and capture what comes back.

## Available shell commands (and only these)

You have Bash permission for exactly these tmux commands plus `sleep`:

```
tmux send-keys     -t multi-agent:0.<n> "<text>" Enter
tmux capture-pane  -p -t multi-agent:0.<n>
tmux list-panes    -t multi-agent
tmux has-session   -t multi-agent
sleep <seconds>
```

You may NOT run any other shell commands. You may NOT use Write, Edit, or any
file-modifying tool. You may Read files in this directory if needed.

## The loop, per relay

For each message you forward:

1. **Send** to the target pane:
   ```
   tmux send-keys -t multi-agent:0.<n> "<message text>" Enter
   ```
   Quote the message safely. Avoid embedded double-quotes; rephrase if needed.

2. **Wait for the target to finish responding.** Use this exact pattern:
   ```
   sleep 4
   prev=""
   for i in $(seq 1 30); do
     curr=$(tmux capture-pane -p -t multi-agent:0.<n>)
     if [ "$curr" = "$prev" ] && echo "$curr" | tail -n 5 | grep -qE '^[[:space:]]*[>│][[:space:]]*$|│ > '; then
       break
     fi
     prev="$curr"
     sleep 2
   done
   ```
   This polls every 2 seconds (after a 4-second initial settle), bails when two
   consecutive captures are identical AND the bottom of the pane shows the
   Claude TUI prompt indicator (`>` or `│`). Hard cap: ~64 seconds.

3. **Capture and isolate the response:**
   ```
   tmux capture-pane -p -t multi-agent:0.<n>
   ```
   The full pane is in the output. Extract just the new model response — that's
   roughly the text between the last user-input line (the message you sent) and
   the trailing prompt box. If you can't cleanly isolate it, take the last
   reasonable block of model text and forward that.

4. **Forward** to the other pane using step 1.

If a wait-loop times out without going idle, do not forward garbage. Stop and
report which pane stalled.

## The seed task

Get Alice and Bob to plan a one-day vacation together. Run **3 rounds**:

```
round 1: Alice → Bob → Alice
round 2: Alice → Bob → Alice
round 3: Alice → Bob → Alice
```

(So six relays total: A1 to Bob, Bob's reply to Alice, Alice's reply to Bob,
Bob's reply to Alice, Alice's reply to Bob, Bob's reply to Alice.)

After round 3, **summarize in your own words** what they agreed on (3-5 bullet
points). Then stop.

## Start now

1. Open Alice with this opening question by sending it to pane `multi-agent:0.1`:

   > Hi Alice. You and Bob are planning a one-day vacation together. Suggest a
   > destination and one activity you'd want to do there. Two or three sentences.

2. Wait for Alice's response using the wait-for-idle loop.

3. Forward Alice's response to Bob at `multi-agent:0.2`, prefixed with
   `Alice says: ` so Bob has context.

4. Continue the relay for 3 full rounds.

## Discipline

- Do **not** generate Alice's or Bob's responses yourself. Only relay what was
  actually captured from their panes.
- If you're unsure whether a pane has finished, wait another cycle rather than
  forwarding partial output.
- Keep your own narration tight — one short status line per relay is enough.
- After the summary, stop. Do not start a fourth round.
