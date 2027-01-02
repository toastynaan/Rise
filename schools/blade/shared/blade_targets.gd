class_name BladeTargets
extends RefCounted
## Whom the swords of a Blade move pick.
##
##   for foe in BladeTargets.nearest(self, global_position, 12.0, 3, 0.8): ...


## Up to `count` enemies, the nearest first. No two stand closer together than
## `gap`, so several swords do not all fall on one spot.
static func nearest(source: Node, origin: Vector3, reach: float, count: int, gap: float) -> Array[Foe]:
	# Each entry is a distance and who stands there.
	var ranked: Array[Array] = []
	for boss in Hits.get_big_enemies(source):
		var far: float = boss.get_flat_distance_to(origin) - boss.radius
		if far <= reach:
			ranked.append([far, Foe.from_boss(boss)])
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle(origin, reach):
			ranked.append([horde.agents.positions[index].distance_to(origin), index])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var found: Array[Foe] = []
	var places: Array[Vector3] = []
	for one in ranked:
		if found.size() >= count:
			break
		var foe: Foe
		if one[1] is Foe:
			foe = one[1]
		else:
			foe = Foe.from_swarm(horde, one[1])
		var place: Vector3 = foe.get_position()
		if places.all(func(other: Vector3) -> bool: return other.distance_to(place) >= gap):
			found.append(foe)
			places.append(place)
	return found


## Up to `count` enemies that a cut from `from` to `to` meets, the first one first.
## For cuts that go through only so many.
static func in_line(source: Node, from: Vector3, to: Vector3, half_width: float, count: int) -> Array[Foe]:
	var way: Vector3 = (to - from).slide(Vector3.UP).normalized()
	# Each entry is how far along the cut it stands, and who it is.
	var ranked: Array[Array] = []
	for boss in Hits.get_big_enemies(source):
		if Hits.distance_to_line(boss.global_position, from, to) <= half_width + boss.radius:
			ranked.append([(boss.global_position - from).dot(way) - boss.radius, Foe.from_boss(boss)])
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5 + half_width):
			var place: Vector3 = horde.get_agent_position(index)
			if Hits.distance_to_line(place, from, to) <= half_width:
				ranked.append([(place - from).dot(way), Foe.from_swarm(horde, index)])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var found: Array[Foe] = []
	for one in ranked.slice(0, count):
		found.append(one[1])
	return found


## Which way a cut that goes `way` should lean, 1 or -1, so that the camera sees
## its broad side and not its edge. It changes nothing about whom it hits.
static func get_seen_side(source: Node, way: Vector3, lean: float) -> float:
	var camera: Camera3D = source.get_viewport().get_camera_3d()
	if camera == null:
		return 1.0
	var view: Vector3 = (camera.global_basis.z).slide(Vector3.UP).normalized()
	var one: float = absf(way.rotated(Vector3.UP, lean).dot(view))
	var two: float = absf(way.rotated(Vector3.UP, -lean).dot(view))
	if absf(one - two) < 0.15:
		return signf(randf() - 0.5)
	return signf(two - one)
