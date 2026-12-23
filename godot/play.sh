#!/bin/bash
# Gets the newest game and opens it. Stops, and says so, if it cannot get the newest.
#   bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/practical-pascal-udkcgt/godot/play.sh)
BRANCH=claude/practical-pascal-udkcgt
URL=${REPO_URL:-https://github.com/hhptvoka1379/hydropower-tycoon}
D="$HOME/hydropower-draft"
ME="-c user.name=hhptvoka1379 -c user.email=83844662+hhptvoka1379@users.noreply.github.com"
stop() { echo; echo "STOPPED, nothing was started: $1"; echo "Copy the lines above into the chat."; exit 1; }
[ -d "$D/.git" ] || git clone -q -b "$BRANCH" "$URL" "$D" || stop "the download failed."
cd "$D" || stop "there is no folder $D."
git clean -fq -- '*.gd.uid' '*.gdshader.uid'      # numbers Godot makes for itself; left lying they block the update
git fetch -q origin "$BRANCH" || stop "GitHub could not be reached."
git $ME pull -q --rebase --autostash origin "$BRANCH" || stop "the update did not go through."
[ "$(git merge-base HEAD FETCH_HEAD)" = "$(git rev-parse FETCH_HEAD)" ] || stop "this is still not the newest version."
echo "Newest version: $(git log -1 --format='%h, %cd' --date=format:'%d %b %H:%M' FETCH_HEAD)"
exec bash godot/try.sh
