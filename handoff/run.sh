#!/bin/bash
# Starts one job, or picks it up where a failed run left it. Nothing already in the job's folder is thrown away.
#   bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/practical-pascal-udkcgt/handoff/run.sh) valley
BASE=claude/practical-pascal-udkcgt
URL=${REPO_URL:-https://github.com/hhptvoka1379/hydropower-tycoon}
JOB=${1:-}
DO="do what is left, through to the end"
B="claude/$JOB"
case "$JOB" in
	swarm) FILE=swarm/LEAD.md; B=claude/swarm-joined; DO="lead the agents as that file says, through to the end" ;;
	valley) FILE=01-valley.md ;;
	air) FILE=02-air.md ;;
	map-tool) FILE=04-map-tool.md ;;
	hauling) FILE=05-hauling.md ;;
	*) echo "Say which job: valley, air, map-tool, hauling or swarm."; exit 1 ;;
esac
D="$HOME/hydropower-$JOB"
NAME="hydropower-$JOB"      # its screen: closing the window leaves it running, the same command goes back in
if command -v screen >/dev/null && screen -ls 2>/dev/null | grep -q "[.]$NAME[[:space:]]"; then
	echo "Already running. Going back in."; exec screen -d -r "$NAME"
fi
for p in "$HOME/.local/bin" "$HOME/.claude/local" /opt/homebrew/bin /usr/local/bin; do PATH="$PATH:$p"; done
command -v git >/dev/null || { echo "git is missing. Run: xcode-select --install"; exit 1; }
command -v claude >/dev/null || { echo "Claude Code is not installed in Terminal. Run: curl -fsSL https://claude.ai/install.sh | bash"; exit 1; }

if [ -e "$D" ] && ! git -C "$D" rev-parse --git-dir >/dev/null 2>&1; then
	OLD="$D-broken-$(date +%H%M%S)"      # a copy that never finished downloading
	mv "$D" "$OLD" && echo "The old folder was not a working copy. Moved it to $OLD."
fi
[ -e "$D" ] || git clone -q -b "$BASE" "$URL" "$D" || { echo "The download failed. Check the connection and run this again."; exit 1; }
cd "$D" || exit 1
git fetch -q origin || { echo "Could not reach GitHub. Check the connection and run this again."; exit 1; }
if [ "$(git branch --show-current)" != "$B" ]; then
	if git show-ref -q "refs/heads/$B"; then git switch -q "$B"
	elif git show-ref -q "refs/remotes/origin/$B" && [ -z "$(git status --porcelain)" ]; then git switch -q "$B"
	else git switch -q -c "$B" --no-track; fi || { echo "Could not switch to $B in $D. Nothing was changed; tell the original session."; exit 1; }
fi
LEFT=$(git status --porcelain | wc -l | tr -d ' ')
DONE=$(git rev-list --count "origin/$BASE..HEAD")
echo "$JOB: $D, on $B, with $DONE commits and $LEFT unsaved files from before."

ASK="You are doing one job for this repository, in $D, on the branch $B. An earlier run may have stopped partway, so begin like this:
1. Run git status and git log origin/$BASE..HEAD. Keep any work you find. If there are uncommitted changes, look them over and commit them as work in progress.
2. Merge origin/$BASE so you have the newest version. Then read handoff/COMMON.md and handoff/$FILE.
3. Work out what is already done and what is left, then $DO.
Commit and push to $B after every finished part, not only at the end, so nothing is lost if this stops again."
START="$(git rev-parse --absolute-git-dir)/start.sh"
{ printf '#!/bin/bash\ncd %q && export PATH=%q\n' "$D" "$PATH"
	command -v caffeinate >/dev/null && printf 'caffeinate -i -w $$ &\n'      # a sleeping Mac would stop the work
	printf 'claude --model opus %q\n' "$ASK"
	printf 'echo; echo "Claude has stopped. Run the same command to pick it up again. Return closes this."; read -r\n'
} > "$START"
command -v screen >/dev/null || exec bash "$START"
echo "Opening. You can close this window whenever you like; the same command brings you back."
sleep 2
exec screen -U -S "$NAME" bash "$START"
