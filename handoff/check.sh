#!/bin/bash
# Tests the valley merged with the other branches on this Mac, in a folder of its own. Uploads and changes nothing.
#   bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/valley/handoff/check.sh) [all | speed | tests]
set -u
WHAT=${1:-all}
case "$WHAT" in all|speed|tests) ;; *) echo "Say all, speed or tests."; exit 1 ;; esac
URL=${REPO_URL:-https://github.com/hhptvoka1379/hydropower-tycoon}
VERSION=4.8-stable
KEEP="$HOME/Library/Caches/hydropower-godot"      # the same copy try.sh uses
D=$(mktemp -d /tmp/valley-check-XXXXXX)
case "$(uname -m)" in
	arm64) ARCH=arm64; SUM=3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5 ;;
	*) ARCH=x86_64; SUM=17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8 ;;
esac
command -v git >/dev/null || { echo "git is missing. Run: xcode-select --install"; exit 1; }
APP="${GODOT:-$KEEP/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$APP" ]; then
	mkdir -p "$KEEP"; ZIP="$KEEP/godot.zip"
	echo "Fetching Godot $VERSION (one time only)..."
	curl -fL --progress-bar -o "$ZIP" "https://github.com/godotengine/godot/releases/download/$VERSION/Godot_v${VERSION}_macos.$ARCH.zip" || { echo "The download failed. Run the command again."; exit 1; }
	echo "$SUM  $ZIP" | shasum -a 512 -c - >/dev/null || { echo "The download does not match Godot's published checksum, so I stopped."; rm -f "$ZIP"; exit 1; }
	ditto -xk "$ZIP" "$KEEP" && rm -f "$ZIP"
fi
[ -x "$APP" ] || { echo "Godot did not unpack where expected ($KEEP)."; exit 1; }
echo "Fetching the game..."
git clone -q -b claude/valley "$URL" "$D/game" && cd "$D/game" || { echo "The download failed. Run the command again."; exit 1; }
for b in air timber hauling map-tool; do
	git -c user.name=check -c user.email=check@localhost merge -q --no-edit "origin/claude/$b" >/dev/null || { echo "$b does not merge cleanly any more. Tell the valley session."; exit 1; }
done
git apply handoff/reports/valley-for-hauling.patch 2>/dev/null || echo "(the hauling patch did not apply; it may be in already)"
R="$D/results.txt"
{ echo "valley $(git rev-parse --short origin/claude/valley), hauling $(git rev-parse --short origin/claude/hauling), air $(git rev-parse --short origin/claude/air)"; sysctl -n machdep.cpu.brand_string; } > "$R"
"$APP" --headless --path godot --import > "$D/import.txt" 2>&1
if [ "$WHAT" != speed ]; then
	echo "Running the tests, ten minutes or more. Nothing to see meanwhile."
	for i in 1 2 3 4; do
		"$APP" --headless --path godot --fixed-fps 60 -s res://tests/haul.gd -- --bare > "$D/haul$i.txt" 2>&1 &
		mkdir -p "$D/t$i"; "$APP" --headless --path godot --fixed-fps 30 -- --bare --tour "$D/t$i" > "$D/tour$i.txt" 2>&1 &
	done
	wait
	for f in "$D"/haul?.txt "$D"/tour?.txt; do echo "$(basename "$f" .txt): $(grep -c '^ok' "$f") ok, $(grep -c '^FAIL' "$f") failed"; grep -E "^FAIL|SCRIPT ERROR" "$f"; done >> "$R"
fi
if [ "$WHAT" != tests ]; then
	echo "Measuring speed, about five minutes. A window opens and moves by itself: leave the Mac alone, plugged in."
	"$APP" --path godot --windowed --resolution 1440x900 -s res://tests/look_valley.gd -- "$D" jam jam2 overgrown lookout village mill > "$D/views.txt" 2>&1
	"$APP" --path godot --windowed --resolution 1440x900 -s res://tests/look_valley.gd -- "$D" walk > "$D/walk.txt" 2>&1
	grep -hE "triangles| ms at|SCRIPT ERROR" "$D/views.txt" "$D/walk.txt" >> "$R"
fi
echo; echo "Copy everything below back to the valley session:"; echo "-----"; cat "$R"; echo "-----"; echo "(also in $R)"
