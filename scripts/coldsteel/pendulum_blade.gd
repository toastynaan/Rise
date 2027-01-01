class_name PendulumBlade
extends Node3D
## The blade of Pendulum. It hangs from the dark above, swings through once,
## waits high on the other side and swings back.
##
## Made in code by pendulum.gd: set the values, then add it to the level. It
## frees itself.

const _REACH: float = 9.0
const _PASS_TIME: float = 0.6
## Between two passes. Longer than the veins of Cold Steel need.
const _REST_TIME: float = 2.0
const _APPEAR_TIME: float = 0.45
const _FADE_TIME: float = 0.35
const _REST_ANGLE: float = 1.15
const _WIDTH: float = 2.6
const _LINE_HEIGHT: float = 1.1
const _FLOOR_GAP: float = 0.25

var ability: Ability
var hit: HitInfo
var middle: Vector3
## The way the first swing goes. Flat, length 1.
var side: Vector3
var half_length: float = 5.0
var half_width: float = 0.9
var swings: int = 3

var _time: float = 0.0
var _way: float = 1.0
var _swings_done: int = 0
var _at: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _pivot: Node3D
var _is_passing: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = middle + Vector3.UP * (_REACH + _FLOOR_GAP)
	look_at(global_position + side.cross(Vector3.UP))
	_build()
	_time = -_APPEAR_TIME
	_at = -half_length
	_mark_floor(_APPEAR_TIME + _PASS_TIME)
	Sfx.play(&"well", -10.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if _swings_done >= swings:
		_pivot.scale = Vector3.ONE * maxf(1.0 - _time / _FADE_TIME, 0.02)
		if _time >= _FADE_TIME:
			queue_free()
		return
	if _time < 0.0:
		if _swings_done == 0:
			_pivot.scale = Vector3.ONE * clampf(1.0 + _time / _APPEAR_TIME, 0.02, 1.0)
		_show_angle(-_REST_ANGLE)
		return
	if not _is_passing:
		_is_passing = true
		_cuts.forget()
		_at = -half_length
		Sfx.play(&"slash", -3.0)
	# Fast through the bottom, slow at the ends, as a weight swings.
	var share: float = minf(_time / _PASS_TIME, 1.0)
	var angle: float = -_REST_ANGLE * cos(share * PI)
	_show_angle(angle)
	_cut_to(clampf(tan(angle) * _REACH * 0.8, -half_length, half_length))
	if share >= 1.0:
		_end_pass()


## Cuts from where the edge was to where it is now.
func _cut_to(at: float) -> void:
	if at <= _at:
		return
	var way: Vector3 = side * _way
	_cuts.strip(self, middle + way * _at, middle + way * at, half_width, hit, way)
	if _at < 0.0 and at >= 0.0:
		DustClouds.puff(self, middle + Vector3.UP * 0.2, 0.8)
		GameEvents.camera_shake_requested.emit(0.12)
	_at = at


func _end_pass() -> void:
	var way: Vector3 = side * _way
	var up: Vector3 = Vector3.UP * _LINE_HEIGHT
	SearingEdgeRule.leave(self, middle - way * half_length + up, middle + way * half_length + up, hit)
	if is_instance_valid(ability):
		ability.player.offense.report_cut(way, ability)
	_swings_done += 1
	_is_passing = false
	_way = -_way
	_time = 0.0 if _swings_done >= swings else -_REST_TIME
	if _swings_done < swings:
		_mark_floor(_REST_TIME + _PASS_TIME)


## A low line of rime shows where it will pass again.
func _mark_floor(seconds: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var at: float = -half_length
	while at <= half_length:
		var place: Vector3 = middle + side * at
		if horde.nav.is_walkable_at(place):
			place.y = horde.nav.height_at(place)
			IceSpikes.raise(self, place, randf_range(0.12, 0.28), 0.3, seconds)
		at += 0.5


func _show_angle(angle: float) -> void:
	_pivot.rotation.z = angle * _way


## The node looks along the floor, across the swing, so the blade turns
## about its Z axis.
func _build() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var blade: MeshInstance3D = MeshInstance3D.new()
	blade.mesh = IceSwords.get_blade()
	blade.scale = Vector3(_WIDTH, _REACH * 0.62, 2.0)
	blade.rotation.z = PI
	blade.position.y = -_REACH * 0.38
	var chain: MeshInstance3D = MeshInstance3D.new()
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.09
	rod.bottom_radius = 0.14
	rod.height = _REACH * 0.42
	rod.radial_segments = 6
	chain.mesh = rod
	chain.position.y = -rod.height * 0.5
	var material: ShaderMaterial = FrostLook.ice_single(0.9)
	for part: MeshInstance3D in [blade, chain]:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pivot.add_child(part)
