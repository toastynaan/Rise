class_name FireburstLook
extends RefCounted
## What one sees when a Fireburst goes off: a star. Flames shoot out on all
## sides, and many thin sparks fly past them. In the middle is the blast
## that all of Fire shares, kept small. Visual only.
##
##   FireburstLook.play(self, place, radius)

const _FLAMES: int = 7
const _STREAKS: int = 30
const _STREAK_SPEED: float = 17.0
const _CHEST: float = 0.9


static func play(source: Node, place: Vector3, radius: float) -> void:
	var size: float = clampf(radius / 1.7, 0.6, 2.2)
	FireBlast.play(source, place + Vector3.UP * _CHEST, Vector3.ZERO, radius * 0.62)
	var batch: FlameBatch = FlameBatch.of(source)
	var turn: float = randf() * TAU
	for n in _FLAMES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _FLAMES)
		var long: float = radius * (1.0 if n % 2 == 0 else 0.62) * randf_range(0.9, 1.15)
		batch.add(place + out * long * 0.35, 0.42 * size, long * 0.8, out * 0.7, 0.36)
	var shed: FireShed = FireShed.of(source)
	for n in _STREAKS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _STREAKS + randf() * 0.2)
		way = (way + Vector3.UP * randf_range(-0.05, 1.1)).normalized()
		shed.ropes.add(place + Vector3.UP * _CHEST, way * _STREAK_SPEED * size * randf_range(0.7, 1.3), randf_range(0.05, 0.085) * size, 0.0, place.y + 0.05)
