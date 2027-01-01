#!/bin/sh
# Runs every test, several at a time: sh tools/test.sh (GODOT=path of godot, if it is not in the PATH). Takes about a minute.
if [ "$1" = one ]; then
	log="$3/$(basename "$2").log"
	"$GODOT" --headless --fixed-fps 60 --path . --script "$2" > "$log" 2>&1
	code=$?
	# A script error does not change the exit code of Godot.
	if [ $code != 0 ] || grep -q 'SCRIPT ERROR' "$log"; then
		echo "FALLA $2"; grep -E '^\{|SCRIPT|stuck|escapes|cannot' "$log" | head -8; touch "$3/failed"
	else
		echo "bien  $2"
	fi
	exit
fi
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-$(command -v godot || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/*console.exe | head -1)}"
logs=$(mktemp -d)
# The longest first.
{ echo tests/test_world.gd; echo tests/test_gorge.gd; ls tests/test_*.gd | grep -v 'test_world\|test_gorge'; } | xargs -P 8 -I{} sh tools/test.sh one {} "$logs"
[ ! -e "$logs/failed" ]
