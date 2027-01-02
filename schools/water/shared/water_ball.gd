class_name WaterBall
extends Node3D
## A ball of water, with ribbons that run around it when it is a big one. Visual only.
##
##   add_child(WaterBall.make(0.3))         a small one
##   add_child(WaterBall.make(0.6, 2))      with two ribbons around it

const _SHADER: Shader = preload("res://schools/water/shared/ball.gdshader")
## How each ribbon is tilted, and how fast the tilt turns, in radians a second.
const _TILTS: Array[Vector3] = [Vector3(0.5, 0.0, 0.35), Vector3(-0.6, 1.2, -0.5), Vector3(1.3, 0.4, 0.2)]
const _TURN: float = 1.7

static var _sphere: SphereMesh
static var _paint: ShaderMaterial

var _ribbons: Array[WaterSwirl] = []


static func make(radius: float, ribbons: int = 0) -> WaterBall:
	var ball: WaterBall = WaterBall.new()
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = _get_sphere()
	body.material_override = _paint
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.scale = Vector3.ONE * radius
	body.set_instance_shader_parameter(&"seed", randf())
	ball.add_child(body)
	for n in mini(ribbons, _TILTS.size()):
		var ribbon: WaterSwirl = WaterSwirl.make(radius * (1.45 + 0.28 * n), radius * 0.8, 1.5 if n % 2 == 0 else -1.2)
		ribbon.set_ribbons(2)
		ribbon.rotation = _TILTS[n]
		ball.add_child(ribbon)
		ball._ribbons.append(ribbon)
	return ball


func _process(delta: float) -> void:
	for ribbon in _ribbons:
		ribbon.rotate_y(_TURN * delta)


static func _get_sphere() -> SphereMesh:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 24
		_sphere.rings = 14
		_paint = ShaderMaterial.new()
		_paint.shader = _SHADER
	return _sphere
