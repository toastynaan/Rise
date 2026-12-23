class_name PlasmaRod
extends Node3D
## The rod of Grounding Rod. While it stands, every beam runs from its enemy
## to the rod, so the web is a wheel. Who follows the player round the rod
## drags a spoke along.
##
##   PlasmaRod.plant(self, place, 6.0, make_hit)
##
## Set the values below before the first tick. With no beam to take, it
## lights and shocks the four nearest enemies.
##
##   reels     Plasma Overlord: at the end the light enemies on its spokes are
##             hauled through the other beams to the rod
##   has_star  The Captive Star: a star grows on the rod with every enemy a
##             spoke cuts, and bursts at the end

const _HEIGHT: float = 2.3
const _REACH: float = 18.0
const _LIGHT_REACH: float = 11.0
const _FIRST: int = 4
const _STATE_TIME: float = 5.0
const _BURN_POWER: float = 5.0
const _SHOCK_POWER: float = 6.0
const _REEL_TIME: float = 0.7
const _REEL_SPEED: float = 20.0
const _REEL_HEIGHT: float = 0.5
const _STAR_FULL: int = 70
const _STAR_SMALL: float = 0.25
const _STAR_LARGE: float = 1.0
const _BURST_SMALL: float = 3.0
const _BURST_LARGE: float = 8.0

var player: PlayerController
var time_left: float = 6.0
var reels: bool = false
var has_star: bool = false
## func(share: float) -> HitInfo. The hit of the star's burst, or of a reeled
## body's landing.
var make_hit: Callable

var _rule: PlasmaRule
var _is_reeling: bool = false
var _cuts_before: int = 0
var _star: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(SpearLook.make(_HEIGHT))
	if has_star:
		_star = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
		_star.position.y = _HEIGHT
		_star.scale = Vector3.ONE * _STAR_SMALL
		add_child(_star)


## Takes over the beams there are. Call it once the rod stands in its place.
func start() -> void:
	_rule = PlasmaRule.find(self)
	if _rule == null:
		return
	if is_instance_valid(_rule.rod):
		_rule.rod.queue_free()
	_rule.rod = self
	_cuts_before = _rule.spoke_cut_count
	for beam in _rule.beams:
		beam.move_end(find_top, global_position)
		_make_spoke(beam)
	if _rule.beams.is_empty():
		_light_the_nearest()


func find_top() -> Vector3:
	return global_position + Vector3.UP * (_HEIGHT - 0.15)


## Runs a new spoke to `foe`. False if it is too far away or there is no room.
func join(foe: Foe) -> bool:
	if _is_reeling or foe.get_position().distance_to(global_position) > _REACH:
		return false
	var beam: PlasmaBeam = _rule.join(foe, find_top, 1.0, PlasmaBeam.Kind.SPOKE)
	if beam != null:
		_make_spoke(beam)
	return beam != null


func get_star_share() -> float:
	return clampf(float(_rule.spoke_cut_count - _cuts_before) / _STAR_FULL, 0.0, 1.0)


## A spoke to an enemy stays while the rod does. The beam of another piece
## ends when that piece ends it.
func _make_spoke(beam: PlasmaBeam) -> void:
	if beam.get_foe(0) != null:
		beam.kind = PlasmaBeam.Kind.SPOKE
		beam.time_left = time_left + _REEL_TIME


func _light_the_nearest() -> void:
	var skip: Dictionary = {}
	for n in _FIRST:
		var foe: Foe = LightningTargets.nearest(self, global_position, _LIGHT_REACH, skip)
		if foe == null:
			return
		skip[foe.get_key()] = true
		light(self, foe)
		LightningBolts.draw(self, find_top(), foe.get_position() + Vector3.UP, 0.4, 0.25, 0.6)
		join(foe)


## Leaves an enemy Burning and Shocked.
static func light(source: Node, foe: Foe) -> void:
	var index: int = foe.get_index()
	if index != -1:
		BurnRules.find(source).ignite(index, _STATE_TIME, _BURN_POWER, PlasmaRule.SOURCE)
	elif foe.is_alive():
		foe.get_boss().status.put(Status.Kind.BURNING, _STATE_TIME, _BURN_POWER)
	ShockRules.find(source).shock_foe(foe, _STATE_TIME, _SHOCK_POWER)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_rule):
		queue_free()
		return
	time_left -= delta
	FireLights.offer(self, find_top(), 1.0)
	if _star != null:
		_star.scale = Vector3.ONE * lerpf(_STAR_SMALL, _STAR_LARGE, sqrt(get_star_share())) * (1.0 + 0.05 * sin(time_left * 20.0))
	if _is_reeling:
		_reel()
	if time_left > 0.0:
		return
	if reels and not _is_reeling:
		_is_reeling = true
		time_left = _REEL_TIME
		Sfx.play(&"grasp")
		return
	_end()


## Plasma Overlord.
func _reel() -> void:
	var horde: HordeSim = HordeSim.find(self)
	for foe in _find_hauled(horde):
		var index: int = foe.get_index()
		var offset: Vector3 = foe.get_position() - global_position
		offset.y = 0.0
		var slot: Vector3 = global_position + offset.limit_length(0.8) + Vector3.UP * _REEL_HEIGHT
		horde.bodies.carry(index, slot, _REEL_SPEED)
		horde.agents.impact_damages[index] = make_hit.call(0.3).damage
		horde.agents.impact_sources[index] = PlasmaRule.SOURCE


## The light enemies at the end of a spoke.
func _find_hauled(horde: HordeSim) -> Array[Foe]:
	var hauled: Array[Foe] = []
	for beam in _rule.beams:
		var foe: Foe = beam.get_foe(0)
		if beam.kind == PlasmaBeam.Kind.SPOKE and foe != null and foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index()):
			hauled.append(foe)
	return hauled


func _end() -> void:
	for beam in _rule.beams:
		if beam.kind == PlasmaBeam.Kind.SPOKE:
			beam.time_left = minf(beam.time_left, 0.2)
	LightningFx.burst(self, global_position, 2.0)
	FireFx.embers(self, find_top())
	if has_star:
		_burst()
	queue_free()


## The Captive Star.
func _burst() -> void:
	var share: float = get_star_share()
	var radius: float = lerpf(_BURST_SMALL, _BURST_LARGE, share) * player.stats.get_area_multiplier()
	Hits.circle(self, global_position, radius, make_hit.call(lerpf(0.8, 3.0, share)))
	for foe in LightningTargets.around(self, global_position, radius):
		light(self, foe)
	FireFx.burst(self, find_top(), radius)
	FireFx.ring(self, global_position, radius)
	LightningFx.strike(self, global_position, radius, 1.4)
	Destruction.blast(get_tree(), global_position, radius, 14.0)
	GameEvents.camera_shake_requested.emit(0.3 + 0.4 * share)
	Sfx.play(&"blast")
