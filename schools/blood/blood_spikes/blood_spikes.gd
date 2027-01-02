extends Ability
## Blood Spikes: spikes of hard blood shoot up under several enemies at once, each
## under one of its own. Reaches enemies behind others, and never misses a slow one.
##
## It is no move of the Blood school. It waits for Bloodstone, the Fusion of Ground
## and Blood, and is not dealt before that exists (`fusion` in its .tres).
##
##   blood_spikes.tres    its numbers, upgrades and forms
##   spike_patch.gd       one thicket: when it rises, whom it hits
##
## Values read from the data file: damage, cooldown, range, spikes (thickets at
## once), radius, size, hoists (1: light enemies hang on them), great (1: the
## toughest enemies first), rooted (Red Roots: how many more rise out of spilled
## blood), shatters (Glass Garden: share of the damage its splinters deal).
##
## Its forms can all be on at the same time.

const _STAYS: float = 0.9
const _GAP: float = 0.045
const _ROOT_SHARE: float = 0.6
const _ROOT_SIZE: float = 0.75


## Extra projectiles are further thickets.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 12.0)
	var own: int = maxi(int(value("spikes", 3.0)), 1)
	var taken: Dictionary = {}
	for n in own + get_extra_count():
		var prey: Prey = Prey.toughest(self, global_position, reach, taken) if is_on("great") else Prey.nearest(self, global_position, reach, taken)
		if prey == null:
			break
		taken[prey.key] = true
		set_share(n, own)
		_raise(prey.get_place(), 1.0, 1.0, n * _GAP)
	shot_share = 1.0
	if taken.is_empty():
		return false
	if value("rooted") >= 1.0:
		_raise_roots(reach, taken.size())
	Sfx.play(&"impact", -5.0)
	return true


## Red Roots: blood that lies on the floor answers, where an enemy stands near it.
func _raise_roots(reach: float, done: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var places: PackedVector3Array = SpilledBlood.of(self).get_places(global_position, reach)
	var left: int = int(value("rooted"))
	var used: PackedVector3Array = PackedVector3Array()
	for place in places:
		if left <= 0:
			return
		if horde.query_circle(place, 1.2).is_empty() or Array(used).any(func(other: Vector3) -> bool: return other.distance_to(place) < 1.6):
			continue
		used.append(place)
		left -= 1
		_raise(place, _ROOT_SHARE, _ROOT_SIZE, (done + used.size()) * _GAP)


func _raise(place: Vector3, share: float, scale_by: float, delay: float) -> void:
	var patch: SpikePatch = SpikePatch.new()
	patch.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 2.0)
	patch.radius = scaled_area(value("radius", 1.0)) * scale_by
	patch.size = value("size", 1.0) * scale_by * sqrt(patch.radius / (value("radius", 1.0) * scale_by))
	patch.stays = _STAYS
	patch.delay = delay
	patch.hoists = is_on("hoists")
	if value("shatters") > 0.0:
		patch.break_hit = make_hit(HitInfo.Kind.CUT, value("damage") * share * value("shatters"), 3.0)
		patch.break_hit.is_secondary = true
		patch.break_radius = patch.radius + 1.2
	place.y = HordeSim.find(self).nav.height_at(place)
	patch.position = place
	Level.of(self).add_child(patch)
