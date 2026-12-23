class_name EndlessFall
extends Node3D
## One use of The Bottom Falls Out: the hole under the crowd, those who fall,
## and the volley a second later.
##
## Made by the_bottom_falls_out.gd: set the values, add it to the level, call
## open(). Whoever is still falling when it ends is put back on the floor.

const _CATCH_TIME: float = 0.35
## How long one is seen falling before it is gone.
const _SINK_TIME: float = 0.3
const _DEPTH: float = 2.6
const _PER_TICK: int = 2
const _SPEED: float = 26.0
const _LIFT: float = 3.0
const _FAN: float = 0.13
const _BESIDE: float = 1.5
const _HEIGHT: float = 1.2
const _IMPACT_RADIUS: float = 1.5
const _PLOWS: int = 3
const _PLOW_SHARE: float = 0.4
const _SPARED_TIME: float = 3.0
## If the swarm is full they come back later, but no later than this.
const _LONGEST: float = 6.0

enum Step { CATCHING, FALLING, FIRING, DONE }

var player: PlayerController
var radius: float = 3.6
var most: int = 25
var fall_time: float = 1.0
var impact: float = 20.0
var slab_hit: HitInfo
var source: StringName
## Opens where the first body lands. Null without Point of No Return.
var hole_hit: HitInfo
## Called when everybody has been fired. May be invalid.
var on_fired: Callable

## Bodies that fell, and that were fired.
var fallen_count: int = 0
var fired: Array[int] = []

var _step: Step = Step.CATCHING
var _age: float = 0.0
var _horde: HordeSim
var _store: RiftStore
var _center: Vector3
## Those seen falling, by serial: seconds until they are gone.
var _sinking: Dictionary = {}
var _portal: Portal


func open(center: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_center = center
	_horde = HordeSim.find(self)
	_store = RiftStore.new(_horde)
	_open_portal()
	_horde.status.rift.burden_tough(center, radius)
	DustClouds.puff(self, center + Vector3.UP * 0.2, 1.8)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")
	if hole_hit != null:
		_horde.bodies.landed.connect(_on_landed)


func _exit_tree() -> void:
	if not is_instance_valid(_horde):
		return
	for serial: int in _sinking:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.set_on_floor(index)
	if _store != null:
		_store.let_out(player.global_position if is_instance_valid(player) else _center)


## The hole and the place beside the player are a pair of mouths. Nobody
## walks through it: they fall.
func _open_portal() -> void:
	_portal = Portals.of(self).open(_center, _find_muzzle(), fall_time + 0.5)
	if _portal == null:
		RiftHoles.open(self, _center, radius, fall_time)
		return
	_portal.is_flat = true
	_portal.width = radius * 2.0
	# A tear opens there once the bodies come. See _start_firing().
	_portal.far_look = -1.0
	_portal.enemies_left = 0
	_portal.source = source
	_portal.far_way = SkillAim.get_flat_direction(player)


func _physics_process(delta: float) -> void:
	_age += delta
	_sink(delta)
	match _step:
		Step.CATCHING:
			_catch()
			if _age >= _CATCH_TIME:
				_step = Step.FALLING
		Step.FALLING:
			if _age >= fall_time and _sinking.is_empty():
				_start_firing()
		Step.FIRING:
			_fire()
		Step.DONE:
			if _age >= fall_time + 2.0:
				queue_free()
	if _age >= _LONGEST:
		queue_free()


func _catch() -> void:
	for index in _horde.status.rift.gather(_center, radius):
		if fallen_count >= most:
			return
		var serial: int = _horde.agents.serials[index]
		if _sinking.has(serial):
			continue
		fallen_count += 1
		_sinking[serial] = _SINK_TIME
		_horde.bodies.hang(index, -_DEPTH, _SINK_TIME + 0.3)


func _sink(delta: float) -> void:
	for serial: int in _sinking.keys():
		var index: int = _horde.agents.find(serial)
		if index == -1:
			_sinking.erase(serial)
			continue
		_sinking[serial] -= delta
		if _sinking[serial] <= 0.0:
			_sinking.erase(serial)
			_horde.bodies.set_on_floor(index)
			_store.take(index)


func _start_firing() -> void:
	_step = Step.FIRING
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var muzzle: Vector3 = _find_muzzle()
	SpaceTear.open(self, muzzle + Vector3.UP * _HEIGHT, way, 2.6, 0.12 + 0.02 * _store.get_count())
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -3.0)
	if _store.get_count() == 0:
		FlyingSlab.launch(self, muzzle + Vector3.UP * _HEIGHT, way, slab_hit)
		_finish()


## Two bodies a tick, the way the camera looks now.
func _fire() -> void:
	var agents: HordeAgents = _horde.agents
	var rule: TerminalVelocityRule = TerminalVelocityRule.find(self)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	for serial in _store.spill(_find_muzzle(), _PER_TICK, 0.2):
		var index: int = agents.find(serial)
		if index == -1:
			continue
		agents.positions[index].y += _HEIGHT
		agents.previous_positions[index] = agents.positions[index]
		var velocity: Vector3 = way.rotated(Vector3.UP, randf_range(-_FAN, _FAN)) * _SPEED + Vector3.UP * _LIFT * randf_range(0.6, 1.3)
		# It does not fall again, not even if another one hits it.
		if rule != null:
			rule.spare(serial, _SPARED_TIME)
		_horde.bodies.toss(index, velocity, impact, source)
		agents.impact_radii[index] = _IMPACT_RADIUS
		_horde.bodies.force.plow(index, velocity, _PLOWS, impact * _PLOW_SHARE, source)
		fired.append(serial)
	if _store.get_count() == 0:
		_finish()


func _finish() -> void:
	_step = Step.DONE
	if on_fired.is_valid():
		on_fired.call()


func _on_landed(index: int, place: Vector3, _speed: float, _at_wall: bool) -> void:
	if hole_hit == null or _horde.agents.serials[index] not in fired:
		return
	HoldingHole.open(self, place, hole_hit)
	hole_hit = null


## Open floor at the player's right hand, or as close to it as there is.
func _find_muzzle() -> Vector3:
	var side: Vector3 = SkillAim.get_flat_direction(player).cross(Vector3.UP)
	for way: Vector3 in [side, -side]:
		var spot: Vector3 = player.global_position + way * _BESIDE
		if RiftSpots.is_open(_horde, spot):
			return RiftSpots.on_floor(_horde, spot)
	return RiftSpots.on_floor(_horde, player.global_position)
