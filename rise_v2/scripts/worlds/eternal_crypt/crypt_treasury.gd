class_name CryptTreasury
extends RefCounted
## The great chest at the end of the causeway. A high wall with spikes stands
## around it. It is open only where the last jump lands, over a pool of souls,
## and at the foot of its ramp, where the King's Seal asks for a key.

## So high that nobody climbs or jumps over it.
const _WALL: float = 3.6
const _SIDES: int = 20
const _RING: float = CryptLand.TREASURY_RADIUS + 1.2


static func build(crypt: EternalCrypt) -> void:
	var at: Vector2 = crypt.land.get_treasury()
	_add_ring(crypt, at)
	_add_ramp(crypt, at)
	var arch: ChestArch = ChestArch.new()
	arch.is_great = true
	crypt.put(crypt.add(arch, "GreatArch"), at, crypt.land.side * PI * 0.25)
	crypt.add_chest(at)
	for n in 5:
		var out: Vector2 = Vector2.from_angle(TAU * n / 5.0 + 0.4) * 6.8
		crypt.props.add_candles(at + out, 1.3)
		crypt.props.add(CryptProps.Kind.URN, at + out * 1.16, 0.0, crypt.dice, 1.2)


static func _add_ring(crypt: EternalCrypt, at: Vector2) -> void:
	var high: float = CryptLand.TREASURY_HEIGHT
	var spikes: Array[Transform3D] = []
	for n in _SIDES:
		var a: Vector2 = at + Vector2.from_angle(TAU * n / _SIDES) * _RING
		var b: Vector2 = at + Vector2.from_angle(TAU * (n + 1) / _SIDES) * _RING
		if _is_open(crypt, (a + b) * 0.5):
			# Only the edge of the floor.
			crypt.stones.add_face(Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), 11.0, 2.4)
			continue
		crypt.stones.add_face(Vector3(a.x, high + _WALL, a.y), Vector3(b.x, high + _WALL, b.y), 11.0, 1.8)
		for place: Vector2 in [a, a.lerp(b, 0.5)]:
			spikes.append(Transform3D(Basis.IDENTITY, Vector3(place.x, high + _WALL - 0.1, place.y)))
	crypt.add_batch(CryptShapes.get_made("treasury spike", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.2, 0.0), Vector3(1.0, 0.4, 1.0))
		blocks.add_spike(Vector3.UP * 0.4, 0.42, 1.9)), CryptLook.get_iron(), spikes)


## True where the last jump lands, and where the ramp comes in.
static func _is_open(crypt: EternalCrypt, place: Vector2) -> bool:
	var lip: Vector3 = crypt.land.to_side(CryptLand.CAUSEWAY[-1], crypt.land.side)
	if place.distance_to(Vector2(lip.x, lip.z)) < 4.2:
		return true
	return Geometry2D.get_closest_point_to_segment(place, crypt.land.get_treasury(), crypt.land.get_treasury_foot()).distance_to(place) < 3.4


static func _add_ramp(crypt: EternalCrypt, at: Vector2) -> void:
	var side: float = crypt.land.side
	var foot: Vector2 = crypt.land.get_treasury_foot()
	var top: Vector2 = Vector2(at.x - side * 7.0, at.y - 8.0)
	var way: Vector2 = (foot - top).normalized()
	var yaw: float = atan2(-way.x, -way.y)
	crypt.add_gate("seal_gate", foot - way * 2.6, "King's Seal", WorldGate.KEY_ONLY, yaw).set("color", CryptLook.CANDLE)
	for flank: float in [-1.0, 1.0]:
		var line: Vector2 = way.orthogonal() * flank * 3.9
		crypt.stones.add_face(crypt.on_ground(top + line * 0.9) + Vector3.UP * _WALL, crypt.on_ground(foot + line - way * 1.0) + Vector3.UP * 4.8, 11.0, 1.6)
		crypt.props.add_candles(foot + line * 1.25 + way * 1.2, 1.3)
