class_name SealLight
extends Node3D
## The light that leaves a fallen boss: a column where it stood, and a spark
## that flies to the way down and shows the player where to go. Without an
## ExitSeal in the level it rises and is gone.
##
##   SealLight.release(level, place)

const _SHADER: Shader = preload("res://shaders/seal_light.gdshader")
const _GOLD: Color = Color("ffd27a")
const _FLIGHT: float = 1.9
const _HEIGHT: float = 9.0
## Smaller lights that follow the first one, this many seconds apart.
const _TAIL: int = 7
const _LAG: float = 0.045

var _from: Vector3
var _to: Vector3
var _age: float = 0.0
var _lights: Array[MeshInstance3D] = []
var _finds_seal: bool = false


static func release(level: Node, place: Vector3) -> void:
	_column(level, place, 1.5, 16.0, 1.3)
	var light: SealLight = SealLight.new()
	light._from = place + Vector3.UP * 2.0
	light._to = place + Vector3.UP * 26.0
	var seal: Node3D = level.get_node_or_null("ExitSeal") as Node3D
	if seal != null:
		light._to = seal.global_position + Vector3.UP * 0.3
		light._finds_seal = true
	level.add_child(light)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _TAIL:
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.42 * (1.0 - float(n) / _TAIL)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		var light: MeshInstance3D = MeshInstance3D.new()
		light.mesh = ball
		light.material_override = _get_material()
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(light)
		_lights.append(light)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	for n in _TAIL:
		_lights[n].global_position = _get_place(clampf((_age - n * _LAG) / _FLIGHT, 0.0, 1.0))
	if _age < _FLIGHT:
		return
	if _finds_seal:
		_column(get_parent(), _to, 2.2, 22.0, 2.4)
		BlastRing.spawn(get_parent(), _to, 6.0, _GOLD)
		Sfx.play(&"great_bell", -4.0)
	queue_free()


## Up first, and then down onto the seal.
func _get_place(share: float) -> Vector3:
	var eased: float = share * share * (3.0 - 2.0 * share)
	return _from.lerp(_to, eased) + Vector3.UP * sin(share * PI) * _HEIGHT


## A column of light that is there at once, and thins out.
static func _column(level: Node, place: Vector3, radius: float, height: float, seconds: float) -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 24
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var column: MeshInstance3D = MeshInstance3D.new()
	column.mesh = tube
	var light: ShaderMaterial = ShaderMaterial.new()
	light.shader = _SHADER
	column.material_override = light
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	column.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(column)
	column.global_position = place + Vector3.UP * height * 0.5
	var tween: Tween = column.create_tween()
	tween.tween_property(column, "scale", Vector3(0.02, 1.0, 0.02), seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(column.queue_free)


static func _get_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _GOLD
	return material
