class_name PassedEnemies
extends RefCounted
## Notices which enemies the player runs past.
##
## An enemy counts as passed when it was ahead of the running player and
## then falls behind within `reach`. An enemy that only chases from behind
## never counts. Used by Phantom Blades, Sheathe and Carried on the Wind.
##
##   var passed: PassedEnemies = PassedEnemies.new()
##   passed.step(player)          # once per physics tick
##   for index in passed.fresh:   # swarm enemies passed in this tick
##
## `ticks` remembers when each enemy was last passed, for `memory` seconds.
## A swarm enemy is known by its serial and a boss by its instance id, made
## negative.

const _LOOK_AHEAD: float = 1.5
const _RUNNING_SPEED: float = 2.0
const _MAX_HEIGHT_GAP: float = 2.2

var reach: float = 2.5
## Seconds a passed enemy is remembered.
var memory: float = 3.0
## Seconds before the same enemy can be passed again.
var again_after: float = 3.0

var fresh: PackedInt32Array = PackedInt32Array()
var fresh_bosses: Array[BigEnemy] = []
var ticks: Dictionary = {}

## Enemies seen ahead, by key, and the tick they were last seen there.
var _ahead: Dictionary = {}


func step(player: PlayerController) -> void:
	fresh.clear()
	fresh_bosses.clear()
	var now: int = Engine.get_physics_frames()
	if now % 30 == 0:
		_drop_old(ticks, now, memory)
		_drop_old(_ahead, now, 1.0)
	if not is_running(player):
		return
	var heading: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	var origin: Vector3 = player.global_position
	var horde: HordeSim = HordeSim.find(player)
	if horde != null:
		var agents: HordeAgents = horde.agents
		for index in horde.query_circle(origin, reach + _LOOK_AHEAD):
			if _is_passed(agents.serials[index], agents.positions[index] - origin, 0.0, heading, now):
				fresh.append(index)
	for enemy in Hits.get_big_enemies(player):
		if _is_passed(-enemy.get_instance_id(), enemy.global_position - origin, enemy.radius, heading, now):
			fresh_bosses.append(enemy)


static func is_running(player: PlayerController) -> bool:
	return player.get_move_direction().length() > 0.1 and player.get_horizontal_speed() > _RUNNING_SPEED


func _is_passed(key: int, offset: Vector3, radius: float, heading: Vector3, now: int) -> bool:
	if absf(offset.y) > _MAX_HEIGHT_GAP:
		return false
	offset.y = 0.0
	if offset.dot(heading) > 0.0:
		_ahead[key] = now
		return false
	if not _ahead.has(key) or offset.length() > reach + radius:
		return false
	_ahead.erase(key)
	if ticks.has(key) and now - int(ticks[key]) < again_after * Engine.physics_ticks_per_second:
		return false
	ticks[key] = now
	return true


func _drop_old(list: Dictionary, now: int, seconds: float) -> void:
	for key: int in list.keys():
		if now - int(list[key]) > seconds * Engine.physics_ticks_per_second:
			list.erase(key)
