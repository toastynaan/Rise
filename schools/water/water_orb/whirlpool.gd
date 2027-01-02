class_name Whirlpool
extends Node3D
## The whirlpool that a Water Orb can leave where it burst. It drags light enemies in
## and hurts everyone in it.
##
## Made in code by water_orb.gd: set the values below and call open().

const _BEAT: float = 0.3
const _PACE: float = 3.4
const _CLOSES: float = 0.45
const _OVER_GROUND: float = 0.1
## Turns a second.
const _TURNS: float = 0.55

var radius: float = 2.5
var seconds: float = 3.0
var hit: HitInfo

var _age: float = 0.0
var _beat_wait: float = 0.0
var _pool: WaterPool
var _horde: HordeSim


func open(source: Node, place: Vector3) -> void:
	_horde = HordeSim.find(source)
	position = place + Vector3.UP * _OVER_GROUND
	Level.of(source).add_child(self)
	GroundTilt.lay(self)
	_pool = WaterPool.circle(radius, _TURNS)
	add_child(_pool)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= seconds:
		_pool.let_go(_CLOSES)
		queue_free()
		return
	WaterOrbShot.draw_in(_horde, global_position, radius, _PACE)
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait += _BEAT
		Hits.circle(self, global_position, radius, hit)
		WaterFx.spray(self, global_position + WaterFx.around(randf() * TAU) * radius * 0.8, Vector3.UP * 3.0, 1.2)
