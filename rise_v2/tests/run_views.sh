#!/bin/sh
# Opens a window and saves one picture from each fixed place in the forest.
#   tests/run_views.sh out=/some/dir seed=42
# Options, each as name=value:
#   out    the folder for the pictures (/tmp)
#   seed   which forest (any)       views  only these, separated by commas
#   crowd  enemies in the last picture (80)   hud=1  with the interface
#   breach=1  while the floor collapses
#   mood   a file in resources/forest/moods, such as golden_morning
#   hide   nodes of the floor to leave out, such as Growth,Bushes
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
log_file="$(mktemp)"
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" -s tests/run_test.gd -- views "$@" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 90 ]; do
	sleep 1
	waited=$((waited + 1))
done
kill "$godot_pid" 2> /dev/null && echo "TIMED OUT"
grep -E "INFO|ERROR|at: .*\.(gd|gdshader)" "$log_file" | sort | uniq -c | head -40
rm -f "$log_file"
