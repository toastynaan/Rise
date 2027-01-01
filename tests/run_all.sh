#!/bin/sh
# Runs headless test files.
#   tests/run_all.sh                runs every tests/test_*.gd file
#   tests/run_all.sh horde gore     runs only test_horde.gd and test_gore.gd
# The benchmark, the balance bot and the movement probe are not tests. Run
# them with tests/run_bench.sh, tests/run_bot.sh and tests/run_move_probe.sh.
# Run only the areas you changed. Set GODOT to use a different Godot binary.
#
# Each test has a time limit because a script error makes Godot hang
# instead of quitting.

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
TIME_LIMIT_SECONDS=120

cd "$(dirname "$0")/.." || exit 1

# Refresh the script class list so new class_name scripts are found.
"$GODOT" --headless --import > /dev/null 2>&1

# Test names are the file names without "test_" and ".gd".
if [ "$#" -gt 0 ]; then
	test_names="$*"
else
	test_names=$(ls tests/test_*.gd | sed -e 's|tests/test_||' -e 's|\.gd$||' | grep -v -e '^harness$' -e '^bench$' -e '^bot$' -e '^shots$' -e '^views$' -e '^gallery$' -e '^looks' -e '^floor_views$' -e '^move_probe$')
fi

# Each test is its own process, so several run side by side. Set JOBS to
# change how many.
JOBS="${JOBS:-4}"
folder="$(mktemp -d)"

run_one() {
	log_file="$folder/$1.log"
	"$GODOT" --headless --fixed-fps 60 -s tests/run_test.gd -- "$1" > "$log_file" 2>&1 &
	godot_pid=$!
	waited=0
	while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt "$TIME_LIMIT_SECONDS" ]; do
		sleep 1
		waited=$((waited + 1))
	done
	if kill -0 "$godot_pid" 2> /dev/null; then
		kill "$godot_pid"
		echo "TIMED OUT after $TIME_LIMIT_SECONDS seconds" >> "$log_file"
		echo 1 > "$folder/$1.result"
	else
		wait "$godot_pid"
		echo $? > "$folder/$1.result"
	fi
}

running=0
for test_name in $test_names; do
	run_one "$test_name" &
	running=$((running + 1))
	if [ "$running" -ge "$JOBS" ]; then
		wait
		running=0
	fi
done
wait

result=0
for test_name in $test_names; do
	echo "=== tests/test_$test_name.gd ==="
	grep -E "^\[|PASS|FAIL|INFO|ERROR|TIMED OUT|at: .*\.gd" "$folder/$test_name.log"
	[ "$(cat "$folder/$test_name.result")" = "0" ] || result=1
	# A script error does not stop a test, but it is always a bug.
	if grep -q "SCRIPT ERROR" "$folder/$test_name.log"; then
		echo "  FAIL  $test_name had script errors"
		result=1
	fi
done
rm -rf "$folder"

if [ "$result" -eq 0 ]; then
	echo "ALL TESTS PASSED"
else
	echo "SOME TESTS FAILED"
fi
exit "$result"
