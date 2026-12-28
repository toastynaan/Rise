class_name RollingBoulder
extends StaticBody3D
## A loose boulder on a hill. A strong hit or a fast slide sets it rolling.
## It follows the slope, flattens the swarm, fells trees, breaks what stands
## in its way, and bursts at the end. In the river it stays as a stone to
## jump across on.
##
## Its origin is its foot. While it rolls nobody bumps into it, and it never
## hurts the player.

## It has stopped, after rolling over this many enemies.
signal stopped(crushed: int)

const RADIUS: float = 1.7
## The force that sets it rolling.
const BREAK_FORCE: float = 13.0
## A player who slides into it this fast sets it rolling too. Any slide is that
## fast, so nobody ever bounces off a boulder.
const SLIDE_SPEED: float = 7.0

const _GRAVITY: float = 28.0
## How strongly a slope pulls it, how fast it slows down, and its limits.
const _PULL: float = 19.0
const _DRAG: float = 1.3
const _LEAST_START: float = 13.0
const _FASTEST: float = 24.0
const _SLOWEST: float = 3.5
const _LONGEST: float = 16.0
## It bends toward a crowd ahead, by this many radians a second.
const _AIM: float = 1.8
const _AIM_REACH: float = 34.0
const _HALF_WIDTH: float = 3.0
const _SHARE: float = 1.2
const _WALL_FORCE: float = 30.0
const _KEEP_BREAK: float = 0.85
const _BURST_REACH: float = 5.0
const _BLOOD: Color = Color(0.36, 0.03, 0.05)
## Crushed enemies that turn it fully red.
const _REDDEST: float = 30.0
const _WORTH_SAYING: int = 10
const _TOUCH: float = 1.1
## It leaves this much faster than the player comes, and so rolls ahead.
const _SLIDE_PUSH: float = 1.35

var is_rolling: bool = false
var crushed: int = 0

var _velocity: Vector3 = Vector3.ZERO
var _rise: float = 0.0
var _age: float = 0.0
var _is_flying: bool = false
var _seen: Dictionary = {}
var _ball: MeshInstance3D
var _material: ShaderMaterial
var _rock_color: Color
var _horde: HordeSim
var _player: PlayerController


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = RADIUS * 0.95
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = RADIUS
	add_child(collider)
	_ball = MeshInstance3D.new()
	_ball.mesh = RockShapes.get_lump(0.45)
	_ball.material_override = ForestLook.get_cracked_rock()
	_ball.position.y = RADIUS
	_ball.basis = Basis(Vector3.UP, position.x).scaled(Vector3.ONE * RADIUS * 2.1)
	add_child(_ball)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if is_rolling or force < BREAK_FORCE or _get_middle().distance_to(origin) > radius + RADIUS:
		return false
	_start((_get_middle() - origin).slide(Vector3.UP).normalized() * maxf(force * 0.9, _LEAST_START))
	return true


func _physics_process(delta: float) -> void:
	if not is_rolling:
		_feel_slide(delta)
		return
	_age += delta
	var from: Vector3 = global_position
	_steer(delta)
	if _is_blocked(delta):
		return
	_move(delta)
	_turn(global_position - from)
	_flatten(from)
	if Engine.get_physics_frames() % 2 == 0:
		_break_things()
	if Engine.get_physics_frames() % 7 == 0 and not _is_flying:
		DustClouds.puff(self, global_position + Vector3.UP * 0.3, 0.9, Color(0.68, 0.58, 0.42))
	if _horde != null and _horde.nav.is_water_at(global_position) and global_position.y < RiverLine.SURFACE - RADIUS * 0.4:
		_rest_in_river()
	elif _age > _LONGEST or (_velocity.length() < _SLOWEST and not _is_flying):
		_burst()


func _start(push: Vector3) -> void:
	is_rolling = true
	collision_layer = 0
	_horde = HordeSim.find(self)
	if push == Vector3.ZERO:
		push = Vector3.FORWARD * _LEAST_START
	_velocity = push.limit_length(_FASTEST)
	# Its own copy, because it turns red.
	_material = ForestLook.get_cracked_rock().duplicate()
	_rock_color = _material.get_shader_parameter("rock_color")
	_ball.material_override = _material
	if _horde != null:
		_horde.nav.queue_resample(AABB(global_position - Vector3(RADIUS, 0.0, RADIUS), Vector3(RADIUS * 2.0, RADIUS * 2.0, RADIUS * 2.0)))
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact")


func _feel_slide(delta: float) -> void:
	if _player == null:
		_player = PlayerController.find(self)
		return
	var gap: Vector3 = _get_middle() - _player.global_position
	var speed: Vector3 = _player.velocity.slide(Vector3.UP)
	var reach: float = RADIUS + _TOUCH + speed.length() * delta * 2.0
	if gap.length() > reach + RADIUS or gap.slide(Vector3.UP).length() > reach:
		return
	if _player.slide.is_sliding and speed.length() >= SLIDE_SPEED and speed.dot(gap) > 0.0:
		_start((speed.normalized() + gap.slide(Vector3.UP).normalized() * 0.5).normalized() * maxf(speed.length() * _SLIDE_PUSH, _LEAST_START))


## Slopes pull it, the ground slows it, and it bends toward a crowd.
func _steer(delta: float) -> void:
	if _is_flying:
		return
	var up: Vector3 = _horde.nav.ground.get_normal(global_position)
	_velocity += Vector3(up.x, 0.0, up.z) * _PULL * delta
	_velocity = _velocity.move_toward(Vector3.ZERO, _DRAG * delta).limit_length(_FASTEST)
	var target: int = _horde.find_nearest(global_position + _velocity.normalized() * _AIM_REACH * 0.5, _AIM_REACH * 0.5)
	if target != -1:
		var side: float = _velocity.signed_angle_to((_horde.get_agent_position(target) - global_position).slide(Vector3.UP), Vector3.UP)
		_velocity = _velocity.rotated(Vector3.UP, clampf(side, -_AIM * delta, _AIM * delta))


## Looks for a wall ahead. What can break breaks. Anything else ends the ride.
func _is_blocked(delta: float) -> bool:
	var middle: Vector3 = _get_middle()
	var ahead: Vector3 = middle + _velocity.normalized() * (RADIUS + _velocity.length() * delta)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, ahead, 1))
	# A slope is no wall.
	if wall.is_empty() or wall["normal"].y > 0.5:
		return false
	if Destruction.blast(get_tree(), wall["position"], 1.0, _WALL_FORCE) > 0:
		_velocity *= _KEEP_BREAK
		return false
	_burst()
	return true


## Follows the ground, and flies on where the ground falls away.
func _move(delta: float) -> void:
	var next: Vector3 = global_position + _velocity * delta
	var floor_height: float = _horde.nav.ground.get_height(next)
	_rise -= _GRAVITY * delta
	next.y += _rise * delta
	var was_flying: bool = _is_flying
	_is_flying = next.y > floor_height + 0.05
	if not _is_flying:
		if was_flying and _rise < -5.0:
			_thud()
		_rise = (floor_height - global_position.y) / delta
		if was_flying:
			_rise = 0.0
		next.y = floor_height
	global_position = next


func _turn(step: Vector3) -> void:
	var way: Vector3 = step.slide(Vector3.UP)
	if way.length() > 0.001:
		_ball.global_rotate(Vector3.UP.cross(way).normalized(), way.length() / RADIUS)


func _flatten(from: Vector3) -> void:
	var count: int = Crush.line(self, from, global_position, _HALF_WIDTH, _SHARE, &"rolling_boulder", _seen, 13.0)
	if count == 0:
		return
	crushed += count
	_material.set_shader_parameter("rock_color", _rock_color.lerp(_BLOOD, minf(crushed / _REDDEST, 0.9)))
	GameEvents.camera_shake_requested.emit(0.06)


func _break_things() -> void:
	Destruction.blast(get_tree(), _get_middle() + _velocity.normalized() * 0.6, RADIUS, _WALL_FORCE)


func _thud() -> void:
	DustClouds.puff(self, global_position + Vector3.UP * 0.4, 2.2, Color(0.70, 0.60, 0.44))
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact")
	Crush.line(self, global_position, global_position + _velocity.normalized() * 0.1, _HALF_WIDTH + 1.5, _SHARE, &"rolling_boulder", _seen, 13.0)


func _burst() -> void:
	crushed += Crush.line(self, global_position, global_position + _velocity.normalized() * 0.1, _BURST_REACH, _SHARE, &"rolling_boulder", _seen, 15.0)
	RockPieces.throw(self, _get_middle(), RADIUS, 12, _velocity * 0.5)
	ForestRemains.scatter(self, global_position, RADIUS * 4.0, 12)
	DustClouds.puff(self, _get_middle(), 2.4, Color(0.74, 0.66, 0.52))
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"impact")
	_end()
	queue_free()


## It lies in the water with its top above it.
func _rest_in_river() -> void:
	DustClouds.puff(self, Vector3(global_position.x, RiverLine.SURFACE + 0.5, global_position.z), 3.0, Color(0.5, 0.62, 0.66))
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact")
	global_position.y = RiverLine.SURFACE + 0.7 - RADIUS * 2.0
	collision_layer = 1
	remove_from_group(BreakableWall.WALL_GROUP)
	set_physics_process(false)
	_end()


func _end() -> void:
	stopped.emit(crushed)
	if crushed >= _WORTH_SAYING:
		GameEvents.announced.emit("The boulder crushed %d" % crushed)


func _get_middle() -> Vector3:
	return global_position + Vector3.UP * RADIUS
