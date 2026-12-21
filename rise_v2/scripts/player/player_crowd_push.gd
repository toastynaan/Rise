class_name PlayerCrowdPush
extends Node
## Makes the swarm solid for the player.
##
## Add as a child of Player, named "CrowdPush".
##
## Swarm enemies are not physics bodies, so the player would run straight
## through them. Each tick this node looks at the enemies touching the
## player and works out two things: a push away from them, and a slowdown.
## PlayerController applies both. Being surrounded then pins the player.
##
## Enemies well above or below the player are ignored, so jumping over a
## thin line of them works.

## Enemies closer than this count as touching, in meters.
@export var reach: float = 0.95
## Push speed when an enemy is right on top of the player, in m/s.
@export var push_speed: float = 5.0
@export var max_push: float = 6.0
## Share of run speed lost per touching enemy.
@export var slow_per_enemy: float = 0.1
## The slowdown never goes below this share of run speed.
@export var min_speed_factor: float = 0.45
## Enemies further than this above or below the player are ignored.
@export var height_reach: float = 1.2

var _push: Vector3 = Vector3.ZERO
var _speed_factor: float = 1.0


## Call once per physics tick with the player's position.
func update(position: Vector3) -> void:
	_push = Vector3.ZERO
	_speed_factor = 1.0
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return

	var push: Vector3 = Vector3.ZERO
	var touching: int = 0
	for index in horde.query_circle(position, reach):
		var away: Vector3 = position - horde.get_agent_position(index)
		if absf(away.y) > height_reach:
			continue
		away.y = 0.0
		var distance: float = away.length()
		if distance < 0.001:
			continue
		push += away / distance * (reach - distance) / reach
		touching += 1

	_push = (push * push_speed).limit_length(max_push)
	_speed_factor = maxf(1.0 - slow_per_enemy * touching, min_speed_factor)


## Extra velocity from the crowd, in m/s.
func get_push() -> Vector3:
	return _push


## 1 when free. Lower when enemies are in the way.
func get_speed_factor() -> float:
	return _speed_factor
