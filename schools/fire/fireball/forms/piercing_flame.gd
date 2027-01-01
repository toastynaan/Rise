class_name PiercingFlame
extends FireShot
## A Piercing Flame in flight: a thin Fireball that flies through everything
## in its line and bursts at the end of it, or at a wall.
##
## Made in code by the Fireball ability, like FireShot. Set half_width too.

const _LENGTH: float = 3.2
const _THIN: float = 0.6

## Everything this close to its line is burned.
var half_width: float = 0.7

var _pierced: CutOnce = CutOnce.new()
var _has_burst: bool = false


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	super(delta)
	_pierced.strip(self, from, global_position, half_width, _hit, _direction)
	if _travelled >= max_distance and not _has_burst:
		_burst()


func _burst() -> void:
	_has_burst = true
	super()


func _has_reached_enemy() -> bool:
	return false


func _add_visual() -> void:
	var side: Vector3 = _direction.cross(Vector3.UP).normalized()
	var core: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
	core.basis = Basis(side * visual_radius * _THIN, Vector3.UP * visual_radius * _THIN, -_direction * _LENGTH * 0.4)
	add_child(core)
	var tail: MeshInstance3D = FireLook.make_visual(FireLook.funnel(), FireLook.wall(5.0, 2.0))
	tail.basis = Basis(side * visual_radius * _THIN, -_direction * _LENGTH, Vector3.DOWN * visual_radius * _THIN)
	add_child(tail)
