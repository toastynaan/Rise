class_name VoidOrbShot
extends Node3D
## One Void Orb in flight. It drifts slowly through the crowd, drags
## enemies toward itself and hurts everything it touches. At the end of
## its path, or at a wall, it implodes. It can also:
##   blink to the thickest group near its end first
##   leave a black seam along its way. See RiftSeam
##   go into one Bleeding enemy and out of another. See VeinRunner
##
## Made in code by the Void Orb ability: create it, set the values below,
## add it to the level, then call launch().

const _TICK: float = 0.25
## The pull and the implosion reach this many times the orb's radius.
const _REACH_SCALE: float = 1.6
const _HEIGHT: float = 1.1
const _BLINK_TIME: float = 0.16
const _BALL_SHARE: float = 0.36
const _BIGGEST_BALL: float = 0.85

var speed: float = 6.0
var max_distance: float = 11.0
var radius: float = 1.6
## How fast enemies near the orb are dragged to it, in m/s.
var pull_speed: float = 5.0
## Above 0 it blinks to the thickest group within this many meters.
var blink_reach: float = 0.0
## Dealt to everything the orb touches, on every tick.
var tick_hit: HitInfo
## Dealt to everything near when the orb implodes.
var end_hit: HitInfo
## Dealt by the seam it leaves. Null for no seam.
var seam_hit: HitInfo
## It leaves a small hole behind. See LooseTooth.
var leaves_hole: bool = false
## Null without Vein Runner.
var runner: VeinRunner

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _tick_wait: float = 0.0
var _blink_wait: float = -1.0
var _seam_from: Vector3
var _horde: HordeSim
var _ball: MeshInstance3D
var _floor: MeshInstance3D


## Starts the orb. `direction` must be flat and normalized.
func launch(origin: Vector3, direction: Vector3) -> void:
	add_to_group(PortalShots.SHOTS)
	_direction = direction
	_horde = HordeSim.find(self)
	_ball = VoidLook.make_ball()
	_ball.scale = Vector3.ONE * minf(radius * _BALL_SHARE, _BIGGEST_BALL)
	_ball.position.y = _HEIGHT
	add_child(_ball)
	_floor = VoidLook.make_floor(0.45, 2.4)
	_floor.scale = Vector3(radius, 1.0, radius)
	_floor.position.y = 0.09
	add_child(_floor)
	global_position = RiftSpots.on_floor(_horde, origin)
	_seam_from = global_position
	reset_physics_interpolation()
	Sfx.play(&"well", -4.0)


## It flies this much further, if it had less left.
func fly_at_least(more: float) -> void:
	_travelled = minf(_travelled, max_distance - more)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_leave_seam()
	_direction = direction
	_travelled = maxf(_travelled - more_range, 0.0)
	global_position = RiftSpots.on_floor(_horde, place)
	_seam_from = global_position
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _horde == null:
		return
	if _blink_wait > 0.0:
		_blink_wait -= delta
		_horde.pull_circle(global_position, radius * _REACH_SCALE, pull_speed * 2.0)
		if _blink_wait <= 0.0:
			_implode()
		return
	var next: Vector3 = global_position + _direction * speed * delta
	_travelled += speed * delta
	var is_blocked: bool = not _horde.nav.is_walkable_at(next + _direction * 0.4)
	if not is_blocked:
		next.y = lerpf(global_position.y, _horde.nav.height_at(next), 0.2)
		global_position = next
	_horde.pull_circle(global_position, radius * _REACH_SCALE, pull_speed)
	_tick_wait -= delta
	if _tick_wait <= 0.0:
		_tick_wait = _TICK
		Hits.circle(self, global_position, radius, tick_hit)
	if runner != null:
		var before: Vector3 = global_position
		runner.step(self)
		if global_position != before:
			return
	if is_blocked or _travelled >= max_distance:
		_leave_seam()
		if blink_reach <= 0.0 or not _blink():
			_implode()


## Shrinks while it is between the camera and the player.
func _process(_delta: float) -> void:
	if _ball == null:
		return
	var room: float = ClearView.get_room(self, global_position + Vector3.UP * _HEIGHT, 0.8, 2.4)
	_ball.scale = Vector3.ONE * minf(radius * _BALL_SHARE, _BIGGEST_BALL) * lerpf(0.25, 1.0, room)


## Vanishes and appears in the thickest group nearby.
func _blink() -> bool:
	var place: Vector3 = RiftSpots.find_group(_horde, global_position, 0.0, blink_reach)
	if not place.is_finite():
		return false
	VoidFx.blink(self, global_position, place)
	global_position = place
	reset_physics_interpolation()
	_blink_wait = _BLINK_TIME
	return true


func _implode() -> void:
	var reach: float = radius * _REACH_SCALE
	Hits.circle(self, global_position, reach, end_hit)
	VoidFx.implode(self, global_position, reach)
	if leaves_hole:
		LooseTooth.open(self, global_position)
	Sfx.play(&"blast", -4.0)
	queue_free()


func _leave_seam() -> void:
	if seam_hit != null and RiftSpots.flat_distance(_seam_from, global_position) > 1.5:
		RiftSeam.open(self, _seam_from, global_position, seam_hit)
