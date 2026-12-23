class_name AegisFx
extends Node3D
## The short effects of the Aegis school, all pooled.
##
##   AegisFx.ring(self, place, 4.0)          a ring that runs outward
##   AegisFx.stamp(self, place, way, 1.0)    a shield of light strikes a body
##   AegisFx.streak(self, from, to)          something passes on
##   AegisFx.pieces(self, place, 12, way)    splinters fly. All round if `way`
##                                           is zero
##
## Visual only.

const _GROUP: String = "aegis_fx"
const _RINGS: int = 18
const _STAMPS: int = 14
const _STREAKS: int = 14
const _MOST_PIECES: int = 96
const _GRAVITY: float = 16.0
const _RING_SHADER: Shader = preload("res://shaders/ki_ring.gdshader")


class Piece:
	var place: Vector3
	var speed: Vector3
	var turn: Vector3
	var spin: Vector3
	var left: float
	var size: float


var _rings: Array[MeshInstance3D] = []
var _stamps: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _pieces: Array[Piece] = []
var _batch: MultiMesh
var _next: Dictionary = {}
var _tweens: Dictionary = {}


static func ring(source: Node, place: Vector3, radius: float) -> void:
	_find(source)._show_ring(place, radius)


static func stamp(source: Node, place: Vector3, way: Vector3, size: float) -> void:
	_find(source)._show_stamp(place, way, size)


static func streak(source: Node, from: Vector3, to: Vector3) -> void:
	_find(source)._show_streak(from + Vector3.UP * 1.1, to + Vector3.UP * 1.1)


static func pieces(source: Node, place: Vector3, count: int, way: Vector3) -> void:
	_find(source)._throw_pieces(place, count, way)


static func _find(source: Node) -> AegisFx:
	var fx: AegisFx = source.get_tree().get_first_node_in_group(_GROUP) as AegisFx
	if fx == null:
		fx = AegisFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _RINGS:
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = _RING_SHADER
		look.set_shader_parameter("progress", 0.0)
		look.set_shader_parameter("tint", AegisLook.TINT)
		look.set_shader_parameter("pale", AegisLook.PALE)
		_rings.append(_add(AegisLook.plane(), look))
	for n in _STAMPS:
		_stamps.append(_add(AegisLook.kite(), AegisLook.light()))
	for n in _STREAKS:
		_streaks.append(_add(KiLook.arm(), AegisLook.ghost(0.5)))
	_batch = PooledBatch.add_to(self, AegisLook.shard(), AegisLook.light(), _MOST_PIECES, false)


func _process(delta: float) -> void:
	if _pieces.is_empty():
		_batch.visible_instance_count = 0
		return
	for n in range(_pieces.size() - 1, -1, -1):
		var piece: Piece = _pieces[n]
		piece.left -= delta
		piece.speed.y -= _GRAVITY * delta
		piece.place += piece.speed * delta
		piece.turn += piece.spin * delta
		if piece.left <= 0.0:
			_pieces.remove_at(n)
	for n in _pieces.size():
		var shape: Basis = Basis.from_euler(_pieces[n].turn) * Basis.from_scale(Vector3.ONE * _pieces[n].size * minf(_pieces[n].left * 4.0, 1.0))
		_batch.set_instance_transform(n, Transform3D(shape, _pieces[n].place))
	_batch.visible_instance_count = _pieces.size()


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _take(_rings)
	visual.global_transform = Transform3D(Basis.from_scale(Vector3(radius, 1.0, radius) * 1.07), at + Vector3.UP * 0.15)
	var look: ShaderMaterial = visual.material_override
	look.set_shader_parameter("strength", clampf(1.9 / sqrt(radius), 0.35, 1.0))
	var tween: Tween = _restart(visual)
	tween.tween_property(look, "shader_parameter/progress", 1.0, 0.24 + radius * 0.02).from(0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(visual.hide)


func _show_stamp(at: Vector3, way: Vector3, size: float) -> void:
	var visual: MeshInstance3D = _take(_stamps)
	var facing: Vector3 = way if way.length_squared() > 0.01 else Vector3.FORWARD
	visual.global_transform = SoulLook.aim(at + Vector3.UP * 1.1 - facing * 0.45, facing, Vector3.ONE * size * 0.6)
	visual.set_instance_shader_parameter("strength", 1.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(visual, "scale", Vector3.ONE * size * 1.25, 0.09)
	tween.tween_method(func(share: float) -> void: visual.set_instance_shader_parameter("strength", share), 1.0, 0.0, 0.16)
	tween.tween_callback(visual.hide)


func _show_streak(from: Vector3, to: Vector3) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var visual: MeshInstance3D = _take(_streaks)
	visual.global_transform = SoulLook.aim(from, to - from, Vector3(0.8, 0.8, from.distance_to(to)))
	var look: ShaderMaterial = visual.material_override
	var tween: Tween = _restart(visual)
	tween.tween_property(look, "shader_parameter/single_strength", 0.0, 0.25).from(0.9)
	tween.tween_callback(visual.hide)


func _throw_pieces(at: Vector3, count: int, way: Vector3) -> void:
	for n in count:
		if _pieces.size() >= _MOST_PIECES:
			return
		var piece: Piece = Piece.new()
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / count + randf() * 0.5)
		if way != Vector3.ZERO:
			out = way.rotated(Vector3.UP, randf_range(-0.55, 0.55))
		piece.place = at + out * 0.7 + Vector3.UP * randf_range(-0.5, 0.5)
		piece.speed = out * randf_range(7.0, 12.0) + Vector3.UP * randf_range(0.5, 4.5)
		piece.turn = Vector3(randf(), randf(), randf()) * TAU
		piece.spin = Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
		piece.left = randf_range(0.45, 0.75)
		piece.size = randf_range(0.6, 1.3)
		_pieces.append(piece)


func _add(mesh: Mesh, look: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = SoulLook.show(mesh, look)
	visual.visible = false
	add_child(visual)
	return visual


## The next of a pool, in turn.
func _take(pool: Array[MeshInstance3D]) -> MeshInstance3D:
	var slot: int = int(_next.get(pool[0], 0))
	_next[pool[0]] = (slot + 1) % pool.size()
	return pool[slot]


## Shows a node and stops what it was still doing.
func _restart(visual: Node3D) -> Tween:
	var old: Tween = _tweens.get(visual)
	if old != null:
		old.kill()
	visual.show()
	var tween: Tween = create_tween()
	_tweens[visual] = tween
	return tween
