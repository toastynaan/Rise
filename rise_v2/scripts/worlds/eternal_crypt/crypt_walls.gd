class_name CryptWalls
extends RefCounted
## The edge of the city: colossal walls full of graves, row over row, with a
## candle here and there, and four piers that carry the vault. They close off
## the map. Nobody can break or climb them.

const _PANEL: float = 15.0
const _HEIGHT: float = 44.0
const _FACE: float = 116.6
const _ROWS: int = 3
const _PIERS: Array[Vector2] = [Vector2(54.0, -53.0), Vector2(84.0, 39.5)]
const _PIER_HEIGHT: float = 104.0


static func build(crypt: EternalCrypt) -> void:
	var walls: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	var count: int = roundi(WorldShape.SIZE / _PANEL)
	for side in 4:
		var turn: Basis = Basis(Vector3.UP, side * PI * 0.5)
		for n in count:
			var along: float = (n + 0.5) * _PANEL - WorldShape.HALF
			var tall: float = crypt.dice.randf_range(0.9, 1.12)
			walls.append(Transform3D(turn * Basis.from_scale(Vector3(1.0, tall, 1.0)), turn * Vector3(along, 0.0, -_FACE - 1.8)))
			for row in _ROWS:
				for niche: float in [-1.0, 1.0]:
					if crypt.dice.randf() < 0.42:
						lights.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * 2.2), turn * Vector3(along + niche * 3.2, (5.4 + row * 12.4) * tall, -_FACE - 0.2)))
	var wall: MultiMeshInstance3D = crypt.add_batch(_get_panel(), CryptLook.get_stone(), walls, false)
	wall.name = "CityWalls"
	crypt.add_batch(_get_backs(), CryptLook.get_dark(), walls, false)
	crypt.add_batch(CryptShapes.get_flames(), CryptLook.get_flame(), lights, false)
	_add_piers(crypt)


static func _add_piers(crypt: EternalCrypt) -> void:
	var places: Array[Transform3D] = []
	for pier in _PIERS:
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = Vector2(pier.x * side, pier.y)
			places.append(Transform3D(Basis.IDENTITY, crypt.on_ground(at)))
			crypt.add_blocker(at, Vector3(6.4, 40.0, 6.4))
	crypt.add_batch(_get_pier(), CryptLook.get_stone(), places, false)


## The front of a wall: two buttresses, and three rows of two pointed niches.
static func _get_panel() -> ArrayMesh:
	return CryptShapes.get_made("city wall", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(-_PANEL * 0.5, _HEIGHT * 0.5, 0.9), Vector3(2.6, _HEIGHT, 3.6))
		blocks.add_box(Vector3(-_PANEL * 0.5, _HEIGHT * 0.22, 2.2), Vector3(3.2, _HEIGHT * 0.44, 2.6))
		blocks.add_spike(Vector3(-_PANEL * 0.5, _HEIGHT, 0.9), 1.9, 8.0)
		blocks.add_box(Vector3(0.0, 1.0, 1.2), Vector3(_PANEL, 4.4, 3.0))
		blocks.add_box(Vector3(0.0, _HEIGHT * 0.5, 0.6), Vector3(1.5, _HEIGHT, 2.0))
		for row in _ROWS:
			var foot: float = 3.2 + row * 12.4
			blocks.add_box(Vector3(0.0, foot + 11.6, 0.9), Vector3(_PANEL, 1.6, 3.0))
			for side: float in [-1.0, 1.0]:
				blocks.add_pointed_arch(Vector3(side * 3.5, foot + 5.0, 0.6), 5.0, 5.2, 1.7, 1.8, 4)
				blocks.add_box(Vector3(side * 6.1, foot + 4.0, 0.6), Vector3(1.0, 9.0, 1.8))
				blocks.add_box(Vector3(side * 3.5, foot + 0.8, 1.6), Vector3(3.4, 1.7, 1.9))
				blocks.add_gable(Vector3(side * 3.5, foot + 1.65, 1.6), Vector3(3.2, 0.8, 1.9)))


static func _get_backs() -> ArrayMesh:
	return CryptShapes.get_made("city wall backs", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, _HEIGHT * 0.5, -0.9), Vector3(_PANEL, _HEIGHT, 1.4)))


## A pier of many shafts that spreads where it meets the vault.
static func _get_pier() -> ArrayMesh:
	return CryptShapes.get_made("pier", func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3.DOWN * 1.0, 4.4, 4.2, 4.0, 8)
		blocks.add_drum(Vector3.UP * 3.0, 3.1, 2.8, _PIER_HEIGHT * 0.62, 8)
		for n in 8:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 8.0)
			blocks.add_drum(out * 3.0 + Vector3.UP * 3.0, 0.72, 0.66, _PIER_HEIGHT * 0.62, 6)
			var spring: Vector3 = out * 3.0 + Vector3.UP * (_PIER_HEIGHT * 0.62 + 3.0)
			blocks.add_curve([spring, spring + out * 4.0 + Vector3.UP * 15.0, spring + out * 14.0 + Vector3.UP * 27.0, spring + out * 30.0 + Vector3.UP * 36.0] as Array[Vector3], [0.9, 1.1, 1.0, 0.8] as Array[float], 5)
		for ring in 4:
			blocks.add_drum(Vector3.UP * (3.0 + ring * 20.0), 4.0, 4.0, 1.0, 8))
