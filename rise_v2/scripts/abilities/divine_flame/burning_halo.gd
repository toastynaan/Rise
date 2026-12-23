extends Ability
## Burning Halo (Fire + Aegis). A wide ring of fire stands on the floor around
## the player for some seconds. See HaloRing. There is only ever one.
##
## Values read from the data file: damage, radius, time, cooldown.

const _TRIGGER: float = 8.0

var _halo: HaloRing


func _activate() -> bool:
	if get_parent() != player.loadout or is_instance_valid(_halo):
		return false
	if LightningTargets.nearest(self, player.global_position, _TRIGGER) == null:
		return false
	_halo = HaloRing.new()
	_halo.player = player
	_halo.radius = scaled_area(value("radius", 4.6))
	_halo.time_left = value("time", 6.0) * player.stats.get_duration_multiplier()
	_halo.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 2.0)
	_halo.position = RiftSpots.on_floor(HordeSim.find(self), player.global_position)
	Level.of(self).add_child(_halo)
	return true
