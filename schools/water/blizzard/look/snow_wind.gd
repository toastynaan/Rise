class_name SnowWind
extends Node3D
## Wind with snow in it that blows along the ground: broad banners, long thin streaks
## and small flakes. Nothing falls. Visual only.
##
##   var wind: SnowWind = SnowWind.new(SnowWind.Size.STORM)
##   add_child(wind)
##   wind.turn_to(way)
##   wind.blow(3.5, 1.0, false)     radius, strength, does it turn in a circle
##   wind.die_down()

enum Size { STORM, WIDE }

const _SHADER: Shader = preload("res://schools/water/blizzard/look/wind_streak.gdshader")
## By Size: how many banners, streaks and flakes.
const _BANNERS: Array[int] = [13, 16]
const _STREAKS: Array[int] = [46, 80]
const _FLAKES: Array[int] = [240, 620]
## Length, width and height of flight, in meters.
const _BANNER: Vector3 = Vector3(4.6, 0.62, 1.5)
const _STREAK: Vector3 = Vector3(3.4, 0.085, 2.3)
const _FLAKE: Vector3 = Vector3(0.24, 0.075, 2.8)
const _BENDS: int = 14
const _DIES_DOWN: float = 0.6

static var _paint: ShaderMaterial

var _batches: Array[MultiMeshInstance3D] = []
var _strength: float = 0.0


func _init(size: Size = Size.STORM, is_red: bool = false) -> void:
	_add_batch(_BANNERS[size], _BANNER, _BENDS, is_red)
	_add_batch(_STREAKS[size], _STREAK, _BENDS, is_red)
	_add_batch(_FLAKES[size], _FLAKE, 2, is_red)


func turn_to(way: Vector3) -> void:
	basis = Basis.looking_at(way, Vector3.UP)


func blow(radius: float, strength: float, is_closed: bool) -> void:
	_strength = strength
	for batch in _batches:
		batch.set_instance_shader_parameter(&"radius", radius)
		batch.set_instance_shader_parameter(&"is_closed", float(is_closed))
		batch.set_instance_shader_parameter(&"strength", strength)


## It stays behind in the level until the last flake is gone.
func die_down() -> void:
	reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(_set_strength, _strength, 0.0, _DIES_DOWN)
	tween.tween_callback(queue_free)


func _set_strength(strength: float) -> void:
	for batch in _batches:
		batch.set_instance_shader_parameter(&"strength", strength)


func _add_batch(count: int, measure: Vector3, bends: int, is_red: bool) -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _SHADER
	# The shader only reads its UVs.
	var strip: PlaneMesh = PlaneMesh.new()
	strip.subdivide_width = bends - 1
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = strip
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-30.0, -3.0, -30.0), Vector3(60.0, 12.0, 60.0))
	for n in count:
		many.set_instance_transform(n, Transform3D.IDENTITY)
		many.set_instance_custom_data(n, Color(randf(), randf(), randf(), randf()))
	var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	batch.multimesh = many
	batch.material_override = _paint
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.set_instance_shader_parameter(&"measure", measure)
	batch.set_instance_shader_parameter(&"is_red", float(is_red))
	batch.set_instance_shader_parameter(&"strength", 0.0)
	add_child(batch)
	_batches.append(batch)
