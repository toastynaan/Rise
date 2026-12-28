class_name MovementFeel
extends Resource
## Every number that decides how moving feels, in one place.
##
## Open resources/player/movement_feel.tres in the inspector and change the
## numbers there. The scripts in scripts/player/ read them through
## MovementFeel.get_feel().
##
## The first groups are the plain body: running, jumping, sliding. "Tech" is
## what takes skill and always fades back to running speed. "Growth" holds
## the limits of what a run can add. The two stay apart.

const _PATH: String = "res://resources/player/movement_feel.tres"

@export_group("Running")
## In m/s. Growth is added on top. See PlayerStats.
@export var run_speed: float = 7.5
## How quickly the player reaches full speed on the ground, in m/s per second.
@export var ground_acceleration: float = 70.0
## How quickly the player stops when there is no input, in m/s per second.
@export var ground_deceleration: float = 55.0
## Steering while in the air. High values give strong air control.
@export var air_acceleration: float = 35.0
## Whatever stands this high or lower is stepped onto without a stop, in
## meters. The swarm walks up the same steps. See NavGrid.
@export var step_height: float = 0.5

@export_group("Jumping")
## How high a jump goes, in meters.
@export var jump_height: float = 1.6
@export var gravity: float = 28.0
@export var max_fall_speed: float = 45.0
## A jump still works this long after running off an edge, in seconds.
@export var coyote_time: float = 0.13
## A jump pressed this long before landing still happens, in seconds.
@export var buffer_time: float = 0.15
## The soft peak: while jump is held and the player rises or falls slower
## than this, in m/s, gravity is weaker.
@export var peak_speed: float = 1.2
## The share of gravity left at the peak. Lower floats longer. The fall after
## it is a little faster to make up for it, so a jump always covers the same
## distance and the gaps of the levels stay right.
@export_range(0.3, 1.0) var peak_gravity: float = 0.6

@export_group("Sliding")
## Lost every second to the ground, in m/s.
@export var friction: float = 2.4
## Grows with the square of the speed. It sets the top speed of a long slope.
@export var air_drag: float = 0.011
## Slower than this a slide cannot start.
@export var least_speed: float = 3.0
## A slide ends below this share of running speed. The player is on their feet
## again before it turns into a crawl.
@export_range(0.0, 1.0) var end_share: float = 0.6
## A little speed for dropping into a slide at a run.
@export var first_push: float = 1.6
## How fast the direction can turn, in radians a second. Less at high speed.
@export var turn_rate: float = 2.6
## Lost every second while steering against the slide, in m/s.
@export var brake: float = 9.0
## After a slide: lost every second on foot, in m/s, until the player only
## runs.
@export var foot_loss: float = 15.0
## After a slide: how fast the player turns on foot, in radians a second, and
## what steering back or letting go of the keys takes off every second, in m/s.
@export var foot_turn_rate: float = 9.0
@export var foot_brake: float = 40.0
## After a slide: lost every second in the air, in m/s.
@export var air_loss: float = 0.8
## Faster than this a slide knocks small enemies aside.
@export var bash_speed: float = 10.0
## The damage of one blow at 15 m/s, for a new player. A slide strikes 30
## times a second: an enemy alone in its way takes about four blows before it
## is past, one in a dense crowd about two. Twice as fast hits twice as hard.
@export var bash_damage: float = 10.0
## Added to it for every level. Might and hit damage multiply the sum.
@export var bash_damage_per_level: float = 0.1
## Added for the level times the level: 1 at level 8, 126 at level 95 and 358
## at level 160. So each level is worth more than the one before, as the
## health of the swarm rises too. This is most of the damage from floor 2 on.
@export var bash_damage_growth: float = 0.014
## A Snowball makes a slide at most this many times as wide.
@export var widest_bash: float = 2.0
## Faster than this a slide breaks trees and weak walls.
@export var break_speed: float = 13.0

@export_group("Tech")
## A dash that turns into a slide starts it at this speed at most, in m/s. A
## player who was faster before the dash keeps that speed.
@export var dash_slide_speed: float = 20.0
## Clean landing: slide pressed this close to the moment of landing, before
## or after, in seconds.
@export var clean_landing_window: float = 0.15
## The speed a clean landing gives, in m/s.
@export var clean_landing_push: float = 2.0
## Clean landings in a row give less and less, so speed on flat ground always
## fades. The last share holds until the player is back to running. A hop
## loses about 0.7 m/s in the air and more at the landing. See landing_loss.
@export var clean_landing_shares: Array[float] = [1.0, 0.6, 0.3, 0.1]
## Every landing after a real jump costs this share of the speed above running
## speed, clean or not. Ground that falls away costs nothing. Higher makes
## hopping over flat ground fade sooner: at 0.15 a player with 20 m/s is back
## to running after 6 seconds, and after 9 with clean landings only.
@export_range(0.0, 0.5) var landing_loss: float = 0.15
## Never a dead stop: a body that has to go at most this far to the side, in
## meters, slips past what it hit. A body beside a trunk stands 0.95 from its
## middle, so 0.8 leaves only the very middle of a trunk to stop the player.
@export var corner_reach: float = 0.8
## The same for a slide fast enough to break things. Higher means fewer trees
## fall and more are slipped past.
@export var fast_corner_reach: float = 0.45
## Head hop: how high each hop in a row goes, as a share of a normal jump.
## After the last one the player has to stand on the ground for a moment. The
## swarm cannot reach a player who hops, so a longer row makes the crowd a safe
## place.
@export var head_hop_shares: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.5, 0.3]
## The row starts over after this long on the ground, in seconds. Sliding and
## several short landings count together.
@export var head_hop_rest: float = 0.3
## The feet may be this far above the head, or this far below its top, in
## meters. A jump on level ground ends close to the top of a small enemy.
@export var head_hop_above: float = 0.9
@export var head_hop_below: float = 0.65
## The head may be this far to the side of the feet, in meters, on top of how
## wide the enemy is.
@export var head_hop_side: float = 0.75
## A fast player reaches this far ahead, in seconds of flight.
@export var head_hop_look: float = 0.08
## Kick off: how far from the body a tree or a wall may be, in meters.
@export var kick_reach: float = 0.55
## How high each kick before touching the ground goes, as a share of a normal
## jump. After the last one there are no more.
@export var kick_shares: Array[float] = [1.0, 0.8, 0.6, 0.4]
## Kicks never lift the player higher than this above the ground they last
## stood on, in meters. Higher up a kick only turns them.
@export var kick_ceiling: float = 3.5
## A kick gives back the best speed of the last moment, in seconds. That is
## how late after hitting the wall the press may come.
@export var kick_memory: float = 0.2
## Steering back into the wall does not count for this long after a kick, in
## seconds.
@export var kick_hold: float = 0.25

@export_group("Growth")
## Running speed from everything that lasts, at most, in m/s.
@export var top_run_speed: float = 12.0
@export var most_extra_jumps: int = 3
## Times the normal jump height, at most.
@export var most_jump_height: float = 2.0
## The share of its speed loss a slide always keeps.
@export var least_slide_loss: float = 0.4

@export_group("School slides")
## With this many cards in a school the slide gains what that school does.
@export var school_slide_cards: int = 3
## Frost: the share of its speed loss that a slide keeps while it glides on
## ice. What the run has added (Growth) is multiplied with it.
@export_range(0.0, 1.0) var ice_loss: float = 0.1
## The slide still glides for this long after the ice, in seconds. It joins
## single patches into a road.
@export var ice_carry: float = 1.0
## Gliding helps less and less, and not at all after this long without a
## pause, in seconds. It is what ends a slide on ice that never ends.
@export var ice_wears_off: float = 4.3
## The line of ice behind a slide: how wide it is, in meters.
@export var ice_line_width: float = 2.0
## How long the line lasts before it melts, in seconds.
@export var ice_line_time: float = 3.6
## The most sheets that lie in the line, one for every 1.2 m. All ice of a
## level shares 90. The line only takes what the abilities leave.
@export var ice_line_sheets: int = 20
## The own line counts as ice only after this long, in seconds. It keeps a
## slide from gliding on the ice it lays in the same moment.
@export var ice_moment: float = 0.4
## Fire: how wide the trail of flames is, in meters.
@export var fire_trail_width: float = 1.3
## How long each flame burns, in seconds. It sets how long the trail is.
@export var fire_trail_time: float = 1.4
## What the flames deal twice a second, as a share of one blow of the slide.
@export var fire_trail_share: float = 0.3
## Jumping out bursts after this much sliding on the ground, in seconds.
@export var fire_burst_after: float = 0.8
@export var fire_burst_radius: float = 2.6
## The damage of the burst, in blows of the slide.
@export var fire_burst_share: float = 2.0
## Blood: the speed one enemy gives, and one that is heavy, in m/s.
@export var blood_gift: float = 0.5
@export var blood_gift_heavy: float = 0.25
## Enemies give nothing to someone this fast, in m/s.
@export var blood_top_speed: float = 20.0
## The same enemy gives again after this long, in seconds.
@export var blood_pause: float = 1.5
## Enemies give less and less, and cost speed again, after this long from one
## to the next, in seconds. It is what ends a slide through an endless crowd.
@export var blood_wears_off: float = 6.0
## Blade: one cut deals and costs as much as this many blows of the slide.
@export var blade_worth: float = 3.0
## The same enemy is cut again after this long, in seconds.
@export var blade_pause: float = 0.4
## Force: how fast a struck enemy flies, times the speed of the slide.
@export var force_throw: float = 1.2
## The damage of its landing, as a share of the blow.
@export var force_landing_share: float = 1.0
## How many others one flying body knocks down in its way, at most.
@export var force_knocks_down: int = 4

@export_group("Cards")
## Level-up cards wait for a slide or a jump to end, this long at most, in
## seconds.
@export var longest_card_wait: float = 4.0

static var _feel: MovementFeel


static func get_feel() -> MovementFeel:
	if _feel == null:
		_feel = load(_PATH)
	return _feel
