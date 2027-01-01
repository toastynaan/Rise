class_name SwordFlock
extends Node3D
## Forty swords that rise behind the player and fly as one flock wherever
## the camera looks. Each enemy is cut at most twice a second.
##
## Made in code by ten_thousand_swords.gd: set the values below, then add it
## to the level. `ended` carries where each sword was at the end. It frees
## itself.

signal ended(places: Array[Transform3D])

const COUNT: int = 40
const RISE_TIME: float = 0.45
const _SPEED: float = 17.0
## Radians per second the flock can turn.
const _TURN: float = 7.5
const _HEIGHT: float = 1.15
const _CUT_AGAIN: float = 0.5
const _CUT_EVERY_TICKS: int = 3
## The last sword is this many ticks behind the first.
const _TAIL_TICKS: int = 24
const _SIZE: float = 1.05
const _STREAK: float = 1.5
const _FADE_TIME: float = 0.25
const _CHASE: float = 17.0
const _LIGHT_COLOR: Color = Color(1.0, 0.84, 0.55)

var player: PlayerController
## Makes a finished HitInfo for one cut.
var make_cut: Callable
var flight_time: float = 4.0
var aim_range: float = 24.0
var half_width: float = 1.6
## True if someone takes the swords over at the end, so they do not fade.
var is_handed_over: bool = false

var _age: float = 0.0
var _heading: Vector3 = Vector3.FORWARD
var _head: Vector3 = Vector3.ZERO
## Where the head was on each tick, newest first.
var _path: PackedVector3Array = PackedVector3Array()
var _places: Array[Transform3D] = []
var _cuts: CutOnce = CutOnce.new()
var _tick: int = 0
var _horde: HordeSim
var _cloud: SwordCloud
var _light: OmniLight3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_cuts.again_after = _CUT_AGAIN
	_cloud = SwordCloud.new()
	add_child(_cloud)
	_cloud.setup(COUNT)
	_heading = SkillAim.get_flat_direction(player)
	for n in COUNT:
		_places.append(_get_fan_place(n, 0.0))
	_light = OmniLight3D.new()
	_light.light_color = _LIGHT_COLOR
	_light.light_energy = 0.9
	_light.light_specular = 0.1
	_light.omni_range = 6.0
	add_child(_light)
	_light.global_position = player.global_position + Vector3.UP * 2.5


func is_flying() -> bool:
	return _age >= RISE_TIME and _age < RISE_TIME + flight_time


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < RISE_TIME:
		_heading = SkillAim.get_flat_direction(player)
		_head = player.global_position + Vector3.UP * _HEIGHT
		return
	if not is_flying():
		_finish()
		return
	if _path.is_empty():
		Sfx.play(&"judgement", -6.0)
	_steer(delta)
	_path.insert(0, _head)
	if _path.size() > _TAIL_TICKS + _CUT_EVERY_TICKS + 1:
		_path.resize(_TAIL_TICKS + _CUT_EVERY_TICKS + 1)
	_tick += 1
	if _tick % _CUT_EVERY_TICKS == 0:
		var hit: HitInfo = make_cut.call()
		_cut_at(0, hit)
		_cut_at(_TAIL_TICKS, hit)
		if _tick % (_CUT_EVERY_TICKS * 5) == 0:
			Sfx.play(&"slash", -9.0)


## Turns the head toward the point the camera looks at. It never slows
## down, so it circles a point it has reached.
func _steer(delta: float) -> void:
	var wish: Vector3 = SkillAim.get_ground_point(player, aim_range) - _head
	wish.y = 0.0
	if wish.length_squared() > 0.04:
		var turn: float = _heading.signed_angle_to(wish.normalized(), Vector3.UP)
		_heading = _heading.rotated(Vector3.UP, clampf(turn, -_TURN * delta, _TURN * delta))
	var next: Vector3 = _head + _heading * _SPEED * delta
	if not _horde.nav.is_walkable_at(next):
		# Slide along the wall, or turn back from a corner.
		var along_x: Vector3 = Vector3(next.x, _head.y, _head.z)
		var along_z: Vector3 = Vector3(_head.x, _head.y, next.z)
		if _horde.nav.is_walkable_at(along_x):
			next = along_x
		elif _horde.nav.is_walkable_at(along_z):
			next = along_z
		else:
			next = _head
			_heading = -_heading
	next.y = lerpf(_head.y, _horde.nav.height_at(next) + _HEIGHT, minf(10.0 * delta, 1.0))
	_head = next


## Cuts along the stretch the flock crossed `ago` ticks ago.
func _cut_at(ago: int, hit: HitInfo) -> void:
	if ago + _CUT_EVERY_TICKS >= _path.size():
		return
	var to: Vector3 = _path[ago]
	var from: Vector3 = _path[ago + _CUT_EVERY_TICKS]
	_cuts.strip(self, from, to, half_width, hit, (to - from).slide(Vector3.UP).normalized())


func _finish() -> void:
	set_physics_process(false)
	ended.emit(_places)
	if is_handed_over:
		queue_free()
		return
	set_process(false)
	var tween: Tween = create_tween()
	tween.tween_method(_fade, 1.0, 0.0, _FADE_TIME)
	tween.tween_callback(queue_free)


func _fade(size: float) -> void:
	_light.light_energy = 0.9 * size
	for n in COUNT:
		_cloud.set_sword(n, _places[n], _SIZE * size)


func _process(delta: float) -> void:
	if _path.is_empty():
		var share: float = clampf(_age / RISE_TIME, 0.0, 1.0)
		for n in COUNT:
			_places[n] = _get_fan_place(n, share)
			_cloud.set_sword(n, _places[n], _SIZE * share)
		return
	_light.global_position = _light.global_position.lerp(_head + Vector3.UP * 1.2, minf(12.0 * delta, 1.0))
	var follow: float = 1.0 - exp(-_CHASE * delta)
	for n in COUNT:
		var before: Vector3 = _places[n].origin
		var place: Vector3 = before.lerp(_get_flock_place(n), follow)
		var way: Vector3 = place - before
		var speed: float = way.length() / maxf(delta, 0.001)
		var turned: Basis = _places[n].basis
		if speed > 1.0:
			var up: Vector3 = Vector3.UP
			if absf(way.normalized().y) > 0.98:
				up = Vector3.RIGHT
			turned = turned.slerp(Basis.looking_at(way, up), minf(20.0 * delta, 1.0)).orthonormalized()
		_places[n] = Transform3D(turned, place)
		_cloud.set_sword(n, _places[n], _SIZE, _STREAK * clampf(speed / _SPEED, 0.0, 1.2))


## Sword `n` follows the head a little later than the one before it and
## winds around the path.
func _get_flock_place(n: int) -> Vector3:
	var ago: int = mini(n * _TAIL_TICKS / COUNT, _path.size() - 1)
	var angle: float = n * 2.4 + _age * (2.2 + 0.6 * fmod(n * 0.37, 1.0))
	var width: float = half_width * (0.25 + 0.75 * fmod(n * 0.618, 1.0))
	var side: Vector3 = _heading.cross(Vector3.UP)
	return _path[ago] + side * cos(angle) * width + Vector3.UP * sin(angle) * 0.6


## The swords rise as a fan behind the player's back, points outward.
func _get_fan_place(n: int, share: float) -> Transform3D:
	var row: int = n % 2
	var per_row: float = COUNT / 2.0
	var angle: float = lerpf(-1.45, 1.45, (n / 2 + 0.5 * row) / per_row)
	var side: Vector3 = _heading.cross(Vector3.UP)
	var outward: Vector3 = side * sin(angle) + Vector3.UP * cos(angle)
	var radius: float = (1.7 + 0.75 * row) * (0.4 + 0.6 * share)
	var place: Vector3 = player.global_position - _heading * (0.7 + 0.2 * row) + Vector3.UP * 1.1 + outward * radius
	return Transform3D(Basis.looking_at(outward, _heading), place)
