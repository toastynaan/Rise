#!/bin/sh
# Films attacks and saves one sheet of eight moments for each.
#   tests/run_gallery.sh out=/some/dir moves=fireball:0,fireball:3:1,cleave:3:0:f fusions=deathblade
#   tests/run_gallery.sh out=/some/dir skills=pyromancer:3,pyromancer:3:2
# Options, each as name=value:
#   moves    id:tier:form, separated by commas. A last :f takes the form of a
#            Fusion that is named in fusions=
#   skills   class:tier. A last :2 films the Shift skill. with= gives moves too
#   level=arena   on grey stone instead of in the forest. at=x:z sets the place
#   near (4)      how close the crowd stands, in meters
#   crowd (26)    health (4)    settle (8 ticks before it may fire)
#   rank     1 shows a move as its first card gives it. Without, it has every rank
#   yaw (0)  pitch (-22)  zoom (1.5)  hold (1 tick on the skill button)
#   pin=0    lets the player move, for skills that carry them
#   wait (130)  the most ticks a move may take to fire
#   run      ticks the player runs before the film. warm: ticks before a skill
#   again    presses the skill twice, this many ticks apart, and films the second
#   film=4   a video of this many seconds in place of a sheet. Needs ffmpeg
#   with=    more moves for the build, separated by commas
# TEST=looks_raised takes pictures of the player's dead: tests/test_looks_raised.gd.
# Moves and skills that need one of these have it in HABITS and SKILL_HABITS
# in tests/test_gallery.gd. The window is off the screen, and no_focus.m keeps
# Godot from making itself the front app. If a film ever gets there anyway, it is
# stopped at once.
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
LIMIT="${LIMIT:-240}"
cd "$(dirname "$0")/.." || exit 1
log_file="$(mktemp)"
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
quiet="${TMPDIR:-/tmp}/rise_no_focus.dylib"
if [ ! -f "$quiet" ] || [ tests/no_focus.m -nt "$quiet" ]; then
	clang -dynamiclib -arch arm64 -arch x86_64 -framework AppKit -framework ApplicationServices -o "$quiet" tests/no_focus.m || exit 1
fi
DYLD_INSERT_LIBRARIES="$quiet" "$GODOT" --fixed-fps 60 --disable-vsync --audio-driver Dummy --windowed --resolution 1920x1080 --position 4000,4000 -s tests/run_test.gd -- "${TEST:-gallery}" "$@" > "$log_file" 2>&1 &
godot_pid=$!
# The guard.
(while kill -0 "$godot_pid" 2> /dev/null; do
	if lsappinfo info -only pid "$(lsappinfo front)" | grep -q "pid = $godot_pid "; then
		kill "$godot_pid"
		echo "STOPPED: the film took the focus"
	fi
	sleep 0.1
done) &
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt "$LIMIT" ]; do
	sleep 1
	waited=$((waited + 1))
done
kill "$godot_pid" 2> /dev/null && echo "TIMED OUT"
grep -E "INFO|ERROR|at: .*\.gd|\.gdshader" "$log_file" | sort | uniq -c | sort -rn | head -40
rm -f "$log_file"
# film= left a folder of pictures for each move.
for option in "$@"; do
	case "$option" in out=*) out="${option#out=}" ;; esac
done
for folder in "$out"/*_frames; do
	[ -d "$folder" ] || continue
	ffmpeg -y -loglevel error -framerate 30 -i "$folder/%04d.jpg" -pix_fmt yuv420p -crf 20 "${folder%_frames}.mp4" &&
		rm -f "$folder"/[0-9]*.jpg && rmdir "$folder"
done
