class_name FirePatches
extends Node3D
## Every patch of burning floor in the level: trails, burning ground,
## Inferno, molten cracks. Fire and its Fusions share it.
##
##   var patch: FirePatch = FirePatches.light(self, place, 1.5, 3.0, hit)
##   var patches: FirePatches = FirePatches.find(self)
##   patches.find_near(place, 8.0)      every burning patch in reach
##   patches.find_nearest(place, 2.0)   the closest one, or null
##   patches.put_out(patch)             it dies down and hurts no more
##   patches.count()                    how many burn
##
## `hit` comes from the ability's make_hit(). An enemy on several patches
## of one ability (the same `hit.source`) is hurt once per beat, not once
## for each patch. The weaker patches of extra projectiles (`is_extra`) are
## counted on their own, so they never take the place of a full hit.
##
## At most CAPACITY burn at once. A new one then takes the place of the one
## that had the least time left. FirePatchesView draws them, and RoundFires those
## that are round.

const CAPACITY: int = 110
## Seconds between two hits of one patch.
const BEAT: float = 0.5
const _GROUP: String = "fire_patches"
const _FORGET_AFTER: float = 20.0

## Every patch being drawn, the dying ones too. Oldest first.
var all: Array[FirePatch] = []

## Who was hurt lately, one CutOnce for each source.
var _touched: Dictionary = {}
var _touched_by_extra: Dictionary = {}
var _forget_wait: float = _FORGET_AFTER


static func find(source: Node) -> FirePatches:
	var patches: FirePatches = source.get_tree().get_first_node_in_group(_GROUP) as FirePatches
	if patches == null:
		patches = FirePatches.new()
		Level.of(source).add_child(patches)
	return patches


## Lights a patch at `place` for `seconds`. Returns null where there is no
## floor. `place` is moved onto the floor.
static func light(source: Node, place: Vector3, radius: float, seconds: float, hit: HitInfo, look: FirePatch.Look = FirePatch.Look.FLAMES) -> FirePatch:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null or not horde.nav.is_walkable_at(place):
		return null
	var patch: FirePatch = FirePatch.new()
	patch.position = Vector3(place.x, horde.nav.height_at(place), place.z)
	patch.radius = radius
	patch.time_left = seconds
	patch.hit = hit
	patch.look = look
	patch.has_crossed = FireCrossing.is_crossed
	if look == FirePatch.Look.ROUND:
		patch.tilt = GroundTilt.get_basis(source, patch.position)
	find(source)._add(patch)
	return patch


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	var view: FirePatchesView = FirePatchesView.new()
	view.patches = self
	add_child(view)
	var round_fires: RoundFires = RoundFires.new()
	round_fires.patches = self
	add_child(round_fires)


func count() -> int:
	var total: int = 0
	for patch in all:
		if patch.is_burning():
			total += 1
	return total


func find_near(place: Vector3, radius: float) -> Array[FirePatch]:
	var result: Array[FirePatch] = []
	for patch in all:
		if patch.is_burning() and patch.covers(place, radius):
			result.append(patch)
	return result


func find_nearest(place: Vector3, radius: float) -> FirePatch:
	var best: FirePatch = null
	var best_distance: float = radius
	for patch in all:
		var distance: float = patch.position.distance_to(place)
		if patch.is_burning() and distance <= best_distance:
			best_distance = distance
			best = patch
	return best


## The patches lit by one ability, by its id.
func find_from(source_id: StringName) -> Array[FirePatch]:
	var result: Array[FirePatch] = []
	for patch in all:
		if patch.is_burning() and patch.hit.source == source_id:
			result.append(patch)
	return result


func put_out(patch: FirePatch) -> void:
	patch.die_down()


## Puts out every patch within `radius`. Returns how many there were.
func put_out_near(place: Vector3, radius: float) -> int:
	var found: Array[FirePatch] = find_near(place, radius)
	for patch in found:
		patch.die_down()
	return found.size()


func _add(patch: FirePatch) -> void:
	if all.size() >= CAPACITY:
		var weakest: int = 0
		for n in all.size():
			if all[n].time_left < all[weakest].time_left:
				weakest = n
		all[weakest].die_down()
		all[weakest].time_left = 0.0
		all.remove_at(weakest)
	all.append(patch)


func _physics_process(delta: float) -> void:
	_forget_wait -= delta
	if _forget_wait <= 0.0:
		_forget_wait = _FORGET_AFTER
		_touched.clear()
		_touched_by_extra.clear()
	for n in range(all.size() - 1, -1, -1):
		var patch: FirePatch = all[n]
		patch.age += delta
		patch.time_left -= delta
		patch.flare = maxf(patch.flare - delta * 1.8, 0.0)
		if patch.time_left <= 0.0:
			all.remove_at(n)
			continue
		patch.wait -= delta
		if patch.wait <= 0.0 and patch.is_burning():
			patch.wait = BEAT
			_burn(patch)


func _burn(patch: FirePatch) -> void:
	var by_source: Dictionary = _touched
	if patch.is_extra:
		by_source = _touched_by_extra
	var touched: CutOnce = by_source.get(patch.hit.source)
	if touched == null:
		touched = CutOnce.new()
		touched.again_after = BEAT * 0.9
		by_source[patch.hit.source] = touched
	touched.strip(self, patch.position, patch.position, patch.radius, patch.hit, Vector3.ZERO)
