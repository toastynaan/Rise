class_name FlyingSword
extends Node3D
## A phantom sword that flies in a straight line and cuts what it crosses,
## each enemy once.
##
## Made in code with FlyingSword.launch(). It frees itself at the end of
## its flight, at a wall, or after `max_hits` enemies.

const _SPEED: float = 26.0
const _FADE_TIME: float = 0.15

var max_hits: int = 1000
## Called with the place where it ended, if set.
var ended: Callable

var _direction: Vector3 = Vector3.FORWARD
var _distance_left: float = 0.0
var _half_width: float = 0.6
var _hit: HitInfo
var _cuts: CutOnce = CutOnce.new()
var _hits_done: int = 0
var _sword: MeshInstance3D


static func launch(level: Node, from: Vector3, direction: Vector3, distance: float, half_width: float, hit: HitInfo) -> FlyingSword:
	var sword: FlyingSword = FlyingSword.new()
	sword._direction = direction
	sword._distance_left = distance
	sword._half_width = half_width
	sword._hit = hit
	level.add_child(sword)
	sword.look_at_from_position(from, from + direction, Vector3.UP)
	sword.reset_physics_interpolation()
	return sword


func _ready() -> void:
	add_to_group(PortalShots.SHOTS)
	_sword = SwordMesh.make_phantom()
	_sword.scale = Vector3.ONE * 1.2
	add_child(_sword)
	var streak: MeshInstance3D = MeshInstance3D.new()
	streak.mesh = SlashFlash.get_line_mesh()
	streak.scale = Vector3(0.03, 0.03, 2.6)
	streak.position.z = 1.5
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_direction = direction
	_distance_left += more_range
	look_at_from_position(place, place + direction, Vector3.UP)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var step: float = minf(_SPEED * delta, _distance_left)
	var from: Vector3 = global_position
	global_position += _direction * step
	_distance_left -= step
	_hits_done += _cuts.strip(self, from, global_position, _half_width, _hit, _direction, max_hits - _hits_done)
	var horde: HordeSim = HordeSim.find(self)
	var is_at_wall: bool = horde != null and horde.is_running() and not horde.nav.is_walkable_at(global_position)
	if _distance_left <= 0.0 or _hits_done >= max_hits or is_at_wall:
		_end()


func _end() -> void:
	set_physics_process(false)
	if ended.is_valid():
		ended.call(global_position)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.05, 0.05, 1.0), _FADE_TIME)
	tween.tween_callback(queue_free)
