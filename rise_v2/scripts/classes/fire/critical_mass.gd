extends TraitRule
## Critical Mass, the Pyromancer's Specialization. When 30 enemies burn at
## once every fire flares together: burning bodies and burning floor alike.
## It takes a few seconds before it can happen again. Made by FireRules.
##
## With the "second_dawn" trait it also makes the class skill ready.

const _NEEDED: int = 30
const _WAIT: float = 8.0
## Each burning enemy takes this many seconds of its fire at once.
const _BURN_SECONDS: float = 3.0
const _BASE_DAMAGE: float = 8.0
const _FLOOR_SHARE: float = 3.0
const _MAX_RINGS: int = 8

var _wait_left: float = 0.0


func _step(delta: float) -> void:
	_wait_left -= delta
	if _wait_left <= 0.0 and _count() >= _NEEDED:
		_wait_left = _WAIT
		_flare()


func _count() -> int:
	return horde.status.burn.count() + BurnRules.get_burning_bosses(self).size()


func _flare() -> void:
	var burn: BurnRules = horde.status.burn
	burn.flare = 1.0
	var base: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _BASE_DAMAGE, 5.0, Schools.School.FIRE)
	base.is_secondary = true
	base.source = &"critical_mass"
	var strength: float = base.damage
	var agents: HordeAgents = horde.agents
	var victims: PackedInt32Array = burn.burning.duplicate()
	for n in victims.size():
		var index: int = victims[n]
		if index >= agents.count or agents.healths[index] <= 0.0:
			continue
		base.damage = strength + agents.status_powers[index * Status.COUNT + Status.Kind.BURNING] * _BURN_SECONDS
		if n < _MAX_RINGS:
			FireFx.burst(self, agents.positions[index] + Vector3.UP * 0.8, 1.6)
		horde.damage_agent(index, base, Vector3.ZERO)
	base.damage = strength
	for enemy in BurnRules.get_burning_bosses(self):
		enemy.take_hit(base, Vector3.ZERO)
	_flare_floor()
	if player.traits.has(&"second_dawn"):
		var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
		if skill != null:
			skill.make_ready()
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -3.0)


## Burning floor leaps up and burns what stands on it once more.
func _flare_floor() -> void:
	var burned: CutOnce = CutOnce.new()
	for patch in FirePatches.find(self).all:
		if not patch.is_burning():
			continue
		patch.flare_up()
		var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _BASE_DAMAGE, 0.0, Schools.School.FIRE)
		hit.damage = patch.hit.damage * _FLOOR_SHARE
		hit.is_secondary = true
		hit.source = &"critical_mass"
		burned.strip(self, patch.position, patch.position, patch.radius * 1.2, hit, Vector3.ZERO)
