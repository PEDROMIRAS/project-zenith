#!/bin/sh
# Runs every test: sh tools/test.sh (GODOT=path of godot, if it is not in the PATH). Takes about 20 seconds.
# Those that write the shared test save go one after another; the rest at once.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/*console.exe | head -1)}"
logs=$(mktemp -d)
one() {
	"$GODOT" --headless --fixed-fps 60 --path . --script "$1" > "$logs/$(basename "$1").log" 2>&1
	code=$?
	# A script error does not change the exit code of Godot.
	if [ $code != 0 ] || grep -q 'SCRIPT ERROR' "$logs/$(basename "$1").log"; then
		echo "FALLA $1"; grep -E '^\{|SCRIPT|stuck|escapes|cannot' "$logs/$(basename "$1").log" | head -8; touch "$logs/failed"
	else
		echo "bien  $1"
	fi
}
saves="memory slash gorge inn save quest player boss menu title"
(for t in $saves; do one tests/test_$t.gd; done) &
for t in tests/test_*.gd; do
	n=${t#tests/test_}
	case " $saves " in *" ${n%.gd} "*) ;; *) one "$t" & ;; esac
done
wait
[ ! -e "$logs/failed" ]
