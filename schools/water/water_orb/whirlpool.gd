class_name Whirlpool
extends Node3D
## The whirlpool that a Water Orb can leave where it burst. It drags light enemies in
## and hurts everyone in it.
##
## Made in code by water_orb.gd: set the values below and call open().

const _BEAT: float = 0.3
const _PACE: float = 3.4
const _OPENS: float = 0.2
const _CLOSES: float = 0.3
const _OVER_GROUND: float = 0.1
## Each band: its place as a share of the radius, its width, and how fast it turns.
const _BANDS: Array[Vector3] = [Vector3(0.84, 0.30, 0.55), Vector3(0.52, 0.30, 0.9), Vector3(0.22, 0.26, 1.5)]

var radius: float = 2.5
var seconds: float = 3.0
var hit: HitInfo

var _age: float = 0.0
var _beat_wait: float = 0.0
var _bands: Array[WaterSwirl] = []
var _horde: HordeSim


func open(source: Node, place: Vector3) -> void:
	_horde = HordeSim.find(source)
	position = place + Vector3.UP * _OVER_GROUND
	Level.of(source).add_child(self)
	GroundTilt.lay(self)
	for band: Vector3 in _BANDS:
		var swirl: WaterSwirl = WaterSwirl.make(0.1, 0.1, band.z)
		swirl.position.y = band.x * 0.12
		add_child(swirl)
		_bands.append(swirl)


func _process(_delta: float) -> void:
	var grown: float = smoothstep(0.0, _OPENS, _age)
	for n in _bands.size():
		_bands[n].show_at(radius * _BANDS[n].x * grown, maxf(radius * _BANDS[n].y * grown, 0.05))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= seconds:
		for band in _bands:
			band.let_go(_CLOSES)
		queue_free()
		return
	WaterOrbShot.draw_in(_horde, global_position, radius, _PACE)
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait += _BEAT
		Hits.circle(self, global_position, radius, hit)
		WaterFx.spray(self, global_position + WaterFx.around(randf() * TAU) * radius * 0.8, Vector3.UP * 3.0, 1.2)
