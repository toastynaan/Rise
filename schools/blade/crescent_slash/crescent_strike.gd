class_name CrescentStrike
extends Node3D
## One crescent of Crescent Slash: it waits for its turn, comes down, and cuts at
## the moment it meets the ground. Made by crescent_slash.gd: set the values, add
## it to the level, call start().

## Meters of its radius for each meter of its cut.
const _RADIUS_SHARE: float = 0.9

var length: float = 3.4
var half_width: float = 0.8
## How far its splinters cut.
var burst: float = 1.7
var broad: float = 1.0
var school: int = Schools.School.BLADE
var cut: HitInfo
var splinters: HitInfo

var _along: Vector3 = Vector3.RIGHT
var _push: Vector3 = Vector3.FORWARD
var _wait: float = 0.0
var _has_begun: bool = false


## `along` is the way of its slit, `push` the way it throws those it hits.
func start(place: Vector3, along: Vector3, push: Vector3, delay: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		place.y = horde.nav.height_at(place)
	global_position = place
	_along = along
	_push = push
	_wait = delay


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if not _has_begun:
		_has_begun = true
		_wait = CrescentLook.FALL_TIME
		CrescentLook.play(Level.of(self), global_position, _along, length * _RADIUS_SHARE, school, broad)
		Sfx.play(&"blade_crescent", -4.0)
		return
	_land()
	queue_free()


func _land() -> void:
	var place: Vector3 = global_position
	# The slit lies mostly on this side of where the crescent went in.
	var from: Vector3 = place - _along * length * 0.55
	var to: Vector3 = place + _along * length * 0.45
	Hits.strip(self, from, to, half_width, cut, _push)
	SearingEdgeRule.leave(self, from + Vector3.UP, to + Vector3.UP, cut)
	Hits.circle(self, place, burst, splinters)
	GameEvents.camera_shake_requested.emit(0.07)
