class_name KindledFire
extends Node3D
## The fire and the smoke on the head of the Kindled. They stand up while he
## stands, stream behind him when he runs, and go up when he falls. Visual only.
##
## A child of RisenBody, named "Fire". Its two bands are painted by head_fire
## and head_smoke in shaders/kindled/. KindledLook says how strong the fire is and
## what colour it has.
##
## The bands hang on the skeleton and not here. Whatever reads the place of the head
## in `_process` gets that of the last picture, and the fire would trail behind him.
##
## The portrait has one too, without a RisenBody: it sets `skeleton` by itself.

## The same as SPINE in head_strip.gdshaderinc.
const _POINTS: int = 8
const _ROWS: int = 18
const _FIRE_SHADER: Shader = preload("res://shaders/kindled/head_fire.gdshader")
const _SMOKE_SHADER: Shader = preload("res://shaders/kindled/head_smoke.gdshader")
## From the head bone to where the fire starts, in the directions of the bone.
const _ROOT: Vector3 = Vector3(0.0, 0.0, -0.01)
## Height and half the width in meters, for the weakest fire and the strongest.
const _FIRE_TALL: Vector2 = Vector2(0.72, 0.98)
const _FIRE_WIDE: Vector2 = Vector2(0.28, 0.38)
const _SMOKE_TALL: Vector2 = Vector2(0.88, 1.18)
const _SMOKE_WIDE: Vector2 = Vector2(0.56, 0.70)
## How far the fire leans back for each m/s, and the least it still goes up.
const _LEAN: float = 0.085
const _MOST_LEAN: float = 1.5
const _LEAST_RISE: float = 0.45
## How fast the foot and the tip of the fire follow a turn.
const _FOOT_FOLLOWS: float = 26.0
const _TIP_FOLLOWS: float = 7.0
## At this speed in m/s the fire is as thin as it gets, and most smoke is gone.
const _FULL_SPEED: float = 16.0
const _JUMP_CUT: float = 2.5
const _LIGHT_REACH: float = 3.2

static var _band: ArrayMesh

var skeleton: Skeleton3D
## 0 is out, 1 is a full fire. A moment above 1 is a flare.
var strength: float = 1.0
## From 0 to 1: how powerful he is. The fire grows with it.
var power: float = 0.0
## How bright its light is. 0 where no light is wanted.
var light_energy: float = 0.55
## Meters from the camera within which it fades. The portrait's camera is close.
var clears_at: float = 2.0

var _tone: FlameTone
var _bone: int = -1
## Sits in the head and carries both bands and the light.
var _mount: Node3D = Node3D.new()
var _fire: MeshInstance3D
var _smoke: MeshInstance3D
var _light: OmniLight3D
var _ways: PackedVector3Array = PackedVector3Array()
var _last_root: Vector3 = Vector3.INF
var _speed: Vector3 = Vector3.ZERO
var _time: float = randf() * 50.0


func _ready() -> void:
	if skeleton == null:
		skeleton = (get_parent() as RisenBody).skeleton
	_bone = skeleton.find_bone("head")
	# The skeleton moves smoothly by itself, and the bones in every picture.
	_mount.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mount.name = "FireMount"
	skeleton.add_child(_mount)
	_ways.resize(_POINTS)
	_ways.fill(Vector3.UP)
	_smoke = _make_band(_SMOKE_SHADER, -1)
	_fire = _make_band(_FIRE_SHADER, 1)
	_light = OmniLight3D.new()
	_light.omni_range = _LIGHT_REACH
	_light.omni_attenuation = 1.4
	_light.light_specular = 0.0
	_mount.add_child(_light)
	skeleton.skeleton_updated.connect(_follow)
	_follow()
	paint(_tone if _tone != null else FlameTone.fire())


## Can be called before it is ready.
func paint(tone: FlameTone) -> void:
	_tone = tone
	if _fire == null:
		return
	tone.give(_fire.material_override)
	tone.give(_smoke.material_override)
	_light.light_color = tone.warm.lerp(tone.hot, 0.5)


func _process(delta: float) -> void:
	_time += delta
	_mount.visible = strength > 0.01
	if delta <= 0.0 or not _mount.is_visible_in_tree():
		return
	_measure_speed(delta)
	_bend(minf(delta, 0.05))
	_lay_both()
	var flicker: float = 0.86 + 0.14 * sin(_time * 13.0) * sin(_time * 7.3 + 1.0)
	_light.light_energy = light_energy * minf(strength, 1.6) * lerpf(0.7, 1.3, power) * flicker


func _get_root() -> Vector3:
	return skeleton.get_global_transform_interpolated() * _mount.position


func _measure_speed(delta: float) -> void:
	var root: Vector3 = _get_root()
	if not _last_root.is_finite() or root.distance_to(_last_root) > _JUMP_CUT:
		_last_root = root
	_speed = _speed.lerp((root - _last_root) / delta, 1.0 - exp(-14.0 * delta))
	_last_root = root


## Every piece of the band has a direction. The foot turns into the wind at once
## and the tip later, which gives a whip its swing.
func _bend(delta: float) -> void:
	var lean: Vector3 = (-_speed * _LEAN).limit_length(_MOST_LEAN)
	var wind: Vector3 = Vector3(lean.x, maxf(1.0 + lean.y, _LEAST_RISE), lean.z)
	for n in _POINTS:
		var share: float = float(n) / (_POINTS - 1)
		var sway: Vector3 = Vector3(sin(_time * 2.9 - share * 3.4), 0.0, cos(_time * 2.3 - share * 2.9)) * 0.16 * share
		var goal: Vector3 = (wind * lerpf(0.55, 1.0, share) + Vector3.UP * lerpf(0.45, 0.0, share) + sway).normalized()
		_ways[n] = _ways[n].lerp(goal, 1.0 - exp(-lerpf(_FOOT_FOLLOWS, _TIP_FOLLOWS, share) * delta)).normalized()


## The skeleton has moved.
func _follow() -> void:
	_mount.position = skeleton.get_bone_global_pose(_bone) * _ROOT


func _lay_both() -> void:
	var haste: float = clampf(_speed.length() / _FULL_SPEED, 0.0, 1.0)
	var burst: float = maxf(strength - 1.0, 0.0)
	var alive: float = minf(strength, 1.0)
	var fire_tall: float = lerpf(_FIRE_TALL.x, _FIRE_TALL.y, power) * (1.0 + burst * 0.35 + haste * 0.15) * lerpf(0.35, 1.0, alive)
	var fire_wide: float = lerpf(_FIRE_WIDE.x, _FIRE_WIDE.y, power) * (1.0 + burst * 0.18 - haste * 0.22)
	_lay(_fire, fire_tall, fire_wide, alive)
	_lay(_smoke, lerpf(_SMOKE_TALL.x, _SMOKE_TALL.y, power) * (1.0 + haste * 0.1), lerpf(_SMOKE_WIDE.x, _SMOKE_WIDE.y, power) * (1.0 - haste * 0.3), alive * (1.0 - haste * 0.45))
	_light.position = Vector3.UP * 0.32


func _lay(band: MeshInstance3D, tall: float, wide: float, alive: float) -> void:
	var points: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
	for n in range(1, _POINTS):
		points.append(points[n - 1] + _ways[n] * tall / (_POINTS - 1))
	var material: ShaderMaterial = band.material_override
	material.set_shader_parameter("spine", points)
	material.set_shader_parameter("tall", tall)
	material.set_shader_parameter("wide", wide)
	material.set_shader_parameter("strength", alive)


func _make_band(shader: Shader, order: int) -> MeshInstance3D:
	var band: MeshInstance3D = MeshInstance3D.new()
	band.mesh = _get_band()
	var material: ShaderMaterial = FlameMeshes.make_paint(shader)
	material.render_priority = order
	material.set_shader_parameter("clears_at", clears_at)
	band.material_override = material
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader puts it in its place, so Godot does not know where it is.
	band.extra_cull_margin = 16384.0
	_mount.add_child(band)
	return band


## A flat strip of quads. UV.x goes across and UV.y from the foot to the tip.
static func _get_band() -> ArrayMesh:
	if _band != null:
		return _band
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in _ROWS + 1:
		for column in 2:
			tool.set_uv(Vector2(column, float(row) / _ROWS))
			tool.add_vertex(Vector3(column * 2.0 - 1.0, float(row) / _ROWS, 0.0))
	for row in _ROWS:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(row * 2 + corner)
	_band = tool.commit()
	return _band
