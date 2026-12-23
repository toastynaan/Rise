class_name WalkingBolt
extends Node3D
## A bolt that stays lit and walks through the crowd, from one enemy to the
## next. Made by Lightning Bolt from Legendary: create it, set the values,
## add it to the level.

const _SPEED: float = 6.5
const _SEARCH: float = 11.0
const _AGAIN_AFTER: float = 0.6
const _REDRAW: float = 0.09
const _SKY: float = 15.0

var time_left: float = 3.0
var radius: float = 1.0
var hit: HitInfo

var _struck: CutOnce = CutOnce.new()
var _visited: Dictionary = {}
var _goal: Foe
var _draw_wait: float = 0.0
var _burn_from: Vector3 = Vector3.INF
var _sky: Vector3
var _light: OmniLight3D


func _ready() -> void:
	_struck.again_after = _AGAIN_AFTER
	_sky = global_position + Vector3.UP * _SKY
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.88, 0.5)
	_light.light_energy = 1.0
	_light.omni_range = 5.0
	_light.position.y = 1.5
	add_child(_light)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	var from: Vector3 = global_position
	_walk(delta)
	_struck.strip(self, from, global_position, radius, hit, Vector3.ZERO)
	_draw_wait -= delta
	if _draw_wait <= 0.0:
		_draw_wait = _REDRAW
		_sky = _sky.lerp(global_position + Vector3.UP * _SKY, 0.3)
		LightningBolts.draw(self, _sky, global_position, 0.5, _REDRAW * 2.2, 0.6)
		LightningFx.sparks(self, global_position + Vector3.UP * 0.2)
	if _burn_from.distance_to(global_position) > 0.8:
		_burn_from = global_position
		FloorCharges.of(self).burn(global_position, 0.9)


func _walk(delta: float) -> void:
	if _goal == null or not _goal.is_alive() or _visited.has(_goal.get_key()):
		_goal = LightningTargets.nearest(self, global_position, _SEARCH, _visited)
		if _goal == null:
			_visited.clear()
			return
	var offset: Vector3 = _goal.get_position() - global_position
	if offset.length() < 0.5:
		_visited[_goal.get_key()] = true
	var step: Vector3 = global_position + offset.limit_length(_SPEED * delta)
	var horde: HordeSim = HordeSim.find(self)
	if horde.nav.is_walkable_at(step):
		global_position = step
	else:
		_visited[_goal.get_key()] = true
