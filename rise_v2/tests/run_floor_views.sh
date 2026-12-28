#!/bin/sh
# Saves pictures of a world below the forest. The window opens off the screen,
# so it disturbs nobody.
#   tests/run_floor_views.sh floor=3 out=/some/dir seed=42
# Options, each as name=value:
#   floor  2 to 6              out    the folder for the pictures (/tmp)
#   seed   which world (any)   views  only these, separated by commas. The names
#          are in the world's get_views()
#   at=x:z:yaw:pitch           one picture from any place, in degrees
#   near=SoulLantern           one picture 7 m south of the first thing of that
#          class. away=12 stands further off
#   kill=10  kills the nearest enemies just before the picture
#   crowd=80  with enemies     blast=8  breaks everything within 8 m first
#   build=fireball,cleave  fights with these moves first. fight=2  for so long
#   breach=1  while the floor collapses   hud=1  with the interface
#   hide   nodes to leave out, such as Hazard,Ground
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
log_file="$(mktemp)"
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" --position -6000,200 -s tests/run_test.gd -- floor_views "$@" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 90 ]; do
	sleep 1
	waited=$((waited + 1))
done
kill "$godot_pid" 2> /dev/null && echo "TIMED OUT"
grep -E "INFO|ERROR|seed|at: .*\.(gd|gdshader)|error" "$log_file" | sort | uniq -c | head -40
rm -f "$log_file"
