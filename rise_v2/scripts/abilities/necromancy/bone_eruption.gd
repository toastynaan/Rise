class_name BoneEruption
extends Node3D
## Bones burst out of the floor at one spot and throw light enemies into
## the air. The earth trembles for a moment first.
##
## Made in code with BoneEruption.spawn(). Grave Eruption and Exhume use
## it. It frees itself when done.

const _RUMBLE_EVERY: float = 0.1
const _SHAKE_RADIUS: float = 2.2
## Falling Bones: how long what flew up stays in the air, how much wider
## it lands and how hard.
const _FALL_DELAY: float = 1.0
const _FALL_LEAD: float = 0.42
const _FALL_WIDTH: float = 1.41
const _FALL_SHARE: float = 0.7
const _FALL_HEIGHT: float = 7.0

var _army: ArmySim
var _radius: float
var _hit: HitInfo
var _delay: float
var _rumble: float = 0.0
## Open Mouths: it swallows the Fading. See OpenMouths.
var _swallows: bool = false
var _falls: bool = false
var _has_burst: bool = false
var _has_rained: bool = false


## `delay` is how long the floor trembles. With `falls` the bones come
## down again a second later over twice the area.
static func spawn(army: ArmySim, place: Vector3, radius: float, hit: HitInfo, delay: float, falls: bool = false, swallows: bool = false) -> void:
	var eruption: BoneEruption = BoneEruption.new()
	eruption._army = army
	eruption._radius = radius
	eruption._hit = hit
	eruption._delay = delay
	eruption._falls = falls
	eruption._swallows = swallows
	Level.of(army).add_child(eruption)
	eruption.global_position = place


func _physics_process(delta: float) -> void:
	_delay -= delta
	if not _has_burst:
		_tremble(delta)
		if _delay <= 0.0:
			_burst()
		return
	if not _has_rained and _delay <= _FALL_LEAD:
		_has_rained = true
		_army.bones.rain(global_position, _radius * _FALL_WIDTH, 26, _FALL_HEIGHT)
	if _delay <= 0.0:
		_land()
		queue_free()


func _tremble(delta: float) -> void:
	_rumble -= delta
	if _rumble <= 0.0:
		_rumble = _RUMBLE_EVERY
		_army.bones.dirt(global_position, 4, 2.5, _radius * 0.8)


func _burst() -> void:
	_has_burst = true
	var place: Vector3 = global_position
	if _swallows:
		OpenMouths.swallow(_army, place, _radius)
	Hits.circle(_army, place, _radius, _hit)
	_army.sprouts.spears(place, _radius * 0.9, int(6.0 + _radius * 4.0), 1.0 + _radius * 0.5)
	_army.bones.dirt(place, int(8.0 * _radius), 8.0, _radius * 0.7)
	_army.bones.burst(place, int(3.0 * _radius), Vector3.UP * 9.0)
	GraveFlash.spawn(Level.of(_army), place, _radius * 1.25, 1.1)
	Sfx.play(&"impact", -2.0)
	if _radius >= _SHAKE_RADIUS:
		GameEvents.camera_shake_requested.emit(0.3)
		Sfx.play(&"blast", -8.0)
	if _falls:
		_delay = _FALL_DELAY
	else:
		queue_free()


func _land() -> void:
	var fall: HitInfo = HitInfo.new()
	fall.damage = _hit.damage * _FALL_SHARE
	fall.force = 5.0
	fall.lift = 0.3
	fall.school = _hit.school
	fall.source = _hit.source
	Hits.circle(_army, global_position, _radius * _FALL_WIDTH, fall)
	_army.bones.dirt(global_position, 12, 4.0, _radius)
	GraveFlash.spawn(Level.of(_army), global_position, _radius * _FALL_WIDTH, 0.6)
	Sfx.play(&"impact", -4.0)
