class_name FarWave
extends RefCounted
## From Both Sides: when a Severing Slash leaves the player, a second wave at
## half strength comes out of a tear behind the crowd and flies home.
##
##   FarWave.send(self, wave, origin, direction, hit)
##
## `wave` is the first one. The second has its size and its hits.

const _SHARE: float = 0.5
const _BEHIND: float = 2.0
const _NEAREST: float = 4.0
const _STEP: float = 1.0
const _TEAR_HEIGHT: float = 2.2


static func send(source: Node, wave: SlashWave, origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	var horde: HordeSim = HordeSim.find(source)
	var height: float = wave.global_position.y - origin.y
	var distance: float = _find_distance(source, horde, wave, origin, direction)
	if distance < _NEAREST:
		return
	var place: Vector3 = origin + direction * distance
	var second: SlashWave = SlashWave.new()
	second.max_hits = wave.max_hits
	second.free_kills = wave.free_kills
	second.cuts_walls = wave.cuts_walls
	second.leaves_walls = wave.leaves_walls
	second.is_low = wave.is_low
	second.half_width = wave.half_width
	second.grows = wave.grows
	second.school = wave.school
	second.lean = -wave.lean
	second.max_distance = distance
	Level.of(source).add_child(second)
	place.y = horde.nav.glide(Vector3(place.x, wave.global_position.y, place.z), height)
	second.launch(place, -direction, PortalShots.copy_hit(hit, _SHARE))
	SpaceTear.open(source, place + Vector3.UP * maxf(1.0 - height, 0.0), direction, _TEAR_HEIGHT, 0.25)


## Behind the last enemy in the way of the wave, on this side of any wall.
static func _find_distance(source: Node, horde: HordeSim, wave: SlashWave, origin: Vector3, direction: Vector3) -> float:
	var last: float = 0.0
	for foe in LightningTargets.along(source, origin, origin + direction * wave.max_distance, wave.half_width, {}):
		last = maxf(last, RiftSpots.flat(foe.get_position() - origin).dot(direction))
	if last <= 0.0:
		last = wave.max_distance
	var distance: float = maxf(last + _BEHIND, _NEAREST)
	while distance >= _NEAREST:
		var place: Vector3 = origin + direction * distance
		if horde.nav.is_walkable_at(place) and horde.nav.has_clear_line(origin, place):
			return distance
		distance -= _STEP
	return 0.0
