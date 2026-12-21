#!/bin/sh
# Runs the balance bot: one whole ten-minute raid, played headless at
# full speed, with a report for every minute of the clock.
#   tests/run_bot.sh          a build that mixes Blade and Force
#   tests/run_bot.sh blade    a build that favours Blade cards
#   tests/run_bot.sh force    a build that favours Force cards
# It takes one to three minutes. Set GODOT to use a different Godot binary.

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1

log_file="$(mktemp)"
"$GODOT" --headless --fixed-fps 60 -s tests/run_test.gd -- bot "${1:-mixed}" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 480 ]; do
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
