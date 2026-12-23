extends Ability
## Pendulum (Cold Steel: Frost + Blade). A blade of ice as long as the room
## is high swings across the chamber a few times, always over the same ten
## meters. The first swing cuts and Chills. The next finds them white. It
## hangs ahead of the player, never behind. See PendulumBlade.
##
## Values read from the data file: damage, cooldown, swings, length (of the
## path on the floor), width (half of it).

const _FORCE: float = 3.0
const _CHILL_TIME: float = 3.0
## Places it may hang at, in meters ahead of the player.
const _DISTANCES: Array[float] = [6.0, 8.0, 10.0]
const _FEWEST: int = 1


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = ahead.cross(Vector3.UP)
	var half: float = value("length", 10.0) * 0.5
	var best: float = INF
	var most: int = 0
	for distance in _DISTANCES:
		var middle: Vector3 = player.global_position + ahead * distance
		if not horde.nav.is_walkable_at(middle):
			break
		var count: int = _count(horde, middle - side * half, middle + side * half)
		if count > most:
			most = count
			best = distance
	if most < _FEWEST:
		return false
	var blade: PendulumBlade = PendulumBlade.new()
	blade.ability = self
	blade.middle = player.global_position + ahead * best
	blade.middle.y = horde.nav.height_at(blade.middle)
	blade.side = side
	blade.half_length = half
	blade.half_width = scaled_area(value("width", 0.9))
	blade.swings = int(value("swings", 3.0))
	blade.hit = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	blade.hit.status = Status.Kind.CHILLED
	blade.hit.status_time = _CHILL_TIME
	blade.hit.status_power = 0.4
	Level.of(self).add_child(blade)
	return true


func _count(horde: HordeSim, from: Vector3, to: Vector3) -> int:
	var count: int = 0
	for index in horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5):
		if Hits.distance_to_line(horde.get_agent_position(index), from, to) < 1.5:
			count += 1
	for boss in Hits.get_big_enemies(self):
		if Hits.distance_to_line(boss.global_position, from, to) < 1.5 + boss.radius:
			count += 5
	return count
