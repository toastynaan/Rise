class_name BloodSplash
extends RefCounted
## Whole splashes, made of the loose pieces of BloodShed. Visual only.
##
##   BloodSplash.crown(self, place, radius)     spouts all around, as when something
##                                              heavy drops into blood
##   BloodSplash.hit(self, place, way, size)    a shot went in there, flying `way`
##   BloodSplash.shatter(self, place, way)      hard blood broke

## However big a splash is, its spouts stay lower than a body.
const _MOST_HEIGHT: float = 4.6


static func crown(source: Node, place: Vector3, radius: float, strength: float = 1.0) -> void:
	var shed: BloodShed = BloodShed.of(source)
	var count: int = clampi(roundi(4.0 + radius * 2.2), 5, 13)
	var turn: float = randf() * TAU
	var wide: float = clampf(radius, 0.6, 3.2)
	for n in count:
		var out: Vector3 = _around(turn + TAU * (n + randf_range(-0.25, 0.25)) / count)
		var up: float = minf(2.6 + radius * 0.9, _MOST_HEIGHT) * randf_range(0.75, 1.25)
		shed.jets.add(place + out * wide * 0.25 + Vector3.UP * 0.05, out * wide * randf_range(1.9, 2.8) + Vector3.UP * up, 0.055 * strength * randf_range(0.8, 1.4) * sqrt(wide), 0.0, place.y + 0.04)
	for n in count:
		shed.strings.add(place + Vector3.UP * 0.2, _around(randf() * TAU) * wide * randf_range(1.5, 3.5) + Vector3.UP * randf_range(2.5, 5.5), randf_range(0.03, 0.06), randf() * 0.04, place.y + 0.04)
	for n in count * 2:
		shed.drops.add(place + Vector3.UP * 0.2, _around(randf() * TAU) * wide * randf_range(1.0, 4.0) + Vector3.UP * randf_range(2.0, 6.0), randf_range(0.025, 0.055), 0.0, place.y + 0.04)


static func hit(source: Node, place: Vector3, way: Vector3, size: float = 1.0) -> void:
	var shed: BloodShed = BloodShed.of(source)
	var ground: float = _get_ground(source, place)
	for n in roundi(4.0 * size) + 2:
		var aside: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.3, 1.1), randf_range(-1.0, 1.0))
		shed.strings.add(place + _scatter(size), way * randf_range(1.0, 5.0) + aside * 3.0, randf_range(0.03, 0.055) * size, 0.0, ground)
	for n in roundi(6.0 * size) + 2:
		var aside: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.3), randf_range(-1.0, 1.0))
		shed.drops.add(place + _scatter(size), way * randf_range(0.0, 4.0) + aside * 3.5, randf_range(0.02, 0.05) * size, 0.0, ground)


static func shatter(source: Node, place: Vector3, way: Vector3, count: int = 8, size: float = 0.22) -> void:
	var shed: BloodShed = BloodShed.of(source)
	var ground: float = _get_ground(source, place)
	for n in count:
		var aside: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.1, 1.2), randf_range(-1.0, 1.0))
		shed.shards.add(place + _scatter(size * 4.0), way * randf_range(0.5, 5.0) + aside * 4.0, size * randf_range(0.5, 1.3), 0.0, ground)


## They do not all start in one point, or the first moment looks like a star.
static func _scatter(size: float) -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.16 * size


static func _around(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


static func _get_ground(source: Node, place: Vector3) -> float:
	var horde: HordeSim = HordeSim.find(source)
	return horde.nav.height_at(place) + 0.04 if horde != null else -1000.0
