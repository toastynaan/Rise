extends ManualSkill
## Close Ranks, the Bloodbinder's class skill. The red threads pull the
## whole army into a ring around the player. The ring moves with the player
## and bears all of their damage. Then the survivors charge outward. See
## ClosedRanks, which also has the class steps, and BloodboundRule.
##
## With no army, three Blood Thralls rise for as long as the ring lasts.
##
## Values read from the data file: cooldown, time, charge_damage,
## charge_length.

const _THRALLS: int = 3
const _THRALL_DISTANCE: float = 2.2
## The thralls crumble once their charge is over.
const _LAST_CHARGE: float = 0.8
const _CHARGE_FORCE: float = 10.0
const _CHARGE_IMPACT: float = 8.0
const _BURST_RADIUS: float = 3.0
const _BURST_FORCE: float = 9.0

var _army: ArmySim


func _on_pressed() -> void:
	_army = ArmySim.find(self)
	if _army == null or _army.player == null:
		return
	if not _has_army():
		_raise_thralls()
	ClosedRanks.of(_army).close(value("time", 5.0), _make_charge, definition.id, value("charge_length", 8.0))
	_make_space()
	for summon in _army.summons:
		if summon.is_up():
			BloodFx.tendril(self, player.global_position + Vector3.UP * 1.1, summon.position + Vector3.UP * 1.1 * summon.size, 0.07)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"grasp", -2.0)
	start_cooldown()


## Assassins in the shadows and bodies in the air do not count.
func _has_army() -> bool:
	for summon in _army.summons:
		if summon.state != Summon.State.HIDDEN and summon.state != Summon.State.THROWN:
			return true
	return false


func _raise_thralls() -> void:
	for n in _THRALLS:
		var way: Vector3 = SkillAim.get_flat_direction(player).rotated(Vector3.UP, TAU * n / _THRALLS)
		var place: Vector3 = player.global_position + way * _THRALL_DISTANCE
		if not _army.horde.nav.is_walkable_at(place):
			place = player.global_position
		var thrall: Summon = _army.raise_passing(place, value("time", 5.0) - Summon.RISE_TIME + _LAST_CHARGE, definition.id)
		if thrall != null:
			thrall.fill_with_blood()
			thrall.state_age = Summon.RISE_TIME * 0.6
			BloodFx.ring(self, place, 1.4)


## Pushes the crowd back, so that the ring closes around the player alone.
func _make_space() -> void:
	var place: Vector3 = player.global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("charge_damage") * 0.25, _BURST_FORCE)
	Hits.circle(self, place, _BURST_RADIUS, hit)
	BloodFx.burst(self, place, _BURST_RADIUS)


func _make_charge(summon: Summon) -> HitInfo:
	var hit: HitInfo = _army.make_hit(summon, value("charge_damage", 24.0))
	hit.force = _CHARGE_FORCE
	hit.lift = 0.45
	hit.throws = true
	hit.impact_damage = _CHARGE_IMPACT
	hit.source = definition.id
	return hit
