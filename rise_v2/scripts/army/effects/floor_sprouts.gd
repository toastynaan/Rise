class_name FloorSprouts
extends Node3D
## Things that shoot out of the floor, stand a moment and sink back: bone
## spears and the hands of the dead.
##
## Attach to a Node3D child of Army, named "Sprouts". Visual only.
##
##   army.sprouts.spears(place, 2.5, 14, 2.2)
##   army.sprouts.hands(place, 0.6, 3, 0.8)

enum Sprout { SPEAR, HAND }

const CAPACITY: int = 220
const _RISE_TIME: float = 0.09
const _HAND_RISE_TIME: float = 0.22
const _SINK_TIME: float = 0.35

var _kinds: PackedInt32Array = PackedInt32Array()
var _bases: Array[Basis] = []
var _places: PackedVector3Array = PackedVector3Array()
var _heights: PackedFloat32Array = PackedFloat32Array()
## Seconds since it broke through. Below 0 it still waits.
var _ages: PackedFloat32Array = PackedFloat32Array()
var _holds: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _count: int = 0
var _batches: Array[MultiMesh] = []


func _ready() -> void:
	for array: Variant in [_kinds, _bases, _places, _heights, _ages, _holds]:
		array.resize(CAPACITY)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/bone_prop.gdshader")
	_batches.append(PooledBatch.add_to(self, BoneShapes.make_spear(), material, CAPACITY, true))
	_batches.append(PooledBatch.add_to(self, BoneShapes.make_hand(), material, CAPACITY, true))


## Bone spears over a circle, the tallest in the middle, leaning outward.
func spears(place: Vector3, radius: float, amount: int, height: float, hold: float = 0.4) -> void:
	for n in amount:
		# The golden angle spreads them evenly.
		var share: float = sqrt((n + 0.5) / amount)
		var angle: float = n * 2.39996 + randf() * 0.4
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_add(Sprout.SPEAR, place + side * radius * share, side, 0.15 + 0.6 * share, height * (1.15 - 0.6 * share) * randf_range(0.8, 1.15), hold, share * 0.08)


## Hands that reach up around a spot.
func hands(place: Vector3, radius: float, amount: int, hold: float, size: float = 1.0) -> void:
	for n in amount:
		var angle: float = TAU * n / amount + randf() * 0.8
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_add(Sprout.HAND, place + side * radius * randf_range(0.6, 1.0), -side, randf_range(0.05, 0.4), size * randf_range(0.85, 1.15), hold, randf() * 0.12)


## One spear, for a row or a crack.
func spear(place: Vector3, lean: Vector3, height: float, delay: float, hold: float = 0.4) -> void:
	_add(Sprout.SPEAR, place, lean, 0.35, height, hold, delay)


func _process(delta: float) -> void:
	if _count == 0:
		return
	var written: PackedInt32Array = PackedInt32Array([0, 0])
	var last_used: int = 0
	for i in _count:
		if _heights[i] <= 0.0:
			continue
		last_used = i + 1
		_ages[i] += delta
		var age: float = _ages[i]
		if age < 0.0:
			continue
		var kind: int = _kinds[i]
		var rise_time: float = _HAND_RISE_TIME if kind == Sprout.HAND else _RISE_TIME
		var up: float = ease(clampf(age / rise_time, 0.0, 1.0), 0.4)
		var end: float = rise_time + _holds[i]
		if age > end:
			up = 1.0 - (age - end) / _SINK_TIME
			if up <= 0.0:
				_heights[i] = 0.0
				continue
		var basis: Basis = _bases[i]
		if kind == Sprout.HAND:
			# The hands grope about while they stand.
			basis = basis * Basis(Vector3.BACK, sin(age * 11.0 + i) * 0.22) * Basis(Vector3.RIGHT, cos(age * 8.0 + i) * 0.16)
		var place: Vector3 = _places[i] - basis.y * (1.0 - up)
		_batches[kind].set_instance_transform(written[kind], Transform3D(basis, place))
		_batches[kind].set_instance_color(written[kind], Color(1.0, 1.0, 1.0, 0.45))
		written[kind] += 1
	_count = last_used
	for kind in 2:
		_batches[kind].visible_instance_count = written[kind]


func _add(kind: Sprout, place: Vector3, lean: Vector3, tilt: float, height: float, hold: float, delay: float) -> void:
	var i: int = _next
	_next = (_next + 1) % CAPACITY
	_count = maxi(_count, i + 1)
	var up: Vector3 = (Vector3.UP + lean * tilt).normalized()
	var width: float = height if kind == Sprout.HAND else height * 0.5 + 0.3
	_kinds[i] = kind
	_bases[i] = MeshPieces.basis_along(up) * Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3(width, height, width))
	_places[i] = place
	_heights[i] = height
	_ages[i] = -delay
	_holds[i] = hold

