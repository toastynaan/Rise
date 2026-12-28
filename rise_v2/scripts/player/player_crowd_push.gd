class_name PlayerCrowdPush
extends Node
## Makes the swarm solid for the player.
##
## Add as a child of Player, named "CrowdPush". It expects a sibling named
## "Stats": armor makes the crowd push and slow the player less.
##
## Swarm enemies are not physics bodies, so the player would run straight
## through them. Each tick this node looks at the enemies touching the
## player and works out two things: a push away from them, and a slowdown.
## PlayerController applies both. Being surrounded then pins the player.
##
## Enemies come and go around the player in every tick. Both follow what is
## there a little late, so the crowd feels like a soft weight and not like a
## row of kicks.
##
## Enemies well above or below the player are ignored, so jumping over a
## thin line of them works.
##
## With the "through_the_gap" trait (Bladedancer) only heavy enemies push
## and slow a player who keeps running. With "breaker" (Icebreaker) a Frozen
## enemy does neither. A numb enemy (see ShockRules) does neither, unless it
## is heavy.

## Enemies closer than this count as touching, in meters.
@export var reach: float = 0.95
## Push speed when an enemy is right on top of the player, in m/s.
@export var push_speed: float = 5.0
@export var max_push: float = 6.0
## Share of run speed lost per touching enemy.
@export var slow_per_enemy: float = 0.1
## The slowdown never goes below this share of run speed.
@export var min_speed_factor: float = 0.45
## How quickly the push and the slowdown follow the crowd. Higher is quicker and
## rougher.
@export var softness_pace: float = 12.0
## Enemies further than this above or below the player are ignored.
@export var height_reach: float = 1.2

## True while nothing in the crowd can push or slow the player.
var is_ignored: bool = false
## The same, for rules that may overlap: each puts its own name in here.
var ignored_by: Dictionary = {}

var _push: Vector3 = Vector3.ZERO
## Set by pull(), for one tick.
var _pull: Vector3 = Vector3.ZERO
var _next_pull: Vector3 = Vector3.ZERO
var _speed_factor: float = 1.0

@onready var _stats: PlayerStats = $"../Stats"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _player: PlayerController = get_parent() as PlayerController


## Call once per physics tick with the player's position.
func update(position: Vector3) -> void:
	_pull = _next_pull
	_next_pull = Vector3.ZERO
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or is_ignored or not ignored_by.is_empty():
		_push = Vector3.ZERO
		_speed_factor = 1.0
		return

	var push: Vector3 = Vector3.ZERO
	var touching: int = 0
	var slips_through: bool = _traits.has(&"through_the_gap") and _player.get_move_direction().length() > 0.1
	var breaks_ice: bool = _traits.has(&"breaker")
	for index in horde.query_circle(position, reach):
		if horde.status.shock.is_open(index):
			continue
		if breaks_ice and horde.status.ice.is_frozen(index):
			continue
		var away: Vector3 = position - horde.get_agent_position(index)
		if absf(away.y) > height_reach or (slips_through and not horde.is_agent_heavy(index)):
			continue
		away.y = 0.0
		var distance: float = away.length()
		if distance < 0.001:
			continue
		push += away / distance * (reach - distance) / reach
		touching += 1

	var weight: float = 1.0 - exp(-softness_pace * get_physics_process_delta_time())
	_push = _push.lerp((push * push_speed).limit_length(max_push) * _stats.get_crowd_share(), weight)
	_speed_factor = lerpf(_speed_factor, maxf(1.0 - slow_per_enemy * touching * _stats.get_crowd_share(), min_speed_factor), weight)


## Drags the player along in the next tick, in m/s. For a dying star, and for
## bosses that draw everything in. Call it every tick for as long as it lasts.
func pull(velocity: Vector3) -> void:
	_next_pull += velocity


## Extra velocity from the crowd, in m/s.
func get_push() -> Vector3:
	return _push + _pull


## 1 when free. Lower when enemies are in the way.
func get_speed_factor() -> float:
	return _speed_factor
