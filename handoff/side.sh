#!/bin/bash
# One Claude session that leads its own workers for hours and gets itself going again after errors and limits.
#   bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/practical-pascal-udkcgt/handoff/side.sh)
# Runs inside `screen`: closing the window leaves it running, the same command goes back in. Add "stop" to end it.
BASE=claude/practical-pascal-udkcgt
B=claude/side-joined
URL=${REPO_URL:-https://github.com/hhptvoka1379/hydropower-tycoon}
D="$HOME/hydropower-side"
NAME=hydropower-side
MODE=${MODE:-auto}            # how Claude decides what it may do by itself
SOON=${SOON:-30}; LATER=${LATER:-600}; STUCK=${STUCK:-60}        # seconds, seconds, minutes
for p in "$HOME/.local/bin" "$HOME/.claude/local" /opt/homebrew/bin /usr/local/bin; do PATH="$PATH:$p"; done

say() { printf '\n\033[1m[%s] %s\033[0m\n' "$(date +%H:%M)" "$*"; }

# ---- the part that runs inside screen ----
if [ "${1:-}" = keep ]; then
	cd "$D" || exit 1
	G=$(git rev-parse --absolute-git-dir); LOG="$G/side.log"; ONE="$G/side-now.jsonl"
	command -v caffeinate >/dev/null && caffeinate -i -w $$ &
	export CLAUDE_CODE_RETRY_WATCHDOG=1                    # it goes on trying by itself when the line or the limit fails, so its workers live
	export CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0          # and never leaves while a worker is still busy
	ASKS=(); claude --help 2>/dev/null | grep -q -- --permission-prompts && ASKS=(--permission-prompts none)      # nobody is there: a no, and on it goes
	FIRST="You lead the side session of this repository, in $D, on the branch $B. Read handoff/side/LEAD.md and do what it says, through to the end. Nobody is there to answer questions."
	AGAIN="You were cut off or ended your turn before the work was done. Go on: read handoff/side/LEAD.md under 'After a restart', see where everything stands, save and push what is not pushed, and carry on to the end."
	show() {       # what it says and starts, one short line each; everything else goes to the log
		command -v python3 >/dev/null || { cat > /dev/null; return; }
		python3 -u -c '
import sys, json
for l in sys.stdin:
    try: e = json.loads(l)
    except Exception:
        print(l.rstrip()[:300]); continue
    who = "  " if e.get("parent_tool_use_id") else ""
    if e.get("type") == "assistant":
        for c in e["message"].get("content", []):
            if c.get("type") == "text" and c["text"].strip(): print(who + " ".join(c["text"].split())[:400])
            elif c.get("type") == "tool_use":
                i = c.get("input") or {}
                print(who + "  - " + c["name"] + ": " + str(i.get("description") or i.get("file_path") or i.get("pattern") or "")[:110])
    elif e.get("subtype") == "api_retry":
        u = e.get("usage_limit") or {}
        print("  .. waiting for " + str(e.get("error") or "the line") + (", until " + str(u.get("resets_at")) if u.get("resets_at") else "") + " (try " + str(e.get("attempt")) + ")")
    elif e.get("type") == "result": print("== " + str(e.get("subtype")) + " " + " ".join(str(e.get("result") or e.get("errors") or "").split())[:600])
'
	}
	marks() { git ls-remote origin 'refs/heads/claude/side*' 'refs/heads/claude/cast-*' 2>/dev/null | cut -c1-40 | tr -d '\n'; }
	bad=0; idle=0
	while :; do
		[ -f "$G/side-id" ] || uuidgen | tr 'A-Z' 'a-z' > "$G/side-id"
		ID=$(cat "$G/side-id"); was=$(marks); t0=$(date +%s)
		if [ -f "$G/side-begun" ]; then how=(--resume "$ID"); ask=$AGAIN; say "Going on"; else how=(--session-id "$ID"); ask=$FIRST; say "Starting"; fi
		: > "$ONE"
		claude -p "${how[@]}" --model opus --effort medium --permission-mode "$MODE" ${ASKS[@]+"${ASKS[@]}"} --output-format stream-json --verbose "$ask" > "$ONE" 2>&1 &
		pid=$!
		tail -n +1 -f "$ONE" 2>/dev/null | show & seen=$!
		while kill -0 $pid 2>/dev/null; do
			sleep 5
			# Nothing written anywhere for an hour, by it or its workers: it hangs. Unless it is waiting for a limit, which may take hours.
			tail -n 1 "$ONE" | grep -q '"api_retry"' && [ -z "$(find "$ONE" -mmin +360)" ] && continue
			if [ $(( $(date +%s) - t0 )) -gt $((STUCK * 60)) ] && [ -z "$(find "$ONE" "$HOME/.claude/projects" -name '*.jsonl' -mmin -"$STUCK" 2>/dev/null | head -1)" ]; then
				say "Nothing has happened for $STUCK minutes. Starting it again."; kill $pid; sleep 5; kill -9 $pid 2>/dev/null
			fi
		done
		wait $pid; code=$?
		sleep 1; pkill -P $seen 2>/dev/null; kill $seen 2>/dev/null; pkill -f "tail -n +1 -f $ONE" 2>/dev/null
		cat "$ONE" >> "$LOG"
		# Its own last word; without one it crashed, and then whatever stands outside the usual lines.
		end=$(grep '"type": *"result"' "$ONE" | tail -n 1); [ -n "$end" ] || { end=$(grep -v '^{' "$ONE" | tail -n 5 | cut -c1-600); [ $code -ne 0 ] || code=99; }
		grep -q '"session_id"' "$ONE" && touch "$G/side-begun"
		fail=0; { [ $code -ne 0 ] || echo "$end" | grep -q '"is_error": *true'; } && fail=1
		if [ $fail = 0 ] && echo "$end" | grep -q "SIDE SESSION FINISHED"; then say "All done. Tell the main session."; break; fi
		if [ $fail = 1 ] && echo "$end" | grep -qiE "no conversation found|session .*not found"; then
			say "The old conversation is gone. A new one picks up from GitHub and the files."; rm -f "$G/side-id" "$G/side-begun"; sleep 3; continue
		fi
		if [ $fail = 1 ] && echo "$end" | grep -qiE "/login|not logged in|invalid api key|authentication_error|oauth token (has )?expired"; then say "Claude is signed out. Run: claude   sign in, then run the same command again."; break; fi
		if [ $fail = 1 ] && echo "$end" | grep -qiE "auto mode (is )?(not |un)available|cannot use auto|invalid.*permission.mode"; then say "This Claude cannot decide by itself what it may do ('auto' mode). Tell the main session."; break; fi
		if [ $fail = 1 ] && echo "$end" | grep -qiE "hit your .*limit|usage limit|limit reached|rate_limit|out of .*usage"; then
			say "Usage limit. $(echo "$end" | grep -oE 'resets [^"\\]{3,40}' | head -1). Trying again every $((LATER / 60)) minutes."; sleep "$LATER"; continue
		fi
		if [ $fail = 1 ]; then
			bad=$((bad + 1)); w=$((SOON * (bad < 10 ? bad : 10))); say "Stopped by an error ($code). Going on in $w seconds."; echo "$end" | grep -oiE 'api error[^"]{0,120}|econn[a-z]*' | head -2; sleep "$w"; continue
		fi
		bad=0
		if [ "$(marks)" = "$was" ]; then idle=$((idle + 1)); else idle=0; fi
		if [ $idle -ge 6 ]; then say "It ended six times without anything new on GitHub, so I stopped. Copy the last lines above to the main session."; break; fi
		say "It stopped before it was done. Poking it."; sleep 5
	done
	echo "Return closes this window. The same command starts it again."; read -r; exit 0
fi

# ---- the part you run ----
if [ "${1:-}" = stop ]; then screen -S "$NAME" -X quit >/dev/null 2>&1 && echo "Stopped. What was pushed is safe; the same command without stop goes on." || echo "It is not running."; exit 0; fi
if screen -ls 2>/dev/null | grep -q "[.]$NAME[[:space:]]"; then echo "Already running. Going back in."; exec screen -d -r "$NAME"; fi
for c in git claude screen curl; do command -v $c >/dev/null || { echo "$c is missing on this Mac. Tell the main session."; exit 1; }; done
[ -e "$D" ] || git clone -q -b "$BASE" "$URL" "$D" || { echo "The download failed. Check the connection and run this again."; exit 1; }
cd "$D" || exit 1
git fetch -q origin || { echo "Could not reach GitHub. Check the connection and run this again."; exit 1; }
if [ "$(git branch --show-current)" != "$B" ]; then
	if git show-ref -q "refs/heads/$B" || git show-ref -q "refs/remotes/origin/$B"; then git switch -q "$B"; else git switch -q -c "$B" --no-track; fi || { echo "Could not switch to $B in $D. Nothing was changed."; exit 1; }
fi
[ -f handoff/side/LEAD.md ] || git merge -q --no-edit "origin/$BASE" || { echo "Could not get the newest instructions."; exit 1; }
git push -q --dry-run origin "HEAD:refs/heads/$B" 2>/dev/null || { echo "This Mac cannot push to GitHub. Run: gh auth login   and then this again."; exit 1; }
MINE="$(git rev-parse --absolute-git-dir)/side.sh"
git show "origin/$BASE:handoff/side.sh" > "$MINE"
echo "Opening. Close this window whenever you like; the same command brings you back."
sleep 1
exec env PATH="$PATH" MODE="$MODE" SOON="$SOON" LATER="$LATER" STUCK="$STUCK" screen -U -S "$NAME" bash "$MINE" keep
