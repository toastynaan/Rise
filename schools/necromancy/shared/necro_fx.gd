class_name NecroFx
extends RefCounted
## Whole effects in green and black, made of SoulFlames, SoulWisps and the bones of
## BoneBits. Visual only.
##
##   NecroFx.hit(self, place, way, size)        something struck, flying `way`
##   NecroFx.burst(self, ground, radius)        an explosion on the floor
##   NecroFx.smoke(self, ground, size)          someone is gone, or is suddenly there
##   NecroFx.rise(self, ground, size)           something comes out of the floor
##   NecroFx.bones(self, place, count, way)     splinters that fly and lie for a while

## However wide a burst is, its flames stay lower than a body.
const _MOST_HEIGHT: float = 1.35


static func hit(source: Node, place: Vector3, way: Vector3, size: float = 1.0) -> void:
	var flames: SoulFlames = SoulFlames.of(source)
	var flat: Vector3 = way.slide(Vector3.UP).normalized()
	flames.add(place - Vector3.UP * 0.35 * size, 0.62 * size, 0.78 * size, flat * 0.55, 0.24)
	wisps(source, place, way * 3.0, roundi(5.0 * size) + 2, size)


static func burst(source: Node, ground: Vector3, radius: float) -> void:
	var flames: SoulFlames = SoulFlames.of(source)
	var count: int = clampi(roundi(4.0 + radius * 2.6), 6, 13)
	var tall: float = minf(0.6 + radius * 0.34, _MOST_HEIGHT)
	var turn: float = randf() * TAU
	for n in count:
		var out: Vector3 = around(turn + TAU * (n + randf_range(-0.3, 0.3)) / count)
		flames.add(ground + out * radius * 0.25, tall * randf_range(0.6, 0.85), tall * randf_range(0.75, 1.15), out * randf_range(0.35, 0.7), 0.38, randf() * 0.05, out * radius * 1.7)
	wisps(source, ground + Vector3.UP * 0.5, Vector3.UP * 2.0, count * 2, 1.0 + radius * 0.25)


static func smoke(source: Node, ground: Vector3, size: float = 1.0) -> void:
	var flames: SoulFlames = SoulFlames.of(source)
	for n in 4:
		var out: Vector3 = around(TAU * n / 4.0 + randf())
		flames.add(ground + out * 0.22 * size, 0.75 * size, randf_range(1.1, 1.7) * size, out * 0.2, 0.4, n * 0.02, out * 0.7, 1.0)
	wisps(source, ground + Vector3.UP * 0.9 * size, Vector3.UP, 7, size)


static func rise(source: Node, ground: Vector3, size: float = 1.0) -> void:
	var flames: SoulFlames = SoulFlames.of(source)
	for n in 5:
		var out: Vector3 = around(TAU * n / 5.0 + randf() * 0.6)
		flames.add(ground + out * 0.4 * size, 0.42 * size, randf_range(0.5, 0.95) * size, out * 0.35, 0.5, n * 0.04)
	wisps(source, ground + Vector3.UP * 0.2, Vector3.UP * 4.0, 6, size)


static func wisps(source: Node, place: Vector3, way: Vector3, count: int, size: float = 1.0) -> void:
	var batch: SoulWisps = SoulWisps.of(source)
	for n in count:
		batch.add(place + _aside() * 0.15 * size, way * randf_range(0.2, 1.2) + _aside() * 4.2 * size, randf_range(0.03, 0.06) * size)


static func bones(source: Node, place: Vector3, count: int, way: Vector3, size: float = 0.7) -> void:
	var army: ArmySim = ArmySim.find(source)
	if army != null:
		army.bones.chips(place, count, way, size)


static func around(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


static func _aside() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-0.3, 1.0), randf_range(-1.0, 1.0))
