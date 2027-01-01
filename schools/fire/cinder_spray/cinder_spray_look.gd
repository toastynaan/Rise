class_name CinderSprayLook
extends RefCounted
## How Cinder Spray looks: cinders that shoot out in a cone with a short fan of
## flames behind them, and the stream of Furnace Mouth. Visual only.
##
##   CinderSprayLook.spray(self, way, reach, half_angle)
##   CinderSprayLook.pour(self, way, reach, half_angle, delta)    every tick

const _ROPES: int = 28
const _FLECKS: int = 34
const _FLAMES: int = 16
## The flames lie almost flat: this far ahead for each meter up.
const _LEAN: float = 2.3
const _SOOT: float = 0.75
const _CHEST: float = 0.85
## How far the air lets a cinder fly for each m/s it starts with.
const _CARRIES: float = 0.16
## Of the stream, each second.
const _POURED_FLAMES: float = 46.0
const _POURED_ROPES: float = 50.0


static func spray(source: Node3D, way: Vector3, reach: float, half_angle: float) -> void:
	var shed: FireShed = FireShed.of(source)
	var batch: FlameBatch = FlameBatch.of(source)
	var place: Vector3 = source.global_position
	var mouth: Vector3 = place + way * 0.6 + Vector3.UP * _CHEST
	for n in _ROPES:
		# Evenly spread over the cone, so that one sees its edges.
		var aside: float = lerpf(-half_angle, half_angle, (n + randf()) / _ROPES)
		var speed: float = reach / _CARRIES * randf_range(0.4, 0.78)
		shed.ropes.add(mouth, way.rotated(Vector3.UP, aside) * speed + Vector3.UP * randf_range(-0.5, 2.5), randf_range(0.07, 0.12), 0.0, place.y + 0.05)
	for n in _FLECKS:
		var aside: float = randf_range(-half_angle, half_angle)
		shed.flecks.add(mouth, way.rotated(Vector3.UP, aside) * reach / _CARRIES * randf_range(0.25, 0.8) + Vector3.UP * randf_range(-1.0, 3.0), randf_range(0.03, 0.09), 0.0, place.y + 0.05)
	for n in _FLAMES:
		# Two rows: short tongues at the hand, long ones that reach the edge.
		var along: float = 0.12 if n % 3 == 0 else 0.5
		var out: Vector3 = way.rotated(Vector3.UP, lerpf(-half_angle, half_angle, fmod((n + 0.5) * 0.618, 1.0)))
		var tall: float = reach * lerpf(0.11, 0.17, along) * randf_range(0.85, 1.15)
		batch.add(place + out * reach * along + Vector3.UP * _CHEST * lerpf(0.75, 0.25, along), tall * 0.55, tall, out * _LEAN, 0.26, along * 0.09, 2.6)
	BurntGround.burn(source, place + way * reach * 0.6, _SOOT, 0.25)
	FireLights.offer(source, mouth + way * reach * 0.4, 3.0)


static func pour(source: Node3D, way: Vector3, reach: float, half_angle: float, delta: float) -> void:
	var place: Vector3 = source.global_position
	var mouth: Vector3 = place + way * 0.6 + Vector3.UP * _CHEST
	var batch: FlameBatch = FlameBatch.of(source)
	for n in _count(_POURED_FLAMES * delta):
		var along: float = randf_range(0.05, 0.68)
		var out: Vector3 = way.rotated(Vector3.UP, randf_range(-half_angle, half_angle))
		var tall: float = reach * lerpf(0.08, 0.13, along)
		batch.add(place + out * reach * along + Vector3.UP * _CHEST * lerpf(0.8, 0.2, along), tall * 0.55, tall, out * _LEAN, 0.22, along * 0.08, 2.8)
	for n in _count(_POURED_ROPES * delta):
		var out: Vector3 = way.rotated(Vector3.UP, randf_range(-half_angle, half_angle))
		FireShed.of(source).ropes.add(mouth, out * reach / _CARRIES * randf_range(0.5, 0.8), randf_range(0.05, 0.1), 0.0, place.y + 0.05)
	if Engine.get_physics_frames() % 8 == 0:
		BurntGround.burn(source, place + way * reach * randf_range(0.45, 0.8), _SOOT, 0.3)
	FireLights.offer(source, place + way * reach * 0.5 + Vector3.UP, 2.5)


static func _count(amount: float) -> int:
	return int(amount) + int(randf() < fmod(amount, 1.0))
