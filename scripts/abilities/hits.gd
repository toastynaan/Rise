class_name Hits
extends RefCounted
## How player attacks deal damage. It reaches both kinds of enemy: the
## swarm (HordeSim) and bosses (BigEnemy nodes).
##
## Two things hit the swarm without it, because they need their own
## rules: SlashWave (a hit limit) and WallChunk (swarm only).
##
## An ability builds a HitInfo with PlayerOffense.make_hit() and passes it
## to one of the functions here.


## A blunt area hit at least this hard also throws the ragdolls it reaches.
const _DEAD_FORCE: float = 8.0
## An arc reaches everyone this close, also behind.
const _ARC_CORE: float = 1.0


## Hits everything within `radius` of `center`. Swarm enemies are pushed
## away from the centre. Returns how many enemies were hit.
static func circle(source: Node, center: Vector3, radius: float, hit: HitInfo) -> int:
	var count: int = 0
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		count = horde.damage_circle(center, radius, hit)
	for enemy in get_big_enemies(source):
		var offset: Vector3 = enemy.global_position - center
		offset.y = 0.0
		if offset.length() <= radius + enemy.radius:
			enemy.take_hit(hit, offset.normalized())
			count += 1
	if Portals.gate != null:
		Portals.echo_circle(source, center, radius, hit)
	if hit.school == Schools.School.FIRE:
		HellfireRule.touch(source, center, radius)
		ThermalShockRule.touch(source, center, radius)
		RiftfireRule.touch(source, center, radius, hit)
	if hit.kind == HitInfo.Kind.BLUNT and hit.force >= _DEAD_FORCE:
		var gore: DeathDirector = DeathDirector.find(source)
		if gore != null:
			gore.push_dead(center, radius, hit.force * 0.6)
	return count


## Hits everything within `radius` of `center` that lies within `half_angle`
## radians of `way`, pushing it outward. Returns how many enemies were hit.
static func arc(source: Node, center: Vector3, way: Vector3, radius: float, half_angle: float, hit: HitInfo) -> int:
	var count: int = 0
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle(center, radius):
			var offset: Vector3 = (horde.get_agent_position(index) - center).slide(Vector3.UP)
			if offset.length() < _ARC_CORE or offset.angle_to(way) <= half_angle:
				horde.damage_agent(index, hit, offset.normalized())
				count += 1
	for enemy in get_big_enemies(source):
		var gap: Vector3 = (enemy.global_position - center).slide(Vector3.UP)
		if gap.length() <= radius + enemy.radius and gap.angle_to(way) <= half_angle:
			enemy.take_hit(hit, gap.normalized())
			count += 1
	return count


## Hits everything within `half_width` of the line from `from` to `to`,
## pushing swarm enemies along `push`. Returns how many enemies were hit.
static func strip(source: Node, from: Vector3, to: Vector3, half_width: float, hit: HitInfo, push: Vector3) -> int:
	var count: int = 0
	var middle: Vector3 = (from + to) * 0.5
	var reach: float = from.distance_to(to) * 0.5 + half_width
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle(middle, reach):
			if distance_to_line(horde.get_agent_position(index), from, to) <= half_width:
				horde.damage_agent(index, hit, push)
				count += 1
	for enemy in get_big_enemies(source):
		if distance_to_line(enemy.global_position, from, to) <= half_width + enemy.radius:
			enemy.take_hit(hit, push)
			count += 1
	return count


## Flat distance from a point to the nearest point of a line segment.
static func distance_to_line(point: Vector3, from: Vector3, to: Vector3) -> float:
	var line: Vector2 = Vector2(to.x - from.x, to.z - from.z)
	var offset: Vector2 = Vector2(point.x - from.x, point.z - from.z)
	var along: float = 0.0
	if line.length_squared() > 0.0001:
		along = clampf(offset.dot(line) / line.length_squared(), 0.0, 1.0)
	return offset.distance_to(line * along)


## Every living boss in the level.
static func get_big_enemies(source: Node) -> Array[BigEnemy]:
	var result: Array[BigEnemy] = []
	for node in source.get_tree().get_nodes_in_group(BigEnemy.GROUP):
		var enemy: BigEnemy = node as BigEnemy
		if enemy != null and enemy.is_alive():
			result.append(enemy)
	return result
