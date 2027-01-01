class_name ShortLeash
extends Node
## Short Leash (Soul Drain with Borrowed Strength). Each heavy blow pulls
## every threaded enemy one step closer, up to three steps each. A heavy enemy
## or boss stays put, and the player is drawn one step to the nearest such one
## instead. Made by soul_drain.gd, which tells whom the threads hold.

const _PULL_SPEED: float = 9.0
const _STEP: float = 1.3
const _STEP_TICKS: int = 7
## Nobody is pulled closer than this, nor the player.
const _CLOSEST: float = 1.7

var player: PlayerController
var most: int = 3
## Asked for the foes that threads hold now.
var get_foes: Callable
## Counted for tests.
var pulled_count: int = 0

## Steps each enemy has been pulled, by key.
var _steps: Dictionary = {}
var _draw_left: int = 0
var _draw_way: Vector3 = Vector3.ZERO


func _ready() -> void:
	KiRules.find(self).heavy_landed.connect(_on_heavy)


func _physics_process(_delta: float) -> void:
	if _draw_left > 0:
		_draw_left -= 1
		player.move_and_collide(_draw_way * _STEP / _STEP_TICKS)


func _on_heavy(_blow: HeavyBlow) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var held: Dictionary = {}
	var anchor: Foe = null
	var nearest: float = INF
	for foe: Foe in get_foes.call():
		if not foe.is_alive():
			continue
		var steps: int = int(_steps.get(foe.get_key(), 0))
		held[foe.get_key()] = steps
		var offset: Vector3 = RiftSpots.flat(player.global_position - foe.get_position())
		var edge: float = foe.get_boss().radius if foe.get_boss() != null else 0.0
		if steps >= most or offset.length() <= _CLOSEST + edge:
			continue
		var index: int = foe.get_index()
		if index == -1 or horde.is_agent_heavy(index):
			if offset.length() < nearest:
				nearest = offset.length()
				anchor = foe
			continue
		held[foe.get_key()] = steps + 1
		pulled_count += 1
		horde.agents.knock_x[index] = offset.normalized().x * _PULL_SPEED
		horde.agents.knock_z[index] = offset.normalized().z * _PULL_SPEED
		SoulThreads.of(self).flash(player.global_position + Vector3.UP, foe.get_position() + Vector3.UP)
	if anchor != null and player.get_move_direction().dot(_way_to(anchor)) > -0.3:
		held[anchor.get_key()] = int(held[anchor.get_key()]) + 1
		_draw_way = _way_to(anchor)
		_draw_left = _STEP_TICKS
	_steps = held


func _way_to(foe: Foe) -> Vector3:
	return RiftSpots.flat(foe.get_position() - player.global_position).normalized()
