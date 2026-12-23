#!/bin/bash
# Mac: fetches Godot once, takes set pictures of the scene, opens it for you to play, then
# puts the pictures and a short log on the branch. Nothing else on your Mac is sent.
set -u
ME="-c user.name=hhptvoka1379 -c user.email=83844662+hhptvoka1379@users.noreply.github.com"
VERSION=4.8-stable
cd "$(dirname "$0")/.." || exit 1
REPO=$(pwd)
SHOTS="$REPO/shots"
KEEP="$HOME/Library/Caches/hydropower-godot"
case "$(uname -m)" in
	arm64) ARCH=arm64; SUM=3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5 ;;
	*) ARCH=x86_64; SUM=17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8 ;;
esac
APP="${GODOT:-$KEEP/Godot.app/Contents/MacOS/Godot}"      # GODOT= uses a copy you already have
if [ ! -x "$APP" ]; then
	mkdir -p "$KEEP"
	echo "Fetching Godot $VERSION (one time only)..."
	ZIP="$KEEP/godot.zip"
	curl -fL --progress-bar -o "$ZIP" "https://github.com/godotengine/godot/releases/download/$VERSION/Godot_v${VERSION}_macos.$ARCH.zip" || { echo "The download failed. Run the command again."; exit 1; }
	echo "$SUM  $ZIP" | shasum -a 512 -c - >/dev/null || { echo "The download does not match Godot's published checksum, so I stopped."; rm -f "$ZIP"; exit 1; }
	ditto -xk "$ZIP" "$KEEP" && rm -f "$ZIP"
fi
[ -x "$APP" ] || { echo "Godot did not unpack where expected ($KEEP)."; exit 1; }
mkdir -p "$SHOTS"
rm -f "$SHOTS"/yours-*.jpg
LOG="$SHOTS/log.txt"
{ date -u; echo "version $(git rev-parse --short HEAD)"; sw_vers -productVersion; sysctl -n machdep.cpu.brand_string; } > "$LOG" 2>&1
echo "Getting the scene ready..."
"$APP" --headless --path "$REPO/godot" --import >> "$LOG" 2>&1
"$APP" --headless --path "$REPO/godot" --fixed-fps 30 -- --bare --tour . 2>&1 | grep -E "^ok|^FAIL|^fps|ERROR" >> "$LOG"
"$APP" --headless --path "$REPO/godot" --fixed-fps 60 -- --bare --body 2>&1 | grep -E "^ok|^FAIL|ERROR" >> "$LOG"
echo "Taking pictures. A window will open and shut by itself..."
"$APP" --path "$REPO/godot" --windowed --resolution 1440x900 -- --look "$SHOTS" all --jpg >> "$LOG" 2>&1
echo
echo "Your turn. Press K in the game to save a picture of anything you want to show me."
echo "Quit with Cmd+Q when you are done, and the pictures go up by themselves."
"$APP" --path "$REPO/godot" --max-fps 60 -- --shots "$SHOTS" 2>&1 | tee -a "$LOG" | grep "^played"
sed "s#$HOME#~#g" "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"      # the repository is public
git clean -fq -- '*.gd.uid' '*.gdshader.uid'      # Godot's own numbers; left lying they block the update
git add shots
git $ME commit -qm "Pictures from the Mac" -- shots
if git $ME pull -q --rebase --autostash && git push -q; then
	echo "Done. The pictures are on the branch."
else
	echo "The pictures are saved but GitHub did not take them. Drag them from the folder that just opened into our chat."
	open "$SHOTS"
fi
