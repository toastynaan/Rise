#!/bin/sh
# Runs headless test files.
#   tests/run_all.sh                runs every tests/test_*.gd file
#   tests/run_all.sh horde gore     runs only test_horde.gd and test_gore.gd
# The benchmark and the balance bot are not tests. Run them with
# tests/run_bench.sh and tests/run_bot.sh.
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
	test_names=$(ls tests/test_*.gd | sed -e 's|tests/test_||' -e 's|\.gd$||' | grep -v -e '^harness$' -e '^bench$' -e '^bot$')
fi

result=0
for test_name in $test_names; do
	test_file="tests/test_$test_name.gd"

	echo "=== $test_file ==="
	log_file="$(mktemp)"
	"$GODOT" --headless --fixed-fps 60 -s tests/run_test.gd -- "$test_name" > "$log_file" 2>&1 &
	godot_pid=$!

	waited=0
	while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt "$TIME_LIMIT_SECONDS" ]; do
		sleep 1
		waited=$((waited + 1))
	done

	if kill -0 "$godot_pid" 2> /dev/null; then
		kill "$godot_pid"
		echo "TIMED OUT after $TIME_LIMIT_SECONDS seconds. Last output:"
		tail -n 20 "$log_file"
		result=1
	else
		wait "$godot_pid" || result=1
		grep -E "^\[|PASS|FAIL|INFO|ERROR" "$log_file"
	fi
	rm -f "$log_file"
done

if [ "$result" -eq 0 ]; then
	echo "ALL TESTS PASSED"
else
	echo "SOME TESTS FAILED"
fi
exit "$result"
