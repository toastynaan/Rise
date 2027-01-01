class_name GeyserSpout
extends Node3D
## One burst of Geyser. The floor steams for a moment, then a column of
## scalding water shoots up and hits everyone on it once.
##
## Made in code by geyser.gd: set the values and call open(). It frees
## itself.

const _WARNING: float = 0.28
const _SPOUT_TIME: float = 0.5
const _SPREAD: float = 1.3
const _HEIGHT_SPEED: float = 13.0
const _DROPS: int = 5

var hit: HitInfo
var radius: float = 1.7
## True in steam: it widens the cloud it stands in and renews it. Otherwise
## it leaves a small one.
var spreads: bool = false

var _age: float = 0.0
var _has_burst: bool = false
var _wait: float = 0.0


func open(source: Node, place: Vector3) -> void:
	Level.of(source).add_child(self)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.is_walkable_at(place):
		place.y = horde.nav.height_at(place)
	global_position = place
	FireFx.glow(self, place, radius, 1.2)
	Sfx.play(&"grasp", -12.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _WARNING and not _has_burst:
		_has_burst = true
		_burst()
	if _age >= _WARNING + _SPOUT_TIME:
		queue_free()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.033
	var place: Vector3 = global_position + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)) * radius
	if not _has_burst:
		SteamPuffs.add(self, place + Vector3.UP * 0.1, Vector3.UP * 1.6, 0.8, 0.4, 0.8)
		return
	# It sinks back as it runs dry.
	var strength: float = 1.0 - 0.6 * (_age - _WARNING) / _SPOUT_TIME
	SteamPuffs.jet(self, place + Vector3.UP * 0.6, Vector3(randf_range(-1.0, 1.0), _HEIGHT_SPEED * strength, randf_range(-1.0, 1.0)), radius * 0.62, 0.36)


func _burst() -> void:
	Hits.circle(self, global_position, radius, hit)
	SteamPuffs.burst(self, global_position, radius * 1.3)
	FrostFx.ring(self, global_position, radius * 1.2)
	DustClouds.puff(self, global_position + Vector3.UP * 0.2, 0.9)
	var horde: HordeSim = HordeSim.find(self)
	for n in _DROPS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + randf() * 0.5) / _DROPS)
		SteamPuffs.add(self, global_position + Vector3.UP * 3.4, way * 4.0 + Vector3.UP * 1.5, 1.1, 0.7, 0.8)
	var clouds: SteamClouds = SteamClouds.find(self)
	var near: Array[SteamCloud] = clouds.find_near(global_position, 0.0)
	if spreads and not near.is_empty():
		clouds.spread(near[0], _SPREAD)
	elif horde != null:
		SteamClouds.lay(self, global_position, radius * 1.1)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"blast", -9.0)
