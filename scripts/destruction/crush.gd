class_name Crush
extends RefCounted
## What heavy things do to those they land on or roll over: a share of an
## enemy's full health, so that a falling tree matters on every floor.
## It never touches the player.
##
##   Crush.line(self, from, to, 1.5, 0.4, &"falling_tree")

## The least damage, for the weakest enemies.
const _LEAST: float = 60.0
## Heavy enemies and bosses take this much for a share of 1.
const _BOSS_DAMAGE: float = 300.0
## Enemies higher or lower than this are missed.
const _TALL: float = 2.6


## Hits everyone within `half_width` of the line between two places. Who is
## in `seen` is left out, and who is hit is written into it. Returns how many
## were hit.
static func line(source: Node, from: Vector3, to: Vector3, half_width: float, share: float, cause: StringName, seen: Dictionary = {}, force: float = 4.0) -> int:
	var count: int = 0
	var way: Vector3 = (to - from).slide(Vector3.UP).normalized()
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		var agents: HordeAgents = horde.agents
		for index in horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5 + half_width):
			var serial: int = agents.serials[index]
			if seen.has(serial) or not _is_under(horde.get_agent_position(index), from, to, half_width):
				continue
			seen[serial] = true
			horde.damage_agent(index, _make_hit(maxf(agents.max_healths[index] * share, _LEAST), force, cause), way)
			count += 1
	for enemy in Hits.get_big_enemies(source):
		var key: int = -enemy.get_instance_id()
		if not seen.has(key) and _is_under(enemy.global_position, from, to, half_width + enemy.radius):
			seen[key] = true
			enemy.take_hit(_make_hit(_BOSS_DAMAGE * share, force, cause), way)
			count += 1
	return count


static func _is_under(place: Vector3, from: Vector3, to: Vector3, half_width: float) -> bool:
	var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(place, from, to)
	return absf(nearest.y - place.y) < _TALL and (nearest - place).slide(Vector3.UP).length() < half_width


static func _make_hit(damage: float, force: float, cause: StringName) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = damage
	hit.force = force
	hit.is_secondary = true
	hit.source = cause
	return hit
