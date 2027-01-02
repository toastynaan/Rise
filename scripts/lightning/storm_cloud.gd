class_name StormCloud
extends Node3D
## A thunderstorm over one patch of ground. Until its time runs out it
## strikes the enemies beneath it, every third time the biggest.
##
## Made in code by Lightning Strike (Thunderstorm): create it, set the values
## below, add it to the level at the middle of the storm.

const _BIG_EVERY: int = 3
const _FEET: float = 4.5
const _RAIN_BEAT: float = 0.25
const _DARK_TIME: float = 1.0
const _HAMMER_SIZE: float = 2.4
## Strong enough for marked walls. See Destruction.
const _HAMMER_FORCE: float = 16.0
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

var radius: float = 6.0
var duration: float = 4.0
## Seconds between two strikes.
var interval: float = 0.5
## Everything within this distance of a strike is hit.
var burst_radius: float = 1.2
var hit: HitInfo
## Optional. The storm stays over this node.
var follow: Node3D
## Enemies at the feet of a big one that a strike on it runs on to.
var rod_targets: int = 0
## Above 0 it rains: enemies beneath stay wet this long.
var wet_time: float = 0.0
## Waking Storm: every second strike falls on an open grave.
var wakes: bool = false
## Optional. One huge bolt at the end.
var hammer_hit: HitInfo
## Storm Below: every bolt comes up again under another group. Null without.
var below: StormBelow
## Call and Answer: gets every strike that is due. Null without.
var answer: StormAnswer

var _time_left: float = 0.0
var _strike_wait: float = 0.0
var _rain_wait: float = 0.0
var _strikes: int = 0
var _look: StormLook


func _ready() -> void:
	_time_left = duration
	_look = StormLook.new()
	_look.radius = radius
	_look.is_raining = wet_time > 0.0
	add_child(_look)
	if below != null:
		add_child(below)
	if answer != null:
		add_child(answer)


func _physics_process(delta: float) -> void:
	if follow != null and is_instance_valid(follow):
		global_position = follow.global_position
	_time_left -= delta
	_strike_wait -= delta
	_rain_wait -= delta
	if wet_time > 0.0 and _rain_wait <= 0.0:
		_rain_wait = _RAIN_BEAT
		_soak()
	if hammer_hit != null and _time_left < _DARK_TIME:
		_look.darkness = 1.0 - maxf(_time_left, 0.0) / _DARK_TIME
	if _strike_wait <= 0.0:
		# A quick storm can owe more than one strike a tick.
		_strike_wait = maxf(_strike_wait + interval, 0.0)
		if answer != null:
			answer.hold_strike()
		else:
			_strike()
	if _time_left <= 0.0:
		if hammer_hit != null:
			_drop_hammer()
		_look.leave_behind()
		queue_free()


func _strike() -> void:
	var foe: Foe = null
	var at: Vector3 = LightningRods.next(self, global_position, radius + 2.0)
	if not Targeting.found(at):
		_strikes += 1
		if wakes and _strikes % 2 == 0 and _strike_grave():
			return
		foe = _pick_target(_strikes % _BIG_EVERY == 0)
		if foe == null:
			return
		at = foe.get_position()
	Hits.circle(self, at, burst_radius, hit)
	LightningFx.strike(self, at, burst_radius)
	if below != null:
		below.strike(global_position, burst_radius, hit)
	Sfx.play(&"bolt", -9.0)
	if foe != null and rod_targets > 0:
		_run_to_feet(foe, at)


func _strike_grave() -> bool:
	var graves: Graves = Graves.find(self)
	var beneath: Array[Grave] = graves.find_near(global_position, radius) if graves != null else []
	if beneath.is_empty():
		return false
	var at: Vector3 = (beneath.pick_random() as Grave).position
	Hits.circle(self, at, burst_radius, hit)
	LightningFx.strike(self, at, burst_radius)
	Sfx.play(&"bolt", -9.0)
	return true


## The biggest beneath the storm, or anyone.
func _pick_target(wants_biggest: bool) -> Foe:
	if wants_biggest:
		return LightningTargets.toughest(self, global_position, radius)
	var beneath: Array[Foe] = LightningTargets.around(self, global_position, radius)
	return beneath.pick_random() if not beneath.is_empty() else null


## A strike on a heavy enemy or a boss runs down it and out over the floor.
func _run_to_feet(foe: Foe, at: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if foe.get_boss() == null and (foe.get_index() == -1 or not horde.is_agent_heavy(foe.get_index())):
		return
	var skip: Dictionary = {foe.get_key(): true}
	for n in rod_targets:
		var near: Foe = LightningTargets.nearest(self, at, _FEET, skip)
		if near == null:
			return
		skip[near.get_key()] = true
		LightningBolts.draw(self, at + Vector3.UP * 0.2, near.get_position() + _CHEST * 0.5, 0.24, 0.2, 0.4)
		near.strike(hit, Vector3.ZERO)


func _soak() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	for index in horde.query_circle(global_position, radius):
		horde.status.shock.soak(index, wet_time)


func _drop_hammer() -> void:
	var foe: Foe = LightningTargets.toughest(self, global_position, radius)
	var at: Vector3 = foe.get_position() if foe != null else global_position
	Hits.circle(self, at, burst_radius * 2.0, hammer_hit)
	Destruction.blast(get_tree(), at, burst_radius * 2.0, _HAMMER_FORCE)
	LightningFx.strike(self, at, burst_radius * 2.0, _HAMMER_SIZE)
	if below != null:
		below.strike(global_position, burst_radius * 2.0, hammer_hit)
	DustClouds.puff(self, at + Vector3.UP * 0.4, 2.4, Color(0.3, 0.29, 0.28, 0.4))
	GameEvents.camera_shake_requested.emit(0.6)
	Sfx.play(&"blast", -1.0)
	if foe != null and rod_targets > 0:
		_run_to_feet(foe, at)
