class_name FlyingSlashLook
extends MeshInstance3D
## What one sees of a flying slash: a thin line with a small arc that flies at the
## enemy. It lies level or diagonal.
## Visual only. Every SlashWave has one.
##
##   var look: FlyingSlashLook = FlyingSlashLook.make(1.6, school, lean)
##   wave.add_child(look)       the wave points along -Z
##   look.widen(2.4)            it grows to this half width
##   look.let_go(speed)         the wave has ended: it flies on a little and closes
##
## The line itself is in flying_slash_shape.gdshaderinc.

const _SHADER: Shader = preload("res://schools/blade/severing_slash/look/flying_slash.gdshader")
const _SHADOW: Shader = preload("res://schools/blade/severing_slash/look/flying_slash_shadow.gdshader")
## A diagonal one is turned by this much, in radians. A level one leans only a hair,
## so that no two are quite alike.
const _LEAST_SLANT: float = 0.52
const _MOST_SLANT: float = 0.66
const _LEVEL_SLANT: float = 0.05
## Half of the height of a diagonal one, in meters. A very wide one leans less, or it
## would reach out of the picture.
const _MOST_TALL: float = 1.5
## Its lower end stays this far above the ground, in meters.
const _CLEAR: float = 0.15
const _DRAW_TIME: float = 0.09
const _CLOSE_TIME: float = 0.14
const _FLIES_ON: float = 0.05
## How much longer it gets while it closes.
const _STRETCH: float = 0.2
const _WIDEN_SPEED: float = 14.0
const _SPLINTERS: int = 7
const _STEPS: int = 40
const _STRIPS: int = 3
## The same as in the shader.
const _ARC: float = 0.2

static var _mesh: ArrayMesh
static var _shadow_paint: ShaderMaterial

var school: int = Schools.School.BLADE

## Half the length of the stroke.
var _half: float = 2.0
var _wanted: float = 2.0
var _slant: float = 0.0
## How high above the ground the wave flies.
var _height: float = 1.0
## 1 or -1: from which end it is drawn.
var _hand: float = 1.0
var _seed: float = randf() * 20.0
var _progress: float = 0.0
var _shadow: MeshInstance3D = MeshInstance3D.new()


## `lean` is 0 for a level one, and 1 or -1 for the two diagonals. `height` is how far
## above the ground the wave flies.
static func make(half_width: float, its_school: int, lean: float = 0.0, height: float = 1.0) -> FlyingSlashLook:
	var look: FlyingSlashLook = FlyingSlashLook.new()
	look.school = its_school
	if lean == 0.0:
		look._hand = [1.0, -1.0].pick_random()
		look._slant = randf_range(0.0, _LEVEL_SLANT)
	else:
		look._hand = signf(lean)
		look._slant = minf(randf_range(_LEAST_SLANT, _MOST_SLANT), atan(_MOST_TALL / half_width))
	look._height = height
	look._half = half_width / cos(look._slant)
	look._wanted = look._half
	look.rotation.z = look._slant * look._hand
	look._lift()
	look.material_override = BladePaint.make(_SHADER, its_school)
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look._add_shadow()
	look._show(0.0)
	return look


func _ready() -> void:
	create_tween().tween_method(_show, 0.0, 1.0, _DRAW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	if _half != _wanted:
		_half = move_toward(_half, _wanted, _WIDEN_SPEED * delta)
		_lift()
		_show(_progress)


func widen(half_width: float) -> void:
	_wanted = half_width / cos(_slant)


func let_go(speed: float) -> void:
	var way: Vector3 = -(get_parent() as Node3D).global_basis.z
	# It goes on from where it is seen, which is a little behind where it is.
	var seen: Transform3D = get_global_transform_interpolated()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	reparent(Level.of(self))
	global_transform = seen
	for n in _SPLINTERS:
		var s: float = randf_range(-0.7, 0.7)
		var place: Vector3 = global_transform * Vector3(s, 0.0, -_ARC * (1.0 - s * s))
		SteelShards.fly(self, place, (way + Vector3.UP * randf_range(-0.1, 0.25)) * randf_range(5.0, 14.0), randf_range(0.25, 0.6), school)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(_show, 1.0, 2.0, _CLOSE_TIME)
	tween.tween_property(self, "global_position", seen.origin + way * speed * _FLIES_ON, _CLOSE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(queue_free)


func _show(progress: float) -> void:
	_progress = progress
	var half: float = _half * (1.0 + _STRETCH * maxf(progress - 1.0, 0.0))
	scale = Vector3.ONE * half
	for part: MeshInstance3D in [self, _shadow]:
		part.set_instance_shader_parameter("slash_now", Vector4(progress, half, _seed, _hand))


## Its low end does not go into the ground.
func _lift() -> void:
	position.y = maxf(sin(_slant) * _half + _CLEAR - _height, 0.0)


func _add_shadow() -> void:
	if _shadow_paint == null:
		_shadow_paint = ShaderMaterial.new()
		_shadow_paint.shader = _SHADOW
	mesh = _get_mesh()
	_shadow.mesh = mesh
	_shadow.material_override = _shadow_paint
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(_shadow)
	# The shader moves the corners, so Godot cannot know how much room it takes.
	for part: MeshInstance3D in [self, _shadow]:
		part.custom_aabb = AABB(Vector3(-1.3, -0.4, -0.6), Vector3(2.6, 0.8, 1.6))


## Three flat strips. The last one is drawn on top: that is the slash.
static func _get_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip in _STRIPS:
		tool.set_uv2(Vector2(_STRIPS - 1 - strip, 0.0))
		for step in _STEPS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				tool.set_uv(Vector2(float(step + corner.x) / _STEPS, corner.y))
				tool.add_vertex(Vector3.ZERO)
	_mesh = tool.commit()
	return _mesh
