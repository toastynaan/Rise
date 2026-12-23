extends Ability
## Marionette (Blood + Force). Seizes the toughest heavy enemy near for a
## few seconds and makes it fight for the player. With nothing heavy near it
## takes a normal one, which hits half as hard. Never a boss. See Puppet.
##
## Values read from the data file: damage (of each blow), cooldown,
## duration, range, radius (reach of a blow).

const _BLOW_FORCE: float = 13.0
const _LIGHT_SHARE: float = 0.5


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var serial: int = Puppet.find_body(horde, global_position, value("range", 13.0), true)
	if serial == -1:
		return false
	var damage: float = value("damage")
	if not horde.is_agent_heavy(horde.agents.find(serial)):
		damage *= _LIGHT_SHARE
	var puppet: Puppet = Puppet.new()
	puppet.serial = serial
	puppet.time_left = value("duration", 5.0) * player.stats.get_duration_multiplier()
	puppet.reach = scaled_area(value("radius", 2.0))
	puppet.hit = make_hit(HitInfo.Kind.BLUNT, damage, _BLOW_FORCE)
	puppet.hit.impact_damage = puppet.hit.damage * 0.4
	Level.of(self).add_child(puppet)
	BloodFx.tendril(self, player.global_position + Vector3.UP * 1.2, horde.get_agent_position(horde.agents.find(serial)) + Vector3.UP * 1.5, 0.14)
	return true
