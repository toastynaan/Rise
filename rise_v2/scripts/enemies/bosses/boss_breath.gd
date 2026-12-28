class_name BossBreath
extends Node3D
## The fire that comes out of a boss's mouth. Visual only, see
## BossAttacks.breath(), which it reaches exactly as far as.
##
## BossBreath.start() makes it, stop() lets the last of it burn out. It starts
## at the mouth and runs down to the ground where the breath ends, so it stays
## low and out of the camera.

const _SHADER: Shader = preload("res://shaders/boss_breath.gdshader")
const _OUT_TIME: float = 0.3
const _END_TIME: float = 0.4
## How high the fire is at its far end, as a share of how wide it is.
const _FLAT: float = 0.2
## Outer layer, then the hot one inside: width, heat.
const _LAYERS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.6, 1.0)]

var _enemy: BigEnemy
var _mouth: Node3D
var _player: PlayerController
var _reach: float
var _materials: Array[ShaderMaterial] = []


static func start(enemy: BigEnemy, mouth: Node3D, reach: float, half_degrees: float, color: Color) -> BossBreath:
	var fire: BossBreath = BossBreath.new()
	fire._enemy = enemy
	fire._mouth = mouth
	fire._player = PlayerController.find(enemy)
	fire._reach = reach
	fire._build(tan(deg_to_rad(half_degrees)), color)
	Level.of(enemy).add_child(fire)
	fire._aim()
	fire.create_tween().tween_method(fire._paint.bind(&"reach"), 0.05, 1.12, _OUT_TIME)
	return fire


func stop() -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_paint.bind(&"gone"), 0.01, 1.2, _END_TIME)
	tween.tween_callback(queue_free)


func _process(_delta: float) -> void:
	# The boss can die in the middle of it.
	if not is_instance_valid(_mouth) or not is_instance_valid(_enemy):
		queue_free()
		return
	_aim()


func _aim() -> void:
	var yaw: float = _enemy.get_yaw()
	var target: Vector3 = _enemy.global_position + Vector3(-sin(yaw), 0.0, -cos(yaw)) * _reach + Vector3.UP * 0.4
	global_position = _mouth.global_position
	look_at(target)
	scale = Vector3.ONE * global_position.distance_to(target)
	_paint(_player.global_position + Vector3.UP, &"player")


func _paint(value: Variant, property: StringName) -> void:
	for material in _materials:
		material.set_shader_parameter(property, value)


## A tube one meter long, from the mouth along -Z. It is scaled to its length.
func _build(width: float, color: Color) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for layer in _LAYERS:
		var tube: CylinderMesh = CylinderMesh.new()
		# The top is the end with UV.y at 0.
		tube.top_radius = width * 0.07 * layer.x
		tube.bottom_radius = width * layer.x
		tube.height = 1.0
		tube.radial_segments = 22
		tube.rings = 16
		tube.cap_top = false
		tube.cap_bottom = false
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter("flame", color)
		material.set_shader_parameter("heat", layer.y)
		material.set_shader_parameter("seed", randf() * 20.0)
		_materials.append(material)
		var skin: MeshInstance3D = MeshInstance3D.new()
		skin.mesh = tube
		skin.material_override = material
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Lies down with its wide end forward, and is flat rather than round.
		skin.basis = Basis.from_scale(Vector3(1.0, _FLAT, 1.0)) * Basis(Vector3.RIGHT, PI * 0.5)
		skin.position = Vector3.FORWARD * 0.5
		add_child(skin)
