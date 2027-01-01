extends Ability
## The Other Duelist (Blade + Ki). A shadow of the player appears on the far
## side of the thickest group and waits. When the player runs at it, it runs
## at them. As they pass, everything between their two starting points is
## cut. See DuelShadow.
##
## Values read from the data file: damage, cooldown, distance, width, wait
## (seconds), force.

const _GROUP_RADIUS: float = 4.0
const _NEAREST: float = 7.0


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var here: Vector3 = player.global_position
	var target: Vector3 = Targeting.densest(self, here, value("distance", 14.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var way: Vector3 = RiftSpots.flat(target - here).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var place: Vector3 = _find_place(horde, here, way)
	if not place.is_finite():
		return false
	var shadow: DuelShadow = DuelShadow.new()
	shadow.ability = self
	shadow.half_width = scaled_area(value("width", 2.5)) * 0.5
	shadow.seconds = value("wait", 6.0) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(shadow)
	shadow.appear(place, -way)
	return true


## As far out as the room allows, with a clear way between the two.
func _find_place(horde: HordeSim, here: Vector3, way: Vector3) -> Vector3:
	var distance: float = value("distance", 14.0)
	while distance >= _NEAREST:
		var place: Vector3 = here + way * distance
		if RiftSpots.is_open(horde, place) and horde.nav.has_clear_line(here, place):
			return RiftSpots.on_floor(horde, place)
		distance -= 1.0
	return Vector3.INF
