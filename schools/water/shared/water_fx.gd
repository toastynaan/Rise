class_name WaterFx
extends RefCounted
## Whole splashes, made of the lobes of WaterLobes and the loose pieces of WaterShed.
## Visual only.
##
##   WaterFx.crown(self, place, radius)       lobes lean out all around a place
##   WaterFx.hit(self, place, way, size)      water struck something, flying `way`
##   WaterFx.spray(self, place, way, size)    a few drops, for what flies
##   WaterFx.climb(self, foot, pace)          the same pace, but along the ground

## However big a splash is, it stays lower than a body.
const _MOST_HEIGHT: float = 1.5
const _MOST_WIDTH: float = 3.2
## Seconds that climb() looks ahead.
const _CLIMB_TIME: float = 0.25


static func crown(source: Node, place: Vector3, radius: float, strength: float = 1.0) -> void:
	var lobes: WaterLobes = WaterLobes.of(source)
	var shed: WaterShed = WaterShed.of(source)
	var wide: float = clampf(radius, 0.5, _MOST_WIDTH)
	var count: int = clampi(roundi(5.0 + wide * 2.5), 6, 13)
	var tall: float = minf(0.55 + radius * 0.38, _MOST_HEIGHT) * strength
	var turn: float = randf() * TAU
	for n in count:
		var out: Vector3 = around(turn + TAU * (n + randf_range(-0.25, 0.25)) / count)
		lobes.add(place + out * wide * 0.3, tall * randf_range(0.8, 1.1), tall * randf_range(0.7, 1.2), out * randf_range(0.3, 0.6), 0.42, randf() * 0.04, climb(source, place + out * wide * 0.3, out * wide * 1.5))
		shed.jets.add(place + out * wide * 0.3 + Vector3.UP * 0.2, out * wide * randf_range(2.0, 3.6) + Vector3.UP * randf_range(2.5, 5.0) * strength, randf_range(0.04, 0.075), 0.0, place.y + 0.04)
	for n in count * 2:
		shed.drops.add(place + Vector3.UP * 0.3, around(randf() * TAU) * wide * randf_range(1.0, 4.0) + Vector3.UP * randf_range(2.0, 6.0) * strength, randf_range(0.025, 0.06), 0.0, place.y + 0.04)


static func hit(source: Node, place: Vector3, way: Vector3, size: float = 1.0, is_dark: bool = false) -> void:
	var shed: WaterShed = WaterShed.of(source)
	var ground: float = get_ground(source, place)
	for n in roundi(4.0 * size) + 2:
		shed.get_jets(is_dark).add(place, way * randf_range(1.0, 6.0) + _aside() * 4.5, randf_range(0.035, 0.06) * size, 0.0, ground)
	for n in roundi(7.0 * size) + 2:
		shed.get_drops(is_dark).add(place + _aside() * 0.12, way * randf_range(0.0, 4.0) + _aside() * 4.0, randf_range(0.02, 0.05) * size, 0.0, ground)


static func spray(source: Node, place: Vector3, way: Vector3, size: float, is_dark: bool = false) -> void:
	WaterShed.of(source).get_drops(is_dark).add(place + _aside() * 0.15 * size, way + _aside() * 1.2, randf_range(0.02, 0.045) * size, 0.0, get_ground(source, place))


## A lobe keeps its pace for life. On a slope it would sink in, so it goes up or down
## with the ground that is ahead of it.
static func climb(source: Node, foot: Vector3, pace: Vector3) -> Vector3:
	var horde: HordeSim = HordeSim.find(source)
	var ahead: Vector3 = foot + pace * _CLIMB_TIME
	if horde == null or not horde.nav.is_walkable_at(ahead):
		return pace
	return Vector3(pace.x, (horde.nav.height_at(ahead) - horde.nav.height_at(foot)) / _CLIMB_TIME, pace.z)


static func around(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


static func get_ground(source: Node, place: Vector3) -> float:
	var horde: HordeSim = HordeSim.find(source)
	return horde.nav.height_at(place) + 0.04 if horde != null else -1000.0


static func _aside() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.1), randf_range(-1.0, 1.0))
