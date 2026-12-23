extends Ability
## Geyser (Thermal Shock: Fire + Frost). Scalding water bursts out of the
## floor under an enemy that stands in steam. It throws the light ones up and
## spreads the cloud. With nobody in any steam a smaller one bursts under the
## thickest group, throws nobody and leaves a small cloud. See GeyserSpout.
##
## Values read from the data file: damage, cooldown, range, radius, spouts
## (how many at once).

const _FORCE: float = 2.6
const _LIFT: float = 3.0
const _GROUP_RADIUS: float = 3.0
const _PLAIN_SIZE: float = 0.75
## Two spouts of one cast are at least this far apart.
const _APART: float = 2.5


func _activate() -> bool:
	var targets: Array[Vector3] = _find_in_steam(maxi(int(value("spouts", 1.0)), 1))
	for place in targets:
		_open(place, true)
	if not targets.is_empty():
		return true
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 14.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	_open(target, false)
	return true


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


func _open(place: Vector3, is_in_steam: bool) -> void:
	var spout: GeyserSpout = GeyserSpout.new()
	spout.radius = scaled_area(value("radius", 1.7)) * (1.0 if is_in_steam else _PLAIN_SIZE)
	spout.spreads = is_in_steam
	spout.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	spout.hit.lift = _LIFT
	spout.hit.throws = is_in_steam
	spout.hit.impact_damage = spout.hit.damage * 0.5
	spout.open(self, place)
