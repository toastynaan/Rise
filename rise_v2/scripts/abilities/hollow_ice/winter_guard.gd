extends Ability
## Winter Guard (Aegis + Frost). A row of empty suits of ice armor stands up
## between the player and the crowd. See WinterSuits.
##
## Values read from the data file: damage, suits, radius (of the burst), hold,
## cooldown.

const _SEEK: float = 11.0
const _AHEAD: float = 2.7


func _activate() -> bool:
	var here: Vector3 = player.global_position
	var sum: Vector3 = Vector3.ZERO
	for foe in LightningTargets.around(self, here, _SEEK):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		sum += offset / maxf(offset.length_squared(), 0.5)
	if sum.length() < 0.01:
		return false
	var row: WinterSuits = WinterSuits.new()
	row.way = sum.normalized()
	row.count = int(value("suits", 5.0))
	row.hold_time = value("hold", 2.0)
	row.radius = scaled_area(value("radius", 1.7))
	row.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0)
	row.position = RiftSpots.on_floor(HordeSim.find(self), here + row.way * _AHEAD)
	Level.of(self).add_child(row)
	return true
