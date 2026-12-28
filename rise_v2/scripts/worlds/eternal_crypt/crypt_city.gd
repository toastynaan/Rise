class_name CryptCity
extends RefCounted
## All of the Eternal Crypt that is not a piece: the stair and the walls of the
## plateau, the quay of the canal, the causeway, the treasury at its end, the
## candles that lead the way, the light from above, and what lies about
## between the plots. The walls around the city are in CryptWalls.

const _CANDLE_GAP: float = 9.5
const _SHAFTS: int = 4


static func build(crypt: EternalCrypt) -> void:
	CryptWalls.build(crypt)
	BronzeGate.build(crypt)
	_add_plateau(crypt)
	_add_stair(crypt)
	_add_quay(crypt)
	_add_causeway(crypt)
	_add_treasury(crypt)
	_light_ways(crypt)
	_strew(crypt)
	crypt.add(WorldMotes.make(crypt.crypt_mood.shaft_color, 46, Vector3(0.15, -0.35, 0.1), 0.05, 1.3, 0.4), "Dust")
	crypt.add(WorldMotes.make(CryptLook.SOUL, 16, Vector3(0.0, 0.5, 0.0), 0.09, 2.4, 1.2), "Wisps")


## Walls with buttresses under the edge of the plateau.
static func _add_plateau(crypt: EternalCrypt) -> void:
	var high: float = CryptLand.PLATEAU
	var half: float = CryptLand.PLATEAU_HALF
	var edge: float = CryptLand.PLATEAU_EDGE
	for side: float in [-1.0, 1.0]:
		var corner: Vector3 = Vector3(side * (half + 0.8), high, edge - 0.8)
		crypt.stones.add_face(corner, Vector3(side * (CryptLand.STAIR_HALF + 1.6), high, edge - 0.8), 15.0, 1.6)
		crypt.stones.add_face(corner, Vector3(side * (half + 0.8), high, 90.0), 15.0, 1.6)
		crypt.stones.add_face(Vector3(side * (half + 0.8), high, 102.5), Vector3(side * (half + 0.8), high, 118.0), 15.0, 1.6)
		for n in 3:
			var x: float = side * lerpf(CryptLand.STAIR_HALF + 3.2, half, n * 0.5)
			crypt.stones.add(Vector3(x, high * 0.5 - 0.6, edge - 2.1), Vector3(1.9, high + 1.0, 1.7))
			crypt.stones.add(Vector3(x, high * 0.25, edge - 3.2), Vector3(1.9, high * 0.55, 2.0))
		crypt.props.add_candles(Vector2(side * 9.0, edge + 2.2), 1.6)
		crypt.props.add_candles(Vector2(side * 15.0, edge + 1.6), 1.3)


## Steps on both sides of a smooth way down the middle, and high sides that
## carry kings.
static func _add_stair(crypt: EternalCrypt) -> void:
	var top: Vector3 = Vector3(0.0, CryptLand.PLATEAU, CryptLand.PLATEAU_EDGE)
	var foot: Vector3 = Vector3(0.0, crypt.land.get_avenue_height(CryptLand.STAIR_FOOT), CryptLand.STAIR_FOOT)
	var steps: StoneSet = StoneSet.new()
	var count: int = 62
	for n in count:
		var place: Vector3 = top.lerp(foot, (n + 0.5) / count)
		for side: float in [-1.0, 1.0]:
			steps.add(place + Vector3(side * 7.9, -0.16, 0.0), Vector3(6.0, 0.36, 0.62), Basis.IDENTITY, false)
	steps.finish(crypt, "Steps", CryptLook.get_stone())
	for side: float in [-1.0, 1.0]:
		var out: Vector3 = Vector3(side * (CryptLand.STAIR_HALF + 0.9), 0.0, 0.0)
		crypt.stones.add_face(top + out + Vector3.UP * 0.9, foot + out + Vector3.UP * 0.9, 9.0, 1.8)
		for n in 3:
			var place: Vector3 = top.lerp(foot, 0.16 + 0.36 * n) + out * 1.12
			crypt.stones.add(place + Vector3.DOWN * 2.0, Vector3(3.0, 8.4, 3.0))
			var king: Vector2 = Vector2(place.x, place.z)
			crypt.add_tall(KingShapes.get_king(), Vector3(1.9, 6.1, 1.9), king, side * PI * 0.5, CryptLook.get_carved(), 13.0, place.y + 2.2 - crypt.on_ground(king).y, 0.65)


## A low coping along the canal and around the island.
static func _add_quay(crypt: EternalCrypt) -> void:
	var z: float = CryptLand.CANAL_Z
	for side: float in [-1.0, 1.0]:
		var x: float = -118.5
		while x < 118.0:
			var a: Vector2 = Vector2(x, z + side * 3.3)
			var b: Vector2 = Vector2(x + 3.0, z + side * 3.3)
			if absf(x + 1.5) > CryptLand.MOAT + 0.5 and crypt.shape.is_pit(Vector2(x + 1.5, z), 0.0):
				crypt.stones.add_face(crypt.on_ground(a) + Vector3.UP * 0.12, crypt.on_ground(b) + Vector3.UP * 0.12, 7.5, 1.3)
			x += 3.0
	for ring: Array in [[CryptLand.ISLAND + 0.1, 1.9, 26], [CryptLand.MOAT + 0.9, 2.2, 40]]:
		for n in ring[2]:
			var a: Vector2 = Vector2(0.0, z) + Vector2.from_angle(TAU * n / ring[2]) * ring[0]
			var b: Vector2 = Vector2(0.0, z) + Vector2.from_angle(TAU * (n + 1) / ring[2]) * ring[0]
			if absf((a.x + b.x) * 0.5) > 5.4 and absf((a.y + b.y) * 0.5 - z) > 0.0:
				var is_canal: bool = ring[0] > CryptLand.MOAT and absf((a.y + b.y) * 0.5 - z) < 3.4
				if not is_canal:
					crypt.stones.add_face(crypt.on_ground(a) + Vector3.UP * 0.12, crypt.on_ground(b) + Vector3.UP * 0.12, 7.5, ring[1])


static func _add_causeway(crypt: EternalCrypt) -> void:
	for part in crypt.land.get_causeway_parts():
		var from: Vector3 = part[0]
		var to: Vector3 = part[1]
		var out: Vector3 = (to - from).cross(Vector3.UP).normalized() * (CryptLand.CAUSEWAY_HALF + 1.4)
		for side: float in [-1.0, 1.0]:
			crypt.stones.add_face(from + out * side, to + out * side, 14.0, 2.6)
		# The broken ends, where the bridge has fallen.
		for end: Vector3 in [from, to]:
			crypt.stones.add_face(end - out * 1.2, end + out * 1.2, 13.0, 1.6)
		var middle: Vector3 = (from + to) * 0.5
		crypt.props.add_candles(Vector2(middle.x + out.x * 0.7, middle.z + out.z * 0.7), 1.2)
		crypt.shape.paint_line(WorldShape.PATH, Vector2(from.x, from.z), Vector2(to.x, to.z), 2.6, 3.6)


## The great chest at the end of the causeway. On foot one needs a key.
static func _add_treasury(crypt: EternalCrypt) -> void:
	var at: Vector2 = crypt.land.get_treasury()
	var side: float = crypt.land.side
	var high: float = CryptLand.TREASURY_HEIGHT
	for n in 18:
		var a: Vector2 = at + Vector2.from_angle(TAU * n / 18.0) * (CryptLand.TREASURY_RADIUS + 1.2)
		var b: Vector2 = at + Vector2.from_angle(TAU * (n + 1) / 18.0) * (CryptLand.TREASURY_RADIUS + 1.2)
		var middle: Vector2 = (a + b) * 0.5
		# Open to the causeway, and to the ramp.
		if crypt.shape.get_height(at + (middle - at) * 1.16) < high - 1.0:
			crypt.stones.add_face(Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), 9.0, 2.4)
	var arch: ChestArch = ChestArch.new()
	arch.is_great = true
	crypt.put(crypt.add(arch, "GreatArch"), at, side * PI * 0.25)
	crypt.add_chest(at)
	for n in 5:
		var out: Vector2 = Vector2.from_angle(TAU * n / 5.0 + 0.4) * 6.8
		crypt.props.add_candles(at + out, 1.3)
		crypt.props.add(CryptProps.Kind.URN, at + out * 1.16, 0.0, crypt.dice, 1.2)
	var foot: Vector2 = crypt.land.get_treasury_foot()
	var top: Vector2 = Vector2(at.x - side * 7.0, at.y - 8.0)
	var way: Vector2 = (foot - top).normalized()
	var gate_at: Vector2 = foot - way * 2.6
	var yaw: float = atan2(-way.x, -way.y)
	crypt.add_gate("seal_gate", gate_at, "King's Seal", WorldGate.KEY_ONLY, yaw).set("color", CryptLook.CANDLE)
	for flank: float in [-1.0, 1.0]:
		var line: Vector2 = way.orthogonal() * flank * 3.9
		crypt.stones.add_face(crypt.on_ground(top + line * 0.98) + Vector3.UP * 2.6, crypt.on_ground(foot + line - way * 1.0) + Vector3.UP * 4.4, 9.0, 1.5)
		crypt.props.add_candles(foot + line * 1.25 + way * 1.2, 1.3)


## Candles along the avenue, the wide ramp and the lanes, so that light always
## leads on.
static func _light_ways(crypt: EternalCrypt) -> void:
	var z: float = 45.0
	while z > -50.0:
		for side: float in [-1.0, 1.0]:
			if absf(z - CryptLand.CANAL_Z) > 9.0 and crypt.dice.randf() < 0.75:
				crypt.props.add_candles(Vector2(side * crypt.dice.randf_range(6.6, 7.6), z), crypt.dice.randf_range(0.9, 1.3))
		z -= _CANDLE_GAP * 0.5
	for n in CryptLand.RAMP.size():
		var place: Vector3 = crypt.land.to_side(CryptLand.RAMP[n], -crypt.land.side)
		crypt.props.add_candles(Vector2(place.x - crypt.land.side * 5.0, place.z + 2.0), 1.2)
	# None on the avenue: the vault door must be seen from the arrival.
	for side: float in [-1.0, 1.0]:
		CryptLight.add_shaft(crypt, Vector2(side * 30.0, 14.0), 3.6)
	for at in crypt.scatter(_SHAFTS, 44.0, 0.1):
		if absf(at.x) > 26.0:
			CryptLight.add_shaft(crypt, at, crypt.dice.randf_range(2.6, 4.4))


## What lies about between the plots, and the balls of stone above the slopes.
static func _strew(crypt: EternalCrypt) -> void:
	var kinds: Array[CryptProps.Kind] = [CryptProps.Kind.STONE, CryptProps.Kind.CROSS, CryptProps.Kind.NEEDLE, CryptProps.Kind.URN, CryptProps.Kind.BONES, CryptProps.Kind.SKULLS]
	for at in crypt.scatter(190, 5.0, 0.9):
		crypt.props.add(kinds[crypt.dice.randi_range(0, kinds.size() - 1)], at, crypt.dice.randf_range(-0.3, 0.3), crypt.dice)
	for at in crypt.scatter(12, 26.0, 2.2):
		crypt.add_sarcophagus(at, crypt.dice.randi_range(0, 3) * PI * 0.5)
	for side: float in [-1.0, 1.0]:
		crypt.add_boulder(Vector2(side * 8.4, 23.5))
		crypt.add_boulder(Vector2(side * 18.5, 99.0))
	for n in 10:
		var out: Vector2 = Vector2.from_angle(TAU * (n + 0.5) / 10.0) * 21.0
		if absf(out.x) > 7.5:
			var size: Vector3 = Vector3(1.7, 7.5, 1.7)
			crypt.add_tall(CryptShapes.get_pillar(size, n % 3 != 0), size, crypt.guardian_at + out, 0.0, CryptLook.get_weak_stone(), 12.0)
