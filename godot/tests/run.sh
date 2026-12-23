#!/bin/bash
# Runs checks side by side and prints only what matters. From anywhere inside the repository:
#   bash godot/tests/run.sh                    the everyday ones: jam body tour valley
#   bash godot/tests/run.sh jam haul:bunch     some of them; haul:<part> is one part of tests/haul.gd
#   bash godot/tests/run.sh mine               tests/mine.gd, any script with "extends SceneTree"
# At most SLOTS checks run at a time on the whole machine, however many sessions ask.
G=${GODOT:-godot}; SLOTS=${SLOTS:-4}; LIMIT=${LIMIT:-900}
HERE=$(cd "$(dirname "$0")/.." && pwd); OUT=$(mktemp -d); LOCKS=${TMPDIR:-/tmp}/hydropower-slots; mkdir -p "$LOCKS"
[ $# = 0 ] && set -- jam body tour valley
slot() {
	while :; do for i in $(seq "$SLOTS"); do
		exec 9>"$LOCKS/$i"; flock -n 9 && return
	done; sleep 1; done
}
run() {
	command -v flock >/dev/null && slot
	local t0=$SECONDS name=$1; set -- timeout "$LIMIT" "$G" --headless --path "$HERE" --audio-driver Dummy
	command -v timeout >/dev/null || shift 2
	case "$name" in
		tour) mkdir -p "$OUT/shots"; "$@" --fixed-fps 30 -- --bare --tour "$OUT/shots" ;;
		body) "$@" --fixed-fps 60 -- --bare --body ;;
		valley) "$@" -s res://tests/look_valley.gd -- "$OUT" check ;;
		haul) "$@" --fixed-fps 60 -s res://tests/haul.gd -- --bare ;;
		haul:*) "$@" --fixed-fps 60 -s res://tests/haul.gd -- --bare only "${name#haul:}" ;;
		*) "$@" --fixed-fps 60 -s "res://tests/$name.gd" -- --bare ;;
	esac > "$OUT/$name.txt" 2>&1
	local code=$? f="$OUT/$name.txt"
	local ok=$(grep -c '^ok' "$f") bad=$(grep -cE '^FAIL|SCRIPT ERROR|Parse Error' "$f")
	echo "$name: $ok ok, $bad bad, exit $code, $((SECONDS - t0)) s  ($f)"
	grep -A2 -E '^FAIL|SCRIPT ERROR|Parse Error' "$f" | head -24
	[ "$bad" = 0 ] && [ "$code" = 0 ]
}
[ -d "$HERE/.godot/imported" ] || "$G" --headless --path "$HERE" --import > "$OUT/import.txt" 2>&1
pids=(); for c in "$@"; do run "$c" & pids+=($!); done
bad=0; for p in "${pids[@]}"; do wait "$p" || bad=1; done; exit $bad
