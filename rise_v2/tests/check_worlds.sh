#!/bin/sh
# Runs tests/test_worlds.gd for several floors and seeds, side by side.
#   tests/check_worlds.sh            all five worlds on two seeds
#   tests/check_worlds.sh 3          one world on two seeds
#   tests/check_worlds.sh 3 7 8 9    one world on these seeds
# Set SKIP_IMPORT=1 if no script was added since the last import. JOBS is how
# many run at once (6).
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1
# Two scripts with one class_name: one of them breaks, but only after the next
# import, so a check would still pass.
twice="$(grep -rhoE "^class_name [A-Za-z0-9_]+" scripts --include='*.gd' | sort | uniq -d)"
if [ -n "$twice" ]; then
	echo "  FAIL  used by two scripts: $twice"
	exit 1
fi
floors="${1:-2 3 4 5 6}"
[ "$#" -gt 0 ] && shift
seeds="${*:-7 4321}"
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import 2>&1 | grep -E "ERROR|at: .*[.]gd" | head -20
folder="$(mktemp -d)"
for floor in $floors; do
	for seed in $seeds; do
		echo "$floor $seed"
	done
done | xargs -P "${JOBS:-6}" -L 1 sh -c 'perl -e "alarm 60; exec @ARGV" "$0" --headless --fixed-fps 60 -s tests/run_test.gd -- worlds "$2" "$3" > "$1/$2_$3.log" 2>&1 || echo "  FAIL  floor $2 seed $3 (failures, a crash or no end after 60 s)" >> "$1/$2_$3.log"' "$GODOT" "$folder"
result=0
for log in "$folder"/*.log; do
	grep -E "^\[|PASS|FAIL|INFO|ERROR|at: .*\.gd" "$log" | uniq -c | sed 's/^ *1 / /'
	grep -qE "  FAIL|SCRIPT ERROR" "$log" && result=1
done
rm -rf "$folder"
exit "$result"
