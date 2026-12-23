extends Ability
## Funeral Pyre (Fire + Necromancy). Lights a bonfire where the enemies
## are. Summons that die near it walk back out of the flames for free. See
## PyreFire.
##
## Values read from the data file: damage (each half second), cooldown,
## duration, range, radius (of the fire), reach (how near a summon must
## die), returns (how many it gives back at most), first (burning dead that
## step out of it when it is lit).

const _GROUP_RADIUS: float = 3.0
## It is never lit closer to the player than this, so that it does not
## stand in front of the camera.
const _LEAST_GAP: float = 3.0


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.player == null:
		return false
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 9.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var way: Vector3 = target - global_position
	way.y = 0.0
	if way.length() < _LEAST_GAP:
		var ahead: Vector3 = way.normalized() if way.length() > 0.5 else SkillAim.get_flat_direction(player)
		var further: Vector3 = global_position + ahead * _LEAST_GAP
		if army.horde.nav.is_walkable_at(further):
			target = further
	var pyre: PyreFire = PyreFire.new()
	pyre.radius = scaled_area(value("radius", 1.9))
	pyre.reach = scaled_area(value("reach", 8.0))
	pyre.time_left = value("duration", 8.0) * player.stats.get_duration_multiplier()
	pyre.returns_left = int(value("returns", 6.0))
	pyre.first_dead = int(value("first", 2.0))
	pyre.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	pyre.light_up(army, target)
	return true
