class_name CraterPull
extends Node3D
## Drags everything a Kinetic Slam threw back into its crater and crushes it
## together.
##
## Made in code by Kinetic Slam: set the values below, then add it to the
## level where the slam landed.

const MAX_BODIES: int = 40
const _WAIT: float = 1.0
const _PULL_TIME: float = 0.55
const _PULL_SPEED: float = 34.0
const _CRUSH_RADIUS: float = 2.6
const _MAX_BEAMS: int = 14

## Serials of the enemies the slam threw.
var bodies: Array[int] = []
var reach: float = 6.0
var crush_hit: HitInfo

var _age: float = 0.0
var _is_pulling: bool = false
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _WAIT:
		return
	if not _is_pulling:
		_is_pulling = true
		_show_pull()
	# Whoever stands near is caught as well.
	_horde.pull_circle(global_position, reach, _PULL_SPEED * 0.4)
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		if index == -1:
			continue
		var angle: float = n * 2.4
		var slot: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * 0.12 * sqrt(n) * 2.0
		slot.y += 0.4 + 0.25 * (n % 6)
		_horde.bodies.carry(index, slot, _PULL_SPEED)
	if _age >= _WAIT + _PULL_TIME:
		_crush()


func _show_pull() -> void:
	var color: Color = Schools.color_of(Schools.School.FORCE)
	for serial in bodies.slice(0, _MAX_BEAMS):
		var index: int = _horde.agents.find(serial)
		if index != -1:
			ForceFx.beam(self, _horde.get_agent_position(index) + Vector3.UP, global_position + Vector3.UP, 0.08)
	Sfx.play(&"well")


func _crush() -> void:
	for serial in bodies:
		var index: int = _horde.agents.find(serial)
		# Let go first, or the crushed bodies hang where they are.
		if index != -1:
			_horde.bodies.toss(index, Vector3.UP * 2.0)
	Hits.circle(self, global_position, _CRUSH_RADIUS, crush_hit)
	ForceFx.burst(self, global_position, _CRUSH_RADIUS)
	ForceFx.ring(self, global_position + Vector3.UP, _CRUSH_RADIUS * 1.6)
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"blast")
	queue_free()
