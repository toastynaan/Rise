class_name BronzeGate
extends RefCounted
## The back of the bronze doors that the player came through, in the south wall
## behind the arrival. One leaf stands ajar, and the cold blue light of the
## caves above still falls through the gap.

const _Z: float = 112.5
const _WIDTH: float = 13.0
const _HEIGHT: float = 21.0
const _CAVE_LIGHT: Color = Color(0.25, 0.85, 0.90)


static func build(crypt: EternalCrypt) -> void:
	var foot: Vector3 = Vector3(0.0, CryptLand.PLATEAU, _Z)
	var frame: ArrayMesh = CryptShapes.get_made("bronze gate frame", func(blocks: TombBlocks) -> void:
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * (_WIDTH * 0.5 + 2.4), _HEIGHT * 0.55, 0.4), Vector3(4.6, _HEIGHT * 1.1, 4.0))
			blocks.add_box(Vector3(side * (_WIDTH * 0.5 + 2.4), _HEIGHT * 1.12, 0.4), Vector3(5.4, 1.4, 4.8))
			blocks.add_spike(Vector3(side * (_WIDTH * 0.5 + 2.4), _HEIGHT * 1.15, 0.4), 2.4, 9.0)
		blocks.add_pointed_arch(Vector3(0.0, _HEIGHT * 0.52, 0.2), _WIDTH + 2.0, _HEIGHT * 0.62, 2.2, 3.4, 6)
		blocks.add_box(Vector3(0.0, _HEIGHT * 1.22, 0.4), Vector3(3.0, 3.4, 3.2)))
	crypt.add_mesh(frame, CryptLook.get_stone(), foot, Vector3.ZERO, false)
	crypt.add_mesh(_make_glow(), WorldLook.make_glow(_CAVE_LIGHT, 1.5), foot + Vector3(0.0, 0.0, 2.6), Vector3.ZERO, false)
	for side: float in [-1.0, 1.0]:
		var hinge: Vector3 = foot + Vector3(side * _WIDTH * 0.5, 0.0, 0.4)
		var leaf: MeshInstance3D = crypt.add_mesh(_get_leaf(), CryptLook.get_bronze(), hinge, Vector3(0.0, 0.0, 0.0), false)
		leaf.basis = Basis.from_scale(Vector3(-side, 1.0, 1.0))
		if side > 0.0:
			leaf.basis = Basis(Vector3.UP, 0.42) * leaf.basis
	crypt.add_blocker(Vector2(0.0, _Z + 2.0), Vector3(_WIDTH + 10.0, 24.0, 3.0))
	crypt.add_light(foot + Vector3(1.0, 5.0, -2.5), _CAVE_LIGHT, 3.0, 17.0)
	for side: float in [-1.0, 1.0]:
		crypt.props.add_candles(Vector2(side * 8.6, _Z - 4.0), 1.7)
		crypt.props.add_candles(Vector2(side * 10.6, _Z - 5.4), 1.3)


static func _make_glow() -> Mesh:
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2(_WIDTH * 0.42, _HEIGHT * 1.7)
	pane.flip_faces = true
	return pane


## One leaf with its hinge at the origin. It reaches to +X and carries rings
## of bronze and a row of skulls.
static func _get_leaf() -> ArrayMesh:
	return CryptShapes.get_made("bronze leaf", func(blocks: TombBlocks) -> void:
		var wide: float = _WIDTH * 0.5
		blocks.add_box(Vector3(wide * 0.5, _HEIGHT * 0.36, 0.0), Vector3(wide, _HEIGHT * 0.72, 0.7))
		blocks.add_box(Vector3(wide * 0.66, _HEIGHT * 0.80, 0.0), Vector3(wide * 0.68, _HEIGHT * 0.18, 0.7))
		blocks.add_box(Vector3(wide * 0.84, _HEIGHT * 0.93, 0.0), Vector3(wide * 0.32, _HEIGHT * 0.12, 0.7))
		for row in 4:
			blocks.add_box(Vector3(wide * 0.5, 0.6 + row * 4.6, -0.45), Vector3(wide, 0.7, 0.4))
			for n in 2:
				OssuaryShapes.add_skull(blocks, Vector3(wide * (0.28 + 0.46 * n), 2.9 + row * 4.6, -0.55), Basis.from_scale(Vector3.ONE * 2.0))
		for n in 3:
			blocks.add_box(Vector3(wide * n * 0.48 + 0.2, _HEIGHT * 0.36, -0.42), Vector3(0.5, _HEIGHT * 0.72, 0.35)))
