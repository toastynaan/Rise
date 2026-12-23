extends Ability
## Thunder Gate (Aegis + Lightning). Two tower shields slam down ahead of the
## player. See StormGate.
##
## Values read from the data file: damage, time, ahead, width, most (enemies it
## strikes), cooldown.

const _SEEK: float = 14.0
const _STEPS: int = 8
const _LEAST: float = 3.0


func _activate() -> bool:
	if get_parent() != player.loadout or LightningTargets.nearest(self, player.global_position, _SEEK) == null:
		return false
	var horde: HordeSim = HordeSim.find(self)
	var way: Vector3 = player.get_facing_direction()
	if PassedEnemies.is_running(player):
		way = RiftSpots.flat(player.velocity).normalized()
	var place: Vector3 = player.global_position
	for n in _STEPS:
		var next: Vector3 = place + way * value("ahead", 8.0) / _STEPS
		if not horde.nav.is_walkable_at(next):
			break
		place = next
	if RiftSpots.flat_distance(place, player.global_position) < _LEAST:
		return false
	var gate: StormGate = StormGate.new()
	gate.player = player
	gate.way = way
	gate.width = value("width", 4.0)
	gate.time_left = value("time", 5.0) * player.stats.get_duration_multiplier()
	gate.most = int(value("most", 30.0))
	gate.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	gate.position = RiftSpots.on_floor(horde, place)
	Level.of(self).add_child(gate)
	return true
