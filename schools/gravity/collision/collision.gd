extends Ability
## Collision (Gravity). Yanks enemies from two sides into each other. The crash hurts
## all of them.
##
##   collision.tres   its numbers, upgrades and forms
##   crash.gd         the moment they meet
##
## Values read from the data file: damage (what the crash does to each of them),
## cooldown, count (enemies from each side), sides, radius (how far around the crash
## others are hurt. 0 is nobody), range.
##
## Big enemies and bosses are too heavy to be yanked. Smaller ones fly into them, and
## one that stands alone is hit by air from two sides.

const _YANK_TIME: float = 0.42
## The sides stand at least and at most this far apart. Without the second one it would
## yank somebody from behind the player's back across the whole field.
const _LEAST_GAP: float = 2.5
const _MOST_GAP: float = 9.0
const _MOST: int = 40
## A big enemy in the middle is hurt by what flies into it.
const _BIG_REACH: float = 1.2


## Extra projectiles are further enemies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var near: Array[int] = horde.bodies.force.pick_light(global_position, value("range", 12.0), horde.get_count())
	var big: Array[Foe] = _find_big(horde)
	if near.is_empty():
		return not big.is_empty() and _clap(big[0])
	var anchors: Array[Vector3] = _find_sides(horde, near)
	if anchors.size() < 2 and big.is_empty():
		return false
	var meeting: Vector3 = Vector3.ZERO
	for place in anchors:
		meeting += place / anchors.size()
	var radius: float = scaled_area(value("radius"))
	if anchors.size() < 2:
		meeting = big[0].get_position()
		radius = maxf(radius, _BIG_REACH)
	meeting.y = horde.nav.height_at(meeting)
	_yank(horde, near, anchors, meeting, radius)
	Sfx.play(&"grasp", -3.0)
	return true


## Throws the enemies next to each side's first one at the meeting point.
func _yank(horde: HordeSim, near: Array[int], anchors: Array[Vector3], meeting: Vector3, radius: float) -> void:
	var damage: float = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	var each: int = int(value("count", 1.0)) + get_extra_count()
	var taken: int = 0
	for place in anchors:
		near.sort_custom(func(a: int, b: int) -> bool:
			return _get_place(horde, a).distance_squared_to(place) < _get_place(horde, b).distance_squared_to(place))
		for n in mini(each, near.size()):
			if taken >= _MOST:
				break
			taken += 1
			var index: int = horde.agents.find(near.pop_front())
			var start: Vector3 = horde.get_agent_position(index)
			horde.bodies.force.lob(index, meeting, damage, radius, definition.id, _YANK_TIME)
			AirRings.open(self, start + Vector3.UP, meeting - start, 1.1, 0.35, 0.3, 0.8)
	var crash: Crash = Crash.new()
	crash.wait = _YANK_TIME
	crash.way = (anchors[0] - meeting).slide(Vector3.UP)
	crash.size = maxf(radius, 1.0)
	Level.of(self).add_child(crash)
	crash.global_position = meeting


## The first enemy of each side: the nearest, then always the one that stands furthest
## from those already chosen, but not too far.
func _find_sides(horde: HordeSim, near: Array[int]) -> Array[Vector3]:
	var sides: Array[Vector3] = [_get_place(horde, near[0])]
	while sides.size() < int(value("sides", 2.0)):
		var best: Vector3 = Vector3.INF
		var best_gap: float = _LEAST_GAP
		for serial in near:
			var place: Vector3 = _get_place(horde, serial)
			var gap: float = INF
			for other in sides:
				gap = minf(gap, place.distance_to(other))
			if gap > best_gap and place.distance_to(sides[0]) <= _MOST_GAP:
				best_gap = gap
				best = place
		if not best.is_finite():
			break
		sides.append(best)
	return sides


func _get_place(horde: HordeSim, serial: int) -> Vector3:
	return horde.get_agent_position(horde.agents.find(serial))


## The strongest big enemy in range, if there is one.
func _find_big(horde: HordeSim) -> Array[Foe]:
	return Foe.toughest(self, global_position, value("range", 12.0), 1).filter(func(foe: Foe) -> bool:
		return foe.get_boss() != null or horde.is_agent_heavy(foe.get_index()))


func _clap(foe: Foe) -> bool:
	foe.strike(make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0), Vector3.ZERO)
	Crash.show_at(self, foe.get_position(), player.get_facing_direction().cross(Vector3.UP), 1.3 * foe.get_body_scale())
	return true
