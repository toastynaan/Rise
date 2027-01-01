#!/bin/sh
# Runs over the floors without a window and prints everything that does not
# feel smooth. See tests/test_move_probe.gd.
#   tests/run_move_probe.sh          all six floors, side by side
#   tests/run_move_probe.sh 1 3      only these floors
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
"$GODOT" --headless --import > /dev/null 2>&1
folder="$(mktemp -d)"
[ "$#" -gt 0 ] || set -- 1 2 3 4 5 6
for floor in "$@"; do
	perl -e 'alarm 400; exec @ARGV' "$GODOT" --headless --fixed-fps 60 -s tests/run_test.gd -- move_probe "$floor" > "$folder/$floor.log" 2>&1 &
done
wait
for floor in "$@"; do
	grep -E "^\[|INFO|SCRIPT ERROR|at: .*\.gd" "$folder/$floor.log"
done
rm -rf "$folder"
