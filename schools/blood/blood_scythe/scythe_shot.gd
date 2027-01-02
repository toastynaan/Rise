class_name ScytheShot
extends BoltShot
## One Blood Scythe in flight: a wide line of blood that cuts `pierce` enemies, each
## once, and finishes off those who are nearly dead. Then it breaks.
##
## Made in code by blood_scythe.gd: set the values of BoltShot and these, then call
## launch() and aim_at().

const _SHADER: Shader = preload("res://schools/blood/blood_scythe/look/scythe.gdshader")
## Its lower end stays this far above the ground, and it flies this high.
const _CLEAR: float = 0.15
const _HEIGHT: float = 0.95
const _TEAR_TIME: float = 0.16
const _HIT_DEPTH: float = 0.7
## On its way back it flies this much faster, and turns as it goes.
const _BACK_PACE: float = 1.15
const _SPIN: float = 17.0
const _LONGEST_BACK: float = 1.6
## Grim Harvest: how much each kill widens it, and how much longer it then flies.
const _GROWTH: float = 0.05
const _MOST_GROWTH: float = 1.7
const _MORE_RANGE: float = 1.2

var player: PlayerController
var half_width: float = 1.6
## How many enemies it cuts. One that comes back cuts as many again.
var pierce: int = 1
## Radians it is rolled to one side. 0 is level.
var roll: float = 0.0
var returns: bool = false
var grows: bool = false
var heal_each: float = 0.0

var _age: float = 0.0
var _turn: float = 0.0
var _back_time: float = 0.0
var _is_back: bool = false
var _first_width: float = 0.0
var _left: int = 1
var _farthest: float = 0.0
var _is_torn: bool = false
var _cuts: CutOnce = CutOnce.new()
## Along the scythe, from its middle to one end.
var _line: Vector3 = Vector3.RIGHT
## Which side of it is its front, as the camera sees it: 1 or -1.
var _front_sign: float = 1.0
var _visual: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()


func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_first_width = half_width
	_left = pierce
	_farthest = max_distance * 1.8
	super(origin, direction, hit)
	look_at_from_position(origin, origin + direction)
	_line = direction.cross(Vector3.UP).rotated(direction, roll)
	_front_sign = signf(_line.cross(_get_view()).dot(direction + Vector3.UP * 0.6))
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _is_torn:
		return
	_age += delta
	if _is_back:
		_fly_back(delta)
		return
	fly(delta)
	_travelled += speed * delta
	_reap()
	if _has_reached_wall() or _travelled >= max_distance or _left <= 0:
		if returns:
			_is_back = true
			_left = pierce
			_cuts.forget()
		else:
			_tear()


func _fly_back(delta: float) -> void:
	_back_time += delta
	_turn += _SPIN * delta
	var gap: Vector3 = player.global_position + Vector3.UP * 1.1 - global_position
	if gap.length() < 1.1 or _back_time > _LONGEST_BACK:
		_tear()
		return
	_place_before = global_position
	_direction = gap.slide(Vector3.UP).normalized()
	global_position += gap.normalized() * speed * _BACK_PACE * minf(0.35 + _back_time * 3.0, 1.0) * delta
	_reap()
	if _left <= 0:
		_tear()


## It hits along its whole width, each enemy once on every way.
func _reap() -> void:
	var side: Vector3 = _direction.cross(Vector3.UP) * half_width * 0.85
	var alive: int = _horde.get_count() if _horde != null else 0
	_left -= _cuts.strip(self, global_position - side, global_position + side, _HIT_DEPTH, _hit, _direction, _left)
	var killed: int = alive - _horde.get_count() if _horde != null else 0
	if killed <= 0:
		return
	if heal_each > 0.0:
		player.blood.heal(heal_each * killed)
		BloodFx.draw_in(self, global_position, player, 0.12)
	if grows:
		_left += killed
		half_width = minf(half_width + _first_width * _GROWTH * killed, _first_width * _MOST_GROWTH)
		max_distance = minf(max_distance + _MORE_RANGE * killed, _farthest)


func _process(_delta: float) -> void:
	var half: float = half_width * (0.55 + 0.45 * smoothstep(0.0, 0.09, _age))
	_visual.basis = global_basis.inverse() * _get_facing() * Basis(Vector3.UP, _turn) * Basis.from_scale(Vector3(half, 1.0, half))
	_visual.position.y = maxf(absf(sin(roll)) * half + _CLEAR - _HEIGHT, 0.0)
	_material.set_shader_parameter("size", half_width)
	_material.set_shader_parameter("age", _age)
	if _is_torn or randf() > 0.7:
		return
	var aside: Vector3 = _line * randf_range(-0.9, 0.9) * half_width
	BloodShed.of(self).strings.add(get_global_transform_interpolated().origin + aside - _direction * 0.3, get_velocity() * randf_range(0.2, 0.5) + Vector3.UP * randf_range(0.0, 2.0), randf_range(0.02, 0.045))


## Flat toward the camera along its whole length. So it stays a line with a small
## arc from everywhere, and never looks like an arch that stands on the grass.
func _get_facing() -> Basis:
	var front: Vector3 = _line.cross(_get_view()).normalized() * _front_sign
	return Basis(_line, _line.cross(front), -front)


func _get_view() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.DOWN
	return camera.global_position.direction_to(global_position)


func _tear() -> void:
	_is_torn = true
	var side: Vector3 = _line * half_width
	for share: float in [-0.7, -0.25, 0.25, 0.7]:
		BloodSplash.hit(self, global_position + side * share, _direction, 1.0)
	var tween: Tween = create_tween()
	tween.tween_method(func(torn: float) -> void: _material.set_shader_parameter("torn", torn), 0.0, 1.0, _TEAR_TIME)
	tween.tween_callback(queue_free)


func _add_visual() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_material.shader = _SHADER
	_material.render_priority = 2
	_material.set_shader_parameter("seed", randf() * 20.0)
	_visual = BloodLook.make_visual(plane, _material)
	_visual.scale = Vector3.ONE * 0.5
	add_child(_visual)
