#!/bin/sh
# Takes a picture of enemy bodies in a small window. The options are explained
# in tests/test_looks.gd.
#   tests/run_looks.sh out=/some/dir enemies=crawler sheet=poses
# sheet=deaths cuts them apart in the forest: tests/test_looks_deaths.gd.
# sheet=fights shows a floor's swarm or a boss's move: tests/test_looks_fights.gd.
# sheet=moves shows every move of a boss on one sheet: tests/test_looks_moves.gd.
# sheet=bosses shows the six bosses in their poses: tests/test_looks_bosses.gd.
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
log_file="$(mktemp)"
name=looks
case " $* " in *" sheet=deaths "*) name=looks_deaths ;; *" sheet=bosses "*) name=looks_bosses ;; *" sheet=fights "*) name=looks_fights ;; *" sheet=moves "*) name=looks_moves ;; esac
clock=""
case " $* " in *" sheet=moves "*) clock="--fixed-fps 60" ;; esac
"$GODOT" $clock -s tests/run_test.gd -- "$name" "$@" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt 240 ]; do
	sleep 1
	waited=$((waited + 1))
done
kill "$godot_pid" 2> /dev/null && echo "TIMED OUT"
grep -E "INFO|ERROR|at: .*\.gd" "$log_file" | grep -v "leaked at exit" | sort | uniq -c | head -30
rm -f "$log_file"
