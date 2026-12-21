#!/bin/zsh
set -eu
cd "${0:A:h}"
game="$PWD/Game"
engine="/Applications/Godot.app/Contents/MacOS/Godot"
if [[ ! -x "$engine" ]]; then
    engine="$HOME/Applications/Godot.app/Contents/MacOS/Godot"
fi
if [[ ! -x "$engine" || ! -f "$game/project.godot" ]]; then
    print -u2 "Open Game/project.godot in Godot 4.8 and press F5."
    exit 1
fi
# Import new or changed assets (sounds, models) before playing; a few seconds when nothing changed.
"$engine" --headless --path "$game" --import
exec "$engine" --path "$game" "$@"
