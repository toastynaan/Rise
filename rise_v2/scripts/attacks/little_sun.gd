class_name LittleSun
extends Node3D
## A slow sun that rolls through the crowd and burns all it touches. It
## bends toward the thickest group, and bursts at the end of its way or at a
## wall. With `nova_hit` it stops in the middle of that group instead,
## swells for two seconds and goes nova.
##
## Made in code by the Fireball ability: set the values, add it to the
## level, then call roll().

const _SPEED: float = 5.0
const _TURN: float = 1.1
const _RANGE: float = 15.0
const _AGAIN: float = 0.4
const _SWELL_TIME: float = 2.0
const _SWELL_SCALE: float = 2.3
const _GROUP_RADIUS: float = 3.5
const _PATCH_GAP: float = 1.6
const _AIM_BEAT: float = 0.4

var size: float = 0.95
var touch_hit: HitInfo
var burst_hit: HitInfo
var burst_radius: float = 2.8
var nova_hit: HitInfo
var nova_radius: float = 7.0
## Given: it leaves burning ground for this many seconds.
var ground_hit: HitInfo
var ground_time: float = 2.5
## Called with its place when it bursts or goes nova.
var on_end: Callable

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _patch_left: float = 0.0
var _aim_wait: float = 0.0
var _target: Vector3 = Targeting.NONE
var _swelling: float = -1.0
var _touched: CutOnce = CutOnce.new()
var _ball: MeshInstance3D
var _crown: MeshInstance3D
var _horde: HordeSim


func roll(direction: Vector3) -> void:
	_direction = direction
	_horde = HordeSim.find(self)
	_touched.again_after = _AGAIN
	_ball = FireLook.make_visual(FireLook.sphere(), FireLook.ball(2.6))
	_ball.scale = Vector3.ONE * size
	add_child(_ball)
	_crown = FireLook.make_visual(FireLook.tube(), FireLook.wall(9.0, 2.5))
	add_child(_crown)
	_settle(1.0)
	reset_physics_interpolation()


func is_swelling() -> bool:
	return _swelling >= 0.0


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	if _swelling >= 0.0:
		_swell(delta)
		return
	_steer(delta)
	var from: Vector3 = global_position
	var to: Vector3 = from + _direction * _SPEED * delta
	if not _horde.nav.is_walkable_at(to):
		_end()
		return
	global_position = Vector3(to.x, lerpf(from.y, _horde.nav.height_at(to) + size, minf(delta * 8.0, 1.0)), to.z)
	_travelled += _SPEED * delta
	_ball.rotate(_direction.cross(Vector3.DOWN).normalized(), _SPEED / size * delta)
	_touched.strip(self, from, to, size + 0.55, touch_hit, _direction)
	_patch_left -= _SPEED * delta
	if ground_hit != null and _patch_left <= 0.0:
		_patch_left = _PATCH_GAP
		FirePatches.light(self, global_position, size * 1.2, ground_time, ground_hit)
	var is_there: bool = nova_hit != null and _target.is_finite() and Hits.distance_to_line(_target, from, to) < 0.8
	if _travelled >= _RANGE or is_there:
		_end()


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position, 6.0)


## Bends toward the thickest group ahead.
func _steer(delta: float) -> void:
	_aim_wait -= delta
	if _aim_wait <= 0.0:
		_aim_wait = _AIM_BEAT
		_target = Targeting.densest(self, global_position + _direction * 3.0, 7.0, _GROUP_RADIUS)
	if not _target.is_finite():
		return
	var way: Vector3 = _target - global_position
	way.y = 0.0
	if way.length() > 0.5:
		var turn: float = clampf(_direction.signed_angle_to(way.normalized(), Vector3.UP), -_TURN * delta, _TURN * delta)
		_direction = _direction.rotated(Vector3.UP, turn)


func _end() -> void:
	if nova_hit != null:
		_swelling = 0.0
		Sfx.play(&"well", -4.0)
		return
	Hits.circle(self, global_position, burst_radius, burst_hit)
	FireFx.burst(self, global_position, burst_radius * 1.1)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"blast", -4.0)
	_leave()


## It hangs still, draws the crowd a little closer and grows.
func _swell(delta: float) -> void:
	_swelling += delta
	var share: float = clampf(_swelling / _SWELL_TIME, 0.0, 1.0)
	var scaled: float = lerpf(1.0, _SWELL_SCALE, share * share)
	_settle(scaled)
	global_position.y = lerpf(global_position.y, _horde.nav.height_at(global_position) + size * scaled, minf(delta * 5.0, 1.0))
	_touched.strip(self, global_position, global_position, size * scaled + 0.5, touch_hit, Vector3.ZERO)
	_horde.pull_circle(global_position, nova_radius * 0.8, 1.6 * share)
	if share >= 1.0:
		_go_nova()


func _go_nova() -> void:
	var ring: FireRing = FireRing.new()
	ring.hit = nova_hit
	ring.reach = nova_radius
	ring.release(self, Vector3(global_position.x, _horde.nav.height_at(global_position), global_position.z))
	FireFx.burst(self, global_position, nova_radius * 0.75)
	FireFx.pillar(self, ring.global_position, 1.8, 8.0, 0.7)
	Destruction.blast(get_tree(), global_position, nova_radius, 20.0)
	GameEvents.camera_shake_requested.emit(0.55)
	Sfx.play(&"blast")
	_leave()


func _leave() -> void:
	if on_end.is_valid():
		on_end.call(global_position)
	queue_free()


func _settle(scaled: float) -> void:
	_ball.scale = Vector3.ONE * size * scaled
	_crown.scale = Vector3(size * 1.12, size * 2.4, size * 1.12) * scaled
	_crown.position.y = size * scaled * 0.35
