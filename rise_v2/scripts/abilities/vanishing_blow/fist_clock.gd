class_name FistClock
extends Node3D
## The circle of a Room of Fists: eleven fists strike inward out of holes in
## the air, one after another like the hours on a clock. The twelfth falls
## from above and is a heavy blow. Set the values, add it to the level, then
## put it in its place.

const HOURS: int = 12
const _GAP: float = 0.11
const _FIRST_WAIT: float = 0.25
const _HALF_WIDTH: float = 0.8
const _HEIGHT: float = 1.25
const _LAST_SHARE: float = 0.6
const _DROP: float = 7.0

var radius: float = 3.4
var hit: HitInfo
var last_hit: HitInfo

var _hour: int = 0
var _wait: float = _FIRST_WAIT


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += _GAP
	_hour += 1
	if _hour < HOURS:
		_strike_inward()
		if _hour == HOURS - 1:
			_wait += _GAP
	else:
		_strike_down()
		queue_free()


func _strike_inward() -> void:
	var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -TAU * _hour / HOURS)
	var rim: Vector3 = global_position + out * radius
	var chest: Vector3 = Vector3.UP * _HEIGHT
	SpaceTear.open(self, rim + chest, -out, 1.5, 0.2)
	KiFx.punch(self, rim + chest, global_position + out * 0.4 + chest, 2.2, false)
	Hits.strip(self, rim, global_position, _HALF_WIDTH, hit, -out)
	Sfx.play(&"impact", -11.0)


func _strike_down() -> void:
	var place: Vector3 = global_position
	KiRules.find(self).open_blow(last_hit, place, Vector3.FORWARD)
	Hits.circle(self, place, radius * _LAST_SHARE, last_hit)
	KiFx.punch(self, place + Vector3.UP * _DROP, place + Vector3.UP * 0.4, 5.0, true)
	KiFx.ring(self, place, radius * _LAST_SHARE)
	KiFx.press(self, place, 0.0, radius * 0.7)
	DustClouds.puff(self, place, 1.4)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -7.0)
