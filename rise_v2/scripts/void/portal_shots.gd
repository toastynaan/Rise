class_name PortalShots
extends RefCounted
## Moves the player's shots through portals, and through walls for the
## Riftwalker's No Walls. Owned by Portals.
##
## A shot that is a node takes part when it joins the group SHOTS and has
##   func pass_portal(place: Vector3, direction: Vector3, more_range: float)
## which puts it at a place, flying a new way. Shards of ice and the arrows
## of dead archers are not nodes and are looked up in their own lists.
##
## A shot that goes in comes out aimed at the enemy nearest to the far
## mouth. It keeps its damage and has the range left that it had. It goes
## through each portal once.

const SHOTS: StringName = &"rift_shots"
const MOST_WALLS: int = 3
const _AIM_REACH: float = 13.0
const _FAN: float = 0.16
const _MOST_COPIES: int = 24
## Meters of flight a shot is given when it leaves a wall.
const _WALL_RANGE: float = 14.0
const _WALL_SKIN: float = 0.6
const _MARCH: float = 0.5
const _LONGEST_MARCH: float = 120.0
## Everything a shot can carry damage in.
const _HITS: Array[StringName] = [&"_hit", &"hit", &"tick_hit", &"end_hit", &"crush_hit", &"fork_hit"]

static var _hit_keys: PackedStringArray = PackedStringArray()

## True while shots leave a wall by the wall opposite. Set by VoidRules.
static var walls_open: bool = false

var _horde: HordeSim
var _portals: Portals
## Where each shot was in the last tick, by instance id.
var _last: Dictionary = {}
## How many walls each shot has been through, by instance id.
var _walls: Dictionary = {}
var _copies_left: int = 0


## The same hit with a share of its damage.
static func copy_hit(hit: HitInfo, share: float) -> HitInfo:
	if _hit_keys.is_empty():
		for entry in hit.get_property_list():
			if int(entry["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_hit_keys.append(entry["name"])
	var copy: HitInfo = HitInfo.new()
	for key in _hit_keys:
		copy.set(key, hit.get(key))
	copy.damage *= share
	copy.impact_damage *= share
	if Status.scales_with_damage(hit.status):
		copy.status_power *= share
	return copy


func _init(horde: HordeSim, portals: Portals) -> void:
	_horde = horde
	_portals = portals


func step() -> void:
	if _portals.all.is_empty() and not walls_open:
		if not _last.is_empty():
			_last.clear()
			_walls.clear()
		return
	_copies_left = _MOST_COPIES
	var now: Dictionary = {}
	for node in _portals.get_tree().get_nodes_in_group(SHOTS):
		if not node.is_queued_for_deletion() and node.is_physics_processing():
			_consider(node, (node as Node3D).global_position, now)
	var shards: FrostShards = _portals.get_tree().get_first_node_in_group(&"frost_shards") as FrostShards
	if shards != null:
		# A copy that Gunport makes is looked at from the next tick on.
		for shard: FrostShard in shards.get_all().duplicate():
			if shard.state == FrostShard.State.FLYING:
				_consider(shard, shard.position, now)
	var army: ArmySim = ArmySim.find(_portals)
	if army != null and army.arrows != null:
		for arrow: DeadArrows.Arrow in army.arrows.get_flying():
			_consider(arrow, arrow.position, now)
	_last = now
	if not _walls.is_empty():
		for key: int in _walls.keys():
			if not now.has(key):
				_walls.erase(key)


func _consider(shot: Object, place: Vector3, now: Dictionary) -> void:
	var key: int = shot.get_instance_id()
	var before: Vector3 = _last.get(key, place)
	now[key] = place
	for portal in _portals.all:
		if portal.trips.has(key) or not portal.is_entered(before, place):
			continue
		portal.trips[key] = true
		_send(shot, portal, place, now)
		return
	if walls_open and before != place:
		_try_wall(shot, key, place, place - before, now)


func _send(shot: Object, portal: Portal, place: Vector3, now: Dictionary) -> void:
	var lift: float = clampf(place.y - _horde.nav.height_at(place), 0.2, 2.0)
	var out: Vector3 = portal.far + Vector3.UP * lift
	var way: Vector3 = portal.far_way
	var target: Vector3 = Targeting.nearest(_portals, portal.far, _AIM_REACH)
	if Targeting.found(target) and RiftSpots.flat_distance(target, portal.far) > 0.2:
		way = RiftSpots.flat(target - portal.far).normalized()
	for n in portal.shot_copies:
		var turn: float = (n - (portal.shot_copies - 1) * 0.5) * _FAN
		var flying: Object = shot
		if n > 0:
			if _copies_left <= 0:
				break
			_copies_left -= 1
			flying = _copy(shot, out, way.rotated(Vector3.UP, turn))
			if flying == null:
				break
			portal.trips[flying.get_instance_id()] = true
		elif portal.shot_share != 1.0:
			_weaken(flying, portal.shot_share)
		_put(flying, out, way.rotated(Vector3.UP, turn), 0.0)
		now[flying.get_instance_id()] = out
	VoidFx.mark(_portals, portal.near)
	VoidFx.mark(_portals, portal.far)


## No Walls. A shot about to hit a wall leaves the wall opposite.
func _try_wall(shot: Object, key: int, place: Vector3, step_taken: Vector3, now: Dictionary) -> void:
	step_taken.y = 0.0
	# A longer step than any shot makes means that it has just jumped.
	if step_taken.length_squared() < 0.0001 or step_taken.length() > 3.0:
		return
	var way: Vector3 = step_taken.normalized()
	if _horde.nav.is_walkable_at(place + step_taken + way * _WALL_SKIN):
		return
	if int(_walls.get(key, 0)) >= MOST_WALLS or not _horde.nav.is_walkable_at(place):
		return
	var spot: Vector3 = place
	var gone: float = 0.0
	while gone < _LONGEST_MARCH and _horde.nav.is_walkable_at(spot - way * _MARCH):
		spot -= way * _MARCH
		gone += _MARCH
	if gone < 3.0:
		return
	# One step clear of the wall behind it.
	spot += way * _MARCH
	spot.y = _horde.nav.height_at(spot) + clampf(place.y - _horde.nav.height_at(place), 0.2, 2.0)
	_walls[key] = int(_walls.get(key, 0)) + 1
	_put(shot, spot, way, _WALL_RANGE)
	now[key] = spot
	VoidFx.mark(_portals, place + Vector3.DOWN)
	VoidFx.mark(_portals, spot + Vector3.DOWN)


func _put(shot: Object, place: Vector3, way: Vector3, more_range: float) -> void:
	if shot is FrostShard:
		var shard: FrostShard = shot
		shard.position = place
		shard.direction = way
		shard.range_left += more_range
	elif shot is DeadArrows.Arrow:
		var target: Vector3 = Targeting.nearest(_portals, place, _AIM_REACH)
		if not Targeting.found(target):
			target = place + way * 6.0
		ArmySim.find(_portals).arrows.redirect(shot, place, target)
	else:
		shot.call(&"pass_portal", place, way, more_range)


func _weaken(shot: Object, share: float) -> void:
	for key in _HITS:
		var hit: HitInfo = shot.get(key) as HitInfo
		if hit != null:
			shot.set(key, copy_hit(hit, share))


## A second shot like this one, already weakened. Null if it cannot be.
func _copy(shot: Object, place: Vector3, way: Vector3) -> Object:
	if shot is FrostShard:
		var shard: FrostShard = shot
		var twin: FrostShard = FrostShards.find(_portals).fly(place, way, shard.hit)
		if twin != null:
			for key: String in ["speed", "range_left", "pierce", "reach", "size", "splits", "sticks", "is_block", "tint"]:
				twin.set(key, shard.get(key))
			twin.passed = shard.passed.duplicate()
		return twin
	if shot is DeadArrows.Arrow:
		return ArmySim.find(_portals).arrows.copy(shot)
	return _copy_node(shot as Node3D, place, way)


func _copy_node(shot: Node3D, place: Vector3, way: Vector3) -> Node3D:
	if shot is LightningBall:
		return null
	var twin: Node3D = (shot.get_script() as GDScript).new() as Node3D
	for entry in shot.get_property_list():
		if int(entry["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(entry["name"]).begins_with("_"):
			twin.set(entry["name"], shot.get(entry["name"]))
	if shot is FlyingSword:
		# Its values are private, and it has no launch() of its own.
		for key: String in ["_distance_left", "_half_width", "_hit"]:
			twin.set(key, shot.get(key))
	Level.of(_portals).add_child(twin)
	if shot is BoltShot or shot is SlashWave:
		twin.call(&"launch", place, way, shot.get(&"_hit"))
	elif shot.has_method(&"launch") and not shot is FlyingSword:
		twin.call(&"launch", place, way)
	if shot.get(&"_travelled") != null:
		twin.set(&"_travelled", shot.get(&"_travelled"))
	return twin
