class_name RollingPlanet
extends RollingBoulder
## A planet out of a broken orrery. It rolls like the boulders of the forest,
## but this is a world of islands: at the edge it falls into the night.

const _LOST_BELOW: float = -30.0

var color: Color = Color(0.42, 0.52, 0.86)

var _is_lost: bool = false
var _planet_look: ShaderMaterial


func _ready() -> void:
	super()
	_planet_look = AstralLook.get_marble(1.0).duplicate()
	_planet_look.set_shader_parameter("rock_color", color)
	_planet_look.set_shader_parameter("dark_color", color.darkened(0.55))
	_ball.material_override = _planet_look


## Sends it rolling away from `origin`.
func push_from(origin: Vector3, force: float) -> void:
	try_break(origin, 100.0, force)


func _start(push: Vector3) -> void:
	super(push)
	_material = _planet_look
	_rock_color = color
	_ball.material_override = _material


func _move(delta: float) -> void:
	if not _is_lost and not _horde.nav.is_water_at(global_position):
		super(delta)
		return
	_is_lost = true
	_rise -= 28.0 * delta
	global_position += (_velocity + Vector3.UP * _rise) * delta
	if global_position.y < _LOST_BELOW:
		_end()
		queue_free()


func _is_blocked(delta: float) -> bool:
	return not _is_lost and super(delta)


func _rest_in_river() -> void:
	pass
