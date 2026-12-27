#!/bin/sh
# Opens a window, plays a build for a few seconds and saves screenshots.
#   tests/run_shots.sh out=/some/dir abilities=severing_slash:4:1,cleave:2 class=severer:3
# Options, each as name=value:
#   abilities  id:tier:form, separated by commas. Tier 0 to 5, form 0 or 1.
#              A fourth part (id:3:0:f) takes the Fusion transformation.
#   class      id:tier          fusions, traits   ids separated by commas
#   crowd      enemies (150)    wait   seconds before the first shot (5)
#   shots      how many (4)     gap    seconds between them (0.6)
#   skill=1    fires the class skill before every shot, skill=2 the Shift skill
#   jump=1     jumps before every shot
#   slide=1    slides    run=0      stands still   yaw   which way the camera looks, in degrees
#   level=forest  in the forest instead of the arena. at=x:z sets the place
#   health     enemy health multiplier (1). 5 or so shows a later floor
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
log_file="$(mktemp)"
# New scripts are unknown to Godot until an import has seen them. Set
# SKIP_IMPORT=1 when starting several at once, after one import.
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" -s tests/run_test.gd -- shots "$@" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 60 ]; do
	sleep 1
	waited=$((waited + 1))
done
kill "$godot_pid" 2> /dev/null && echo "TIMED OUT"
grep -E "INFO|ERROR|at: .*\.gd" "$log_file" | sort | uniq -c | head -40
rm -f "$log_file"
