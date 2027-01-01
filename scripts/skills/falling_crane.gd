extends ManualSkill
## Falling Crane, the Frostfist's skill. The player rises straight up, from
## the ground or in the middle of a chain of kicks, hangs for a moment, then
## dives foot first to where they look. Frozen enemies around the landing take
## a heavy blow, the others freeze. The count of six kicks starts again. See
## WhiteCraneRule.
##
## Values read from the data file: cooldown, damage, radius, range, freeze
## (seconds), force.
##
## Trait handled here: never_down (the dive kicks off a Frozen enemy at the
## landing, so the chain runs on).

enum Phase { NONE, RISE, HANG, DIVE }

const _RISE_TIME: float = 0.26
const _HANG_TIME: float = 0.32
const _LONGEST_DIVE: float = 0.9
const _RISE_SPEED: float = 15.0
const _DIVE_SPEED: float = 34.0
const _KICK_REACH: float = 2.4

var _phase: Phase = Phase.NONE
var _left: float = 0.0
var _goal: Vector3
var _wings: CraneWings


func is_diving() -> bool:
	return _phase != Phase.NONE


func _on_pressed() -> void:
	if is_diving():
		return
	_go(Phase.RISE, _RISE_TIME)
	if _wings == null:
		_wings = CraneWings.new()
		_wings.player = player
		add_child(_wings)
	_wings.is_open = true
	FrostFx.ring(self, player.global_position, 1.8)
	Sfx.play(&"dash", -3.0)
	start_cooldown()


func ignores_crowd() -> bool:
	return is_diving()


func blocks_jump() -> bool:
	return is_diving()


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not is_diving():
		return velocity
	_left -= delta
	if _phase == Phase.RISE:
		if _left <= 0.0:
			_go(Phase.HANG, _HANG_TIME)
		return Vector3.UP * _RISE_SPEED
	if _phase == Phase.HANG:
		_goal = SkillAim.get_ground_point(player, value("range", 12.0))
		(player.get_node("VisualRoot") as PlayerFacing).turn_toward(SkillAim.get_flat_direction(player), delta)
		if _left <= 0.0:
			_go(Phase.DIVE, _LONGEST_DIVE)
			KiFx.streak(self, player.global_position + Vector3.UP, _goal)
		return Vector3.UP * 0.4
	return (_goal - player.global_position).normalized() * _DIVE_SPEED


func after_move(on_floor: bool) -> void:
	if _phase == Phase.DIVE and (on_floor or _left <= 0.0 or player.global_position.distance_to(_goal) < 0.7):
		_phase = Phase.NONE
		_wings.is_open = false
		_land()


func _go(phase: Phase, seconds: float) -> void:
	_phase = phase
	_left = seconds


func _land() -> void:
	var place: Vector3 = player.global_position
	var radius: float = value("radius", 5.0) * player.stats.get_area_multiplier()
	var rule: WhiteCraneRule = WhiteCraneRule.find(self)
	player.health.block_damage_for(0.25)
	if rule != null and rule.horde != null:
		_strike(rule, place, radius)
		rule.start_again()
		if player.traits.has(&"never_down"):
			_kick_on(rule, place)
	FrostFx.burst(self, place, radius)
	IceSpikes.ring(self, place, radius * 0.45, 1.1, 0.5)
	IceSpikes.ring(self, place, radius * 0.9, 0.7, 0.5)
	KiFx.ring(self, place, radius)
	Destruction.blast(get_tree(), place, radius * 0.5, value("force", 10.0))
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.05)
	Sfx.play(&"blast", -3.0)


## One heavy blow for all who are iced already. The others freeze.
func _strike(rule: WhiteCraneRule, place: Vector3, radius: float) -> void:
	var hit: HitInfo = KiRules.find(self).make_hit(definition.id, value("damage"), value("force", 10.0))
	KiRules.find(self).open_blow(hit, place, SkillAim.get_flat_direction(player))
	for foe in LightningTargets.around(self, place, radius):
		if rule.is_iced(foe):
			foe.strike(hit, RiftSpots.flat(foe.get_position() - place).normalized())
		else:
			rule.freeze(foe, value("freeze", 2.0))


func _kick_on(rule: WhiteCraneRule, place: Vector3) -> void:
	for foe in LightningTargets.around(self, place, _KICK_REACH):
		if rule.is_iced(foe):
			rule.kick(foe)
			return
