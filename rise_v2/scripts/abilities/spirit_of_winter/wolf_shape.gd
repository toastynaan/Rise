class_name WolfShape
extends RefCounted
## The white wolf: one mesh of balls, rods and tufts. It looks along -Z and
## is 1.3 m high at the shoulder. The part each piece belongs to tells the
## shader how to bend it. See winter_wolf.gdshader.

enum Part { CHEST, HIPS, HEAD, JAW, FORE_LEFT, FORE_RIGHT, HIND_LEFT, HIND_RIGHT, TAIL }

const _DARK: float = 0.5
const _GLOWS: float = 1.0
const _FUR: Color = Color.WHITE

static var _mesh: Mesh


static func get_mesh() -> Mesh:
	if _mesh == null:
		var pieces: MeshPieces = MeshPieces.new()
		_add_body(pieces)
		_add_head(pieces)
		for side: float in [-1.0, 1.0]:
			_add_legs(pieces, side)
		_add_tail(pieces)
		_mesh = pieces.commit()
	return _mesh


static func _add_body(pieces: MeshPieces) -> void:
	pieces.part = Part.CHEST
	pieces.ball(Vector3(0.0, 1.1, -0.42), Vector3(0.31, 0.38, 0.5), _FUR)
	pieces.ball(Vector3(0.0, 1.22, -0.55), Vector3(0.27, 0.27, 0.32), _FUR)
	# The mane, laid back.
	for n in 9:
		var turn: float = lerpf(-1.9, 1.9, n / 8.0)
		var out: Vector3 = Vector3(sin(turn), cos(turn), 0.0)
		var root: Vector3 = Vector3(0.0, 1.16, -0.52) + out * 0.24
		pieces.rod(root, root + out * 0.13 + Vector3(0.0, 0.0, 0.42), 0.13, _FUR, 0.0)
	for n in 4:
		var ridge: Vector3 = Vector3(0.0, 1.42 - n * 0.02, -0.4 + n * 0.22)
		pieces.rod(ridge, ridge + Vector3(0.0, 0.1, 0.27), 0.09, _FUR, 0.0)
	pieces.part = Part.HIPS
	pieces.ball(Vector3(0.0, 1.12, 0.12), Vector3(0.25, 0.28, 0.45), _FUR)
	pieces.ball(Vector3(0.0, 1.12, 0.62), Vector3(0.27, 0.31, 0.38), _FUR)
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(side * 0.2, 1.0, 0.75), Vector3(side * 0.24, 0.92, 1.08), 0.12, _FUR, 0.0)


static func _add_head(pieces: MeshPieces) -> void:
	pieces.part = Part.HEAD
	pieces.rod(Vector3(0.0, 1.22, -0.62), Vector3(0.0, 1.6, -1.02), 0.26, _FUR, 0.17)
	pieces.ball(Vector3(0.0, 1.65, -1.1), Vector3(0.19, 0.18, 0.23), _FUR)
	# Muzzle, cheeks and ears.
	pieces.rod(Vector3(0.0, 1.64, -1.2), Vector3(0.0, 1.59, -1.6), 0.115, _FUR, 0.065)
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(side * 0.12, 1.58, -1.08), Vector3(side * 0.27, 1.5, -0.84), 0.11, _FUR, 0.0)
		pieces.rod(Vector3(side * 0.11, 1.76, -1.03), Vector3(side * 0.16, 2.02, -0.98), 0.075, _FUR, 0.0)
		pieces.rod(Vector3(side * 0.1, 1.42, -0.8), Vector3(side * 0.24, 1.36, -0.45), 0.15, _FUR, 0.0)
	pieces.glow = _DARK
	pieces.ball(Vector3(0.0, 1.61, -1.61), Vector3(0.05, 0.045, 0.04), _FUR)
	pieces.glow = _GLOWS
	for side: float in [-1.0, 1.0]:
		pieces.ball(Vector3(side * 0.115, 1.7, -1.27), Vector3(0.035, 0.028, 0.045), _FUR)
	pieces.glow = 0.0
	# Teeth above and the jaw below.
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(side * 0.045, 1.55, -1.53), Vector3(side * 0.045, 1.46, -1.54), 0.018, _FUR, 0.0)
	pieces.part = Part.JAW
	pieces.rod(Vector3(0.0, 1.55, -1.16), Vector3(0.0, 1.52, -1.5), 0.075, _FUR, 0.04)
	pieces.glow = _DARK
	pieces.rod(Vector3(0.0, 1.59, -1.18), Vector3(0.0, 1.555, -1.47), 0.06, _FUR, 0.03)
	pieces.glow = 0.0


static func _add_legs(pieces: MeshPieces, side: float) -> void:
	pieces.part = Part.FORE_LEFT if side < 0.0 else Part.FORE_RIGHT
	var x: float = side * 0.2
	pieces.ball(Vector3(x, 1.0, -0.52), Vector3(0.13, 0.26, 0.19), _FUR)
	pieces.rod(Vector3(x, 0.95, -0.52), Vector3(x, 0.55, -0.5), 0.11, _FUR, 0.075)
	pieces.rod(Vector3(x, 0.56, -0.5), Vector3(x, 0.09, -0.54), 0.075, _FUR, 0.055)
	pieces.ball(Vector3(x, 0.06, -0.6), Vector3(0.085, 0.06, 0.13), _FUR)
	pieces.part = Part.HIND_LEFT if side < 0.0 else Part.HIND_RIGHT
	pieces.ball(Vector3(x, 0.96, 0.66), Vector3(0.15, 0.3, 0.26), _FUR)
	pieces.rod(Vector3(x, 0.85, 0.64), Vector3(x, 0.52, 0.84), 0.12, _FUR, 0.07)
	pieces.rod(Vector3(x, 0.54, 0.84), Vector3(x, 0.09, 0.72), 0.068, _FUR, 0.052)
	pieces.ball(Vector3(x, 0.06, 0.66), Vector3(0.085, 0.06, 0.13), _FUR)


static func _add_tail(pieces: MeshPieces) -> void:
	pieces.part = Part.TAIL
	pieces.rod(Vector3(0.0, 1.22, 0.86), Vector3(0.0, 1.06, 1.24), 0.09, _FUR, 0.17)
	pieces.rod(Vector3(0.0, 1.07, 1.22), Vector3(0.0, 0.86, 1.86), 0.17, _FUR, 0.0)
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(side * 0.06, 1.08, 1.15), Vector3(side * 0.17, 0.88, 1.52), 0.1, _FUR, 0.0)
