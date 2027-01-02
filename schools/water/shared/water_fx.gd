class_name WaterFx
extends RefCounted
## Whole splashes, made of the sheets of WaterSheet and the loose pieces of WaterShed.
## Visual only.
##
##   WaterFx.crown(self, place, radius)       a crown of water opens around a place
##   WaterFx.hit(self, place, way, size)      water struck something, flying `way`
##   WaterFx.spray(self, place, way, size)    a few drops, for what flies

## However big a splash is, it stays lower than a body.
const _MOST_HEIGHT: float = 1.5
const _MOST_WIDTH: float = 3.2


static func crown(source: Node, place: Vector3, radius: float, strength: float = 1.0) -> void:
	var wide: float = clampf(radius, 0.4, _MOST_WIDTH)
	var tall: float = minf(0.5 + radius * 0.42, _MOST_HEIGHT) * strength
	WaterSheet.crown(source, place, wide, tall, 0.5 + 0.05 * wide)
	var drops: ShedBatch = WaterShed.of(source).drops
	for n in roundi(8.0 + wide * 5.0):
		var out: Vector3 = around(randf() * TAU)
		drops.add(place + out * wide * 0.4 + Vector3.UP * tall * 0.5, out * wide * randf_range(0.8, 2.6) + Vector3.UP * randf_range(1.5, 5.0) * strength, randf_range(0.02, 0.055), randf() * 0.08, place.y + 0.04)


static func hit(source: Node, place: Vector3, way: Vector3, size: float = 1.0, is_dark: bool = false) -> void:
	WaterSheet.burst(source, place, way, 0.45 * size, is_dark)
	var shed: WaterShed = WaterShed.of(source)
	var ground: float = get_ground(source, place)
	for n in roundi(6.0 * size) + 2:
		shed.get_drops(is_dark).add(place + _aside() * 0.12, way * randf_range(0.0, 4.0) + _aside() * 4.0, randf_range(0.015, 0.045) * size, 0.0, ground)


static func spray(source: Node, place: Vector3, way: Vector3, size: float, is_dark: bool = false) -> void:
	WaterShed.of(source).get_drops(is_dark).add(place + _aside() * 0.15 * size, way + _aside() * 1.2, randf_range(0.015, 0.04) * size, 0.0, get_ground(source, place))


static func around(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


static func get_ground(source: Node, place: Vector3) -> float:
	var horde: HordeSim = HordeSim.find(source)
	return horde.nav.height_at(place) + 0.04 if horde != null else -1000.0


static func _aside() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.1), randf_range(-1.0, 1.0))
