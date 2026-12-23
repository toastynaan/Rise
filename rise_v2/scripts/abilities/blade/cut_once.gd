class_name CutOnce
extends RefCounted
## Cuts that reach each enemy only once, however long they last. For blades
## that hang, fly or sweep through a crowd over many ticks.
##
##   var cuts: CutOnce = CutOnce.new()
##   cuts.strip(self, from, to, 0.8, hit, direction)   # every tick
##
## With `again_after` set, an enemy can be cut again after that many
## seconds. Hits reaches the swarm and bosses, and so does this.

var again_after: float = INF

## The tick each enemy was last cut on. A swarm enemy is known by its
## serial and a boss by its instance id, made negative.
var _cut_ticks: Dictionary = {}


## Cuts everything near the line from `from` to `to` that has not been cut
## yet. Returns how many were. `limit` caps that number. With no `hit` the
## enemies are only written down as cut.
func strip(source: Node, from: Vector3, to: Vector3, half_width: float, hit: HitInfo, push: Vector3, limit: int = 1000) -> int:
	var count: int = 0
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		var reach: float = from.distance_to(to) * 0.5 + half_width
		for index in horde.query_circle((from + to) * 0.5, reach):
			if count >= limit:
				return count
			if Hits.distance_to_line(horde.get_agent_position(index), from, to) <= half_width and _claim(horde.agents.serials[index]):
				if hit != null:
					horde.damage_agent(index, hit, push)
				count += 1
	for enemy in Hits.get_big_enemies(source):
		if count < limit and Hits.distance_to_line(enemy.global_position, from, to) <= half_width + enemy.radius and _claim(-enemy.get_instance_id()):
			if hit != null:
				enemy.take_hit(hit, push)
			count += 1
	if Portals.gate != null and hit != null and limit > 0:
		Portals.echo_circle(source, (from + to) * 0.5, half_width + from.distance_to(to) * 0.5, hit)
	return count


## Cuts everything whose distance from `center` lies between the two radii,
## pushing it outward.
func ring(source: Node, center: Vector3, inner: float, outer: float, hit: HitInfo) -> int:
	var count: int = 0
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle(center, outer):
			var away: Vector3 = _flat(horde.get_agent_position(index) - center)
			if away.length() >= inner and _claim(horde.agents.serials[index]):
				horde.damage_agent(index, hit, away.normalized())
				count += 1
	for enemy in Hits.get_big_enemies(source):
		var away: Vector3 = _flat(enemy.global_position - center)
		if away.length() <= outer + enemy.radius and away.length() >= inner - enemy.radius and _claim(-enemy.get_instance_id()):
			enemy.take_hit(hit, away.normalized())
			count += 1
	return count


## Writes an enemy down as cut, without a cut.
func spare(key: int) -> void:
	_cut_ticks[key] = Engine.get_physics_frames()


func forget() -> void:
	_cut_ticks.clear()


## True if the enemy with this key cannot be cut again yet.
func was_cut(key: int) -> bool:
	if not _cut_ticks.has(key):
		return false
	return Engine.get_physics_frames() - int(_cut_ticks[key]) < again_after * Engine.physics_ticks_per_second


## The keys of the enemies that cannot be cut again yet.
func get_cut() -> Dictionary:
	var keys: Dictionary = {}
	for key: int in _cut_ticks:
		if was_cut(key):
			keys[key] = true
	return keys


## True if the enemy may be cut now. It is then written down.
func _claim(key: int) -> bool:
	if was_cut(key):
		return false
	_cut_ticks[key] = Engine.get_physics_frames()
	return true


func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
