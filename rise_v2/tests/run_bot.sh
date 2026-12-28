#!/bin/sh
# Runs the balance bot: one whole ten-minute raid, played headless at
# full speed, with a report for every minute of the clock.
#   tests/run_bot.sh              a build that mixes Blade and Force
#   tests/run_bot.sh blade        one school: blade, force or necro
#   tests/run_bot.sh warlord      Necromancy and Force
#   tests/run_bot.sh deathblade   Necromancy and Blade
#   tests/run_bot.sh crimson      Blood and Blade
#   tests/run_bot.sh bloodgrip    Blood and Force
#   tests/run_bot.sh inferno      Fire and Force
#   tests/run_bot.sh legion       Fire and Necromancy
#   tests/run_bot.sh cataclysm    Force and Frost
#   tests/run_bot.sh frozenlegion Necromancy and Frost
#   tests/run_bot.sh redice       Blood and Frost
#   tests/run_bot.sh hellfire     Fire and Blood
#   tests/run_bot.sh firefrost    Fire and Frost
#   tests/run_bot.sh stormedge    Lightning and Blade
#   tests/run_bot.sh skyhold      Lightning and Force
#   tests/run_bot.sh plasma       Fire and Lightning
#   tests/run_bot.sh absolutestorm Lightning and Frost
#   tests/run_bot.sh liveblood    Blood and Lightning
#   tests/run_bot.sh martyr       Blood and Aegis
#   tests/run_bot.sh soul         Soul, as a Soulreaper. twinsoul: as a Twinsoul
#   tests/run_bot.sh ki           Ki, as a Monk. shadowboxer: as a Shadowboxer
#   tests/run_bot.sh aegis        Aegis, as a Bulwark. vanguard: as a Vanguard
#   tests/run_bot.sh emptysword   Ki and Blade
#   tests/run_bot.sh rebound      Ki and Force
#   tests/run_bot.sh hollowfist   Ki and Necromancy
#   tests/run_bot.sh stormlegion  Lightning and Necromancy
#   tests/run_bot.sh deathdominion Soul and Necromancy
#   tests/run_bot.sh outofbody    Soul and Force
#   tests/run_bot.sh deathwarrant Soul and Blade
#   tests/run_bot.sh openvein     Blood and Void
#   tests/run_bot.sh dimstorm     Lightning and Void
#   tests/run_bot.sh countercurrent Lightning and Aegis
#   tests/run_bot.sh worldcut     Void and Blade
#   tests/run_bot.sh terminal     Void and Force
#   tests/run_bot.sh riftlegion   Void and Necromancy
#   tests/run_bot.sh riftfire     Fire and Void
#   tests/run_bot.sh divineflame  Fire and Aegis
#   tests/run_bot.sh frozendimension Frost and Void
#   tests/run_bot.sh hollowice    Frost and Aegis
#   tests/run_bot.sh soulreaver   Blood and Soul
#   tests/run_bot.sh soulflame    Fire and Soul
#   tests/run_bot.sh winterspirit Frost and Soul
#   tests/run_bot.sh abyss        Void and Soul
#   tests/run_bot.sh spiritstorm  Lightning and Soul
#   tests/run_bot.sh shatterguard Aegis and Blade
#   tests/run_bot.sh recoil       Aegis and Force
#   tests/run_bot.sh deathwatch   Aegis and Necromancy
#   tests/run_bot.sh galvanicfist Ki and Lightning
#   tests/run_bot.sh vanishingblow Void and Ki
#   tests/run_bot.sh borrowedstrength Soul and Ki
#   tests/run_bot.sh heartbeat    Blood and Ki
#   tests/run_bot.sh dragonfist   Fire and Ki
#   tests/run_bot.sh whitecrane   Ki and Frost
#   tests/run_bot.sh misdirection Aegis and Void
#   tests/run_bot.sh afterlife    Soul and Aegis
#   tests/run_bot.sh brokenguard  Ki and Aegis
#   tests/run_bot.sh blade 3 cleave   stop after 3 minutes, start with Cleave
#   tests/run_bot.sh blade 10 "" lap  never dodge (the default is to kite)
#   tests/run_bot.sh blade 10 "" kite 6   go down all six floors with one build
# One floor takes one to three minutes. Set GODOT to use a different Godot
# binary.

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.." || exit 1

log_file="$(mktemp)"
# New scripts are unknown to Godot until an import has seen them. Set
# SKIP_IMPORT=1 when starting several at once, after one import.
[ -n "$SKIP_IMPORT" ] || "$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" --headless --fixed-fps 60 -s tests/run_test.gd -- bot "${1:-mixed}" "${2:-10}" "${3:-}" "${4:-kite}" "${5:-1}" > "$log_file" 2>&1 &
godot_pid=$!
waited=0
while kill -0 "$godot_pid" 2> /dev/null && [ "$waited" -lt $((480 * ${5:-1})) ]; do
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
