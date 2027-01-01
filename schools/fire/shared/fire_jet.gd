class_name FireJet
extends RefCounted
## A jet of fire that shoots out of the ground: narrow, tall and short. A few low
## flames spread at its foot, and sparks fly up with it. Visual only.
##
##   FireJet.shoot(self, place, radius, height, seconds)

const _SIDE_JETS: int = 3
const _FOOT_FLAMES: int = 6
const _ROPES: int = 9
const _FLECKS: int = 16
## The fire streams up this much faster than in a fire that burns calmly.
const _HASTE: float = 3.2
const _DIES_IN: float = 0.35


static func shoot(source: Node, place: Vector3, radius: float, height: float, seconds: float) -> void:
	var batch: FlameBatch = FlameBatch.of(source)
	var shed: FireShed = FireShed.of(source)
	var turn: float = randf() * TAU
	var life: float = seconds + _DIES_IN
	batch.add(place, radius * 0.62, height, Vector3.ZERO, life, 0.0, _HASTE)
	for n in _SIDE_JETS:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _SIDE_JETS)
		batch.add(place + out * radius * 0.35, radius * 0.45, height * randf_range(0.5, 0.75), out * 0.06, life * 0.9, 0.03 * n, _HASTE)
	for n in _FOOT_FLAMES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * (n + randf_range(-0.2, 0.2)) / _FOOT_FLAMES)
		batch.add(place + out * radius * 0.7, radius * 0.4, randf_range(0.6, 1.0), out * 0.6, life * 0.8)
	for n in _ROPES:
		var way: Vector3 = Vector3.UP * randf_range(6.0, 13.0) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.5, 3.5)
		shed.ropes.add(place + Vector3.UP * 0.3, way, randf_range(0.05, 0.1), randf() * seconds * 0.5, place.y + 0.05)
	for n in _FLECKS:
		var way: Vector3 = Vector3.UP * randf_range(4.0, 12.0) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.5, 4.0)
		shed.flecks.add(place + Vector3.UP * 0.3, way, randf_range(0.04, 0.08), randf() * seconds * 0.7, place.y + 0.05)
	BurntGround.scorch(source, place, radius * 2.0, seconds)
