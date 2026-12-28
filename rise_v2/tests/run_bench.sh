#!/bin/sh
# Runs the benchmark in a window and prints the frame rate.
#   tests/run_bench.sh                       500 enemies, 1920 x 1080 window
#   tests/run_bench.sh 800                   800 enemies
#   tests/run_bench.sh 500 fullscreen        native fullscreen, the real target
#   tests/run_bench.sh 500 window /some/dir  also saves two screenshots there
#   tests/run_bench.sh 400 window "" forest  the same in the forest
#   tests/run_bench.sh 400 window "" floor3  the same on floor 3
#   tests/run_bench.sh 400 window "" breaking  the forest, while a boulder
#                                            rolls and trees fall all the time
#   tests/run_bench.sh 400 window "" cast=4  the mixed crowd of floor 4
# It takes about 25 seconds. Set GODOT to use a different Godot binary.

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1

log_file="$(mktemp)"
# New scripts are unknown to Godot until an import has seen them. Set
# SKIP_IMPORT=1 when starting several at once, after one import.
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" -s tests/run_test.gd -- bench "${1:-500}" "${2:-window}" "${3:-}" "${4:-}" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 60 ]; do
	sleep 1
	waited=$((waited + 1))
done
if kill -0 "$godot_pid" 2> /dev/null; then
	kill "$godot_pid"
	echo "TIMED OUT. Last output:"
	tail -n 20 "$log_file"
else
	grep -E "^\[|PASS|FAIL|INFO|ERROR" "$log_file"
fi
rm -f "$log_file"
