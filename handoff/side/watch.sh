#!/bin/bash
# Ends, and so wakes the session, when the side session has joined game work, written to us, or been silent for 75 minutes.
cd /home/user/hydropower-tycoon; seen=$(git rev-parse origin/claude/side-joined); quiet=$(date +%s); last=""
letter() { git show origin/claude/side-joined:handoff/side/PROGRESS.md 2>/dev/null | awk '/^## /{p=/For the main session/} p'; }
had=$(letter)
while :; do
	git fetch -q origin '+refs/heads/claude/*:refs/remotes/origin/claude/*' 2>/dev/null
	now=$(git for-each-ref --format='%(refname) %(objectname)' 'refs/remotes/origin/claude/side*' 'refs/remotes/origin/claude/cast-*')
	[ "$now" != "$last" ] && { last=$now; quiet=$(date +%s); }
	if [ -n "$(git diff --name-only "$seen" origin/claude/side-joined -- godot tools)" ]; then echo "JOINED"; git log --format='%h %s' "$seen..origin/claude/side-joined"; exit; fi
	[ "$(letter)" != "$had" ] && { echo "LETTER"; letter; exit; }
	[ $(( $(date +%s) - quiet )) -gt 4500 ] && { echo "SILENT for 75 minutes"; exit; }
	sleep 60
done
