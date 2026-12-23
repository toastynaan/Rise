extends Ability
## Geyser (Thermal Shock: Fire + Frost). Scalding water bursts out of the
## floor under an enemy that stands in steam. It throws the light ones up and
## spreads the cloud. With too few in steam the others burst under the thickest
## group and under anyone else in range, and make steam of their own. See
## GeyserSpout.
##
## Values read from the data file: damage, cooldown, range, radius, spouts
## (how many at once).

const _FORCE: float = 2.6
const _LIFT: float = 3.0
const _GROUP_RADIUS: float = 3.0
## Two spouts of one cast are at least this far apart.
const _APART: float = 2.5


func _activate() -> bool:
	var most: int = maxi(int(value("spouts", 1.0)), 1)
	var targets: Array[Vector3] = _find_in_steam(most)
	_fill_up(targets, most)
	for place in targets:
		_open(place)
	return not targets.is_empty()


## Adds places outside the steam until there are `most`.
func _fill_up(targets: Array[Vector3], most: int) -> void:
	var reach: float = value("range", 14.0)
	var thickest: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if targets.size() < most and Targeting.found(thickest) and _is_apart(thickest, targets):
		targets.append(thickest)
	var horde: HordeSim = HordeSim.find(self)
	var near: PackedInt32Array = horde.query_circle(global_position, reach)
	for n in mini(near.size(), most * 3):
		var place: Vector3 = horde.get_agent_position(near[randi() % near.size()])
		if targets.size() < most and _is_apart(place, targets):
			targets.append(place)


## Enemies inside steam, each from the middle of a crowd if there is one.
func _find_in_steam(most: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var horde: HordeSim = HordeSim.find(self)
	for cloud in SteamClouds.find(self).find_near(global_position, value("range", 14.0)):
		for boss in Hits.get_big_enemies(self):
			if found.size() < most and cloud.covers(boss.global_position, boss.radius) and _is_apart(boss.global_position, found):
				found.append(boss.global_position)
		var inside: PackedInt32Array = horde.query_circle(cloud.position, cloud.radius)
		for n in mini(inside.size(), 6):
			var place: Vector3 = horde.get_agent_position(inside[randi() % inside.size()])
			if found.size() < most and _is_apart(place, found):
				found.append(place)
	return found


func _is_apart(place: Vector3, found: Array[Vector3]) -> bool:
	for other in found:
		if other.distance_to(place) < _APART:
			return false
	return true


func _open(place: Vector3) -> void:
	var spout: GeyserSpout = GeyserSpout.new()
	spout.radius = scaled_area(value("radius", 1.7))
	spout.spreads = true
	spout.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	spout.hit.lift = _LIFT
	spout.hit.throws = true
	spout.hit.impact_damage = spout.hit.damage * 0.5
	spout.open(self, place)
