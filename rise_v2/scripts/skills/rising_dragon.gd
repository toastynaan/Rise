extends ManualSkill
## Rising Dragon, the Monk's class skill. The player dashes the way the camera
## faces and nothing can hurt them. The dash ends in an uppercut, a heavy blow
## that launches normal enemies and breaks marked walls. Heavy enemies and
## bosses are hit but stay where they are.
##
## Values read from the data file: cooldown, damage, radius, force, lift
## (share of the launch that goes upward), speed, time (seconds of dash), hop
## (the player's own upward speed), dive_damage, dive_radius.
##
## Trait handled here: dragon_returns. The player rides the uppercut up and
## dives back down. The landing knocks down everything within 8 m.

enum Phase { NONE, DASH, RISE, DIVE }

const _HIT_STOP: float = 0.07
const _RISE_TIME: float = 0.32
const _RISE_SPEED: float = 15.0
const _DIVE_SPEED: float = 34.0
## A dive that finds no floor ends after this long.
const _LONGEST_DIVE: float = 1.2
const _DOWN_TIME: float = 1.0

var _phase: Phase = Phase.NONE
var _left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD


func _on_pressed() -> void:
	if _phase != Phase.NONE:
		return
	_direction = SkillAim.get_flat_direction(player)
	_phase = Phase.DASH
	_left = value("time", 0.2)
	player.health.block_damage_for(_left + 0.25)
	KiFx.ring(self, player.global_position, 1.8)
	start_cooldown()
	Sfx.play(&"dash")


func ignores_crowd() -> bool:
	return _phase != Phase.NONE


func blocks_jump() -> bool:
	return _phase != Phase.NONE


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _phase == Phase.NONE:
		return velocity
	_left -= delta
	match _phase:
		Phase.DASH:
			if _left > 0.0:
				return _direction * value("speed", 30.0)
			_uppercut()
			if not player.traits.has(&"dragon_returns"):
				_phase = Phase.NONE
				return Vector3(0.0, value("hop", 8.0), 0.0)
			_phase = Phase.RISE
			_left = _RISE_TIME
		Phase.RISE:
			if _left <= 0.0:
				_phase = Phase.DIVE
				_left = _LONGEST_DIVE
	player.health.block_damage_for(0.3)
	if _phase == Phase.RISE:
		return Vector3(0.0, _RISE_SPEED, 0.0)
	return Vector3(_direction.x * 5.0, -_DIVE_SPEED, _direction.z * 5.0)


func after_move(on_floor: bool) -> void:
	if _phase == Phase.DIVE and (on_floor or _left <= 0.0):
		_phase = Phase.NONE
		_land()


func _uppercut() -> void:
	var place: Vector3 = player.global_position
	var radius: float = value("radius", 4.0) * player.stats.get_area_multiplier()
	var force: float = value("force", 18.0)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), force)
	hit.lift = value("lift", 1.3)
	KiRules.find(self).open_blow(hit, place, _direction)
	KineticBlast.detonate(self, place, radius, hit)
	_launch(place, radius, force, hit.lift)
	KiFx.punch(self, place + Vector3.UP * 0.6 + _direction * 0.5, place + Vector3.UP * 3.0 + _direction * 0.8, 2.2, true)
	HitStop.stop(_HIT_STOP)


## Those who live fly up. Heavy enemies are not thrown.
func _launch(place: Vector3, radius: float, force: float, lift: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	for index in horde.query_circle(place, radius):
		if horde.agents.healths[index] > 0.0 and not horde.is_agent_heavy(index):
			var away: Vector3 = RiftSpots.flat(horde.agents.positions[index] - place).normalized()
			horde.bodies.throw(index, (away * 0.5 + Vector3.UP * lift * 0.5) * force, value("damage") * 0.3, definition.id)


func _land() -> void:
	var place: Vector3 = player.global_position
	var radius: float = value("dive_radius", 8.0)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("dive_damage", 40.0), 8.0)
	KiRules.find(self).open_blow(hit, place, _direction)
	Hits.circle(self, place, radius, hit)
	KiFloor.knock_down_near(self, place, radius, _DOWN_TIME)
	Destruction.blast(get_tree(), place, radius * 0.5, value("force", 18.0))
	KiFx.ring(self, place, radius)
	KiFx.ring(self, place, radius * 0.55)
	DustClouds.puff(self, place, 1.8)
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"blast")
