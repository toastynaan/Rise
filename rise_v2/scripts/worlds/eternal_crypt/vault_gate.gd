class_name VaultGate
extends RefCounted
## The way down: a sealed door as high as a cathedral, cracked, with the fire of
## the next world behind it. Two kings as tall as towers watch over it. It is
## seen from the arrival, and all roads of the city lead to it.

const _Z: float = -112.0
const _WIDTH: float = 34.0
const _HEIGHT: float = 58.0
const _FRONT: Shader = preload("res://shaders/eternal_crypt_vault.gdshader")
const _HALO: Shader = preload("res://shaders/eternal_crypt_halo.gdshader")
const _KING_SCALE: float = 3.3


static func build(crypt: EternalCrypt) -> void:
	var foot: Vector3 = Vector3(0.0, CryptLand.COURT_HEIGHT, _Z)
	crypt.add_mesh(_get_frame(), CryptLook.get_stone(), foot, Vector3.ZERO, false)
	var front: ShaderMaterial = ShaderMaterial.new()
	front.shader = _FRONT
	front.set_shader_parameter("fire_color", CryptLook.FIRE)
	front.set_shader_parameter("heart", Vector3(1.0, 25.0, 0.0))
	front.set_shader_parameter("reach", 34.0)
	crypt.add_mesh(_get_door(), front, foot, Vector3.ZERO, false)
	_add_halo(crypt, foot)
	crypt.add_blocker(Vector2(0.0, _Z), Vector3(_WIDTH + 26.0, 40.0, 5.0))
	for side: float in [-1.0, 1.0]:
		var king: MeshInstance3D = crypt.add_mesh(KingShapes.get_king(), CryptLook.get_stone(), foot + Vector3(side * 25.0, 2.0, 6.0), Vector3(0.0, PI, 0.0), false)
		king.scale = Vector3.ONE * _KING_SCALE
		crypt.stones.add(foot + Vector3(side * 25.0, 0.5, 6.0), Vector3(12.0, 5.0, 11.0))
		crypt.props.add_candles(Vector2(side * 6.0, -94.0), 1.6)
		crypt.props.add_candles(Vector2(side * 12.0, -98.0), 1.8)
		crypt.props.add_candles(Vector2(side * 16.5, -102.0), 1.5)
	crypt.add_light(foot + Vector3(0.0, 7.0, 8.0), CryptLook.FIRE, 5.0, 26.0)
	_crack_floor(crypt)


## A glow in the air behind the frame, so that its outline is dark against it
## from the other end of the city.
static func _add_halo(crypt: EternalCrypt, foot: Vector3) -> void:
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2(150.0, 130.0)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = _HALO
	glow.set_shader_parameter("fire_color", CryptLook.FIRE)
	crypt.add_mesh(pane, glow, foot + Vector3(0.0, 34.0, -3.2), Vector3.ZERO, false)


## The fire shines through the floor of the court too.
static func _crack_floor(crypt: EternalCrypt) -> void:
	crypt.shape.paint_disc(WorldShape.VEIN, Vector2(0.0, -107.0), 5.0, 15.0)
	for n in 5:
		var way: Vector2 = Vector2.from_angle(PI * 0.5 + (n - 2) * 0.42)
		crypt.shape.paint_line(WorldShape.VEIN, Vector2(0.0, -106.0), Vector2(0.0, -106.0) + way * (16.0 + 5.0 * float(n % 2)), 0.6, 2.4)


static func _get_frame() -> ArrayMesh:
	return CryptShapes.get_made("vault frame", func(blocks: TombBlocks) -> void:
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * (_WIDTH * 0.5 + 3.0), _HEIGHT * 0.40, 1.0), Vector3(6.0, _HEIGHT * 0.80, 7.0))
			blocks.add_box(Vector3(side * (_WIDTH * 0.5 + 8.5), _HEIGHT * 0.30, 0.0), Vector3(5.6, _HEIGHT * 0.60, 5.0))
			for row in 4:
				blocks.add_box(Vector3(side * (_WIDTH * 0.5 + 3.0), 1.0 + row * _HEIGHT * 0.2, 1.4), Vector3(7.4, 1.8, 8.0))
			blocks.add_spike(Vector3(side * (_WIDTH * 0.5 + 3.0), _HEIGHT * 0.80, 1.0), 4.0, _HEIGHT * 0.42)
			blocks.add_spike(Vector3(side * (_WIDTH * 0.5 + 8.5), _HEIGHT * 0.60, 0.0), 3.4, _HEIGHT * 0.34)
		blocks.add_pointed_arch(Vector3(0.0, _HEIGHT * 0.42, 1.0), _WIDTH + 4.0, _HEIGHT * 0.56, 5.0, 6.4, 8)
		blocks.add_pointed_arch(Vector3(0.0, _HEIGHT * 0.42, 3.0), _WIDTH - 1.0, _HEIGHT * 0.50, 1.6, 4.4, 8)
		blocks.add_box(Vector3(0.0, _HEIGHT * 1.02, 1.0), Vector3(5.0, 9.0, 6.0))
		blocks.add_spike(Vector3(0.0, _HEIGHT * 1.08, 1.0), 3.0, _HEIGHT * 0.30))


## Two leaves with panels, not quite closed: the gap runs up the middle.
static func _get_door() -> ArrayMesh:
	return CryptShapes.get_made("vault door", func(blocks: TombBlocks) -> void:
		var wide: float = _WIDTH * 0.5
		for side: float in [-1.0, 1.0]:
			for step in 6:
				# The leaves follow the arch in steps, hidden behind the frame.
				var tall: float = _HEIGHT * [0.97, 0.94, 0.88, 0.80, 0.70, 0.56][step]
				blocks.add_box(Vector3(side * wide * (step + 0.5) / 6.0, tall * 0.5, -0.6), Vector3(wide / 6.0 + 0.02, tall, 2.4))
			for row in 5:
				blocks.add_box(Vector3(side * wide * 0.5, 2.0 + row * 9.0, 0.9), Vector3(wide * 0.92, 1.3, 0.9))
			for n in 3:
				blocks.add_box(Vector3(side * wide * (0.06 + 0.44 * n), 20.0, 0.9), Vector3(1.1, 38.0, 0.9)))
