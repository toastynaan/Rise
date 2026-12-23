class_name HallIcicles
extends Node3D
## The icicles of the Inverted Hall, each as long as a pillar. One hangs for
## a blink over its target, drops, and stands in the floor for a moment
## before it breaks. One batch draws them all. A child of UpsideHall.

const _LENGTH: float = 4.2
const _WIDTH: float = 1.25
## This much of it hangs out of the opening before it drops.
const _SHOWN_FIRST: float = 1.4
const _HANG_TIME: float = 0.22
const _GRAVITY: float = 70.0
const _STAND_TIME: float = 0.7
const _MOST: int = 24
## It follows a target that walks while it hangs and falls, up to here.
const _FOLLOW: float = 4.0


class Icicle:
	var foe: Foe
	var place: Vector3
	var height: float
	## How high the opening is.
	var from: float
	var speed: float = 0.0
	var age: float = 0.0
	var stood: float = -1.0
	var turn: float = randf() * TAU
	var lean: Vector2 = Vector2(randf_range(-0.07, 0.07), randf_range(-0.07, 0.07))


var hit: HitInfo
var burst: float = 1.6
var landed: int = 0

var _all: Array[Icicle] = []
var _batch: MultiMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_spike(), FrostLook.ice(), _MOST, true)


func is_idle() -> bool:
	return _all.is_empty()


func drop(foe: Foe, place: Vector3, height: float) -> void:
	if _all.size() >= _MOST:
		return
	var icicle: Icicle = Icicle.new()
	icicle.foe = foe
	icicle.place = place
	icicle.height = height
	icicle.from = height
	_all.append(icicle)


func _physics_process(delta: float) -> void:
	for n in range(_all.size() - 1, -1, -1):
		var icicle: Icicle = _all[n]
		icicle.age += delta
		if icicle.stood >= 0.0:
			icicle.stood += delta
			if icicle.stood >= _STAND_TIME:
				_shatter(icicle)
				_all.remove_at(n)
			continue
		if icicle.foe != null and icicle.foe.is_alive():
			icicle.place = icicle.place.move_toward(icicle.foe.get_position(), _FOLLOW * delta)
		if icicle.age < _HANG_TIME:
			continue
		icicle.speed += _GRAVITY * delta
		icicle.height -= icicle.speed * delta
		if icicle.height <= 0.0:
			icicle.height = 0.0
			icicle.stood = 0.0
			_strike(icicle.place)


func _process(_delta: float) -> void:
	for n in _all.size():
		var icicle: Icicle = _all[n]
		var grown: float = clampf(icicle.age / _HANG_TIME, 0.05, 1.0)
		# The mesh grows upward from its foot. Turned over, its point leads.
		var shape: Basis = Basis(Vector3.RIGHT, PI + icicle.lean.x) * Basis(Vector3.FORWARD, icicle.lean.y) * Basis(Vector3.UP, icicle.turn)
		# It grows out of the opening. Nothing of it shows above the hole.
		var out: float = clampf((icicle.from - icicle.height) / 0.86 + _SHOWN_FIRST * grown, 0.05, _LENGTH)
		shape = shape.scaled_local(Vector3(_WIDTH, out, _WIDTH))
		var top: Vector3 = icicle.place + Vector3.UP * minf(icicle.height + _LENGTH * 0.86, icicle.from)
		_batch.set_instance_transform(n, Transform3D(shape, top - global_position))
		_batch.set_instance_color(n, FrostLook.TINT)
		_batch.set_instance_custom_data(n, Color(icicle.turn, 0.35, 0.0, 0.0))
	_batch.visible_instance_count = _all.size()


func _strike(place: Vector3) -> void:
	landed += 1
	Hits.circle(self, place, burst, hit)
	FrostFx.burst(self, place, burst * 1.3)
	IceSpikes.ring(self, place, burst * 0.8, 0.8, 0.35)
	IceShatter.throw(self, place + Vector3.UP * 0.6, 3, Vector3.UP * 3.5, 0.8)
	GameEvents.camera_shake_requested.emit(0.16)
	Sfx.play(&"impact", -5.0)


func _shatter(icicle: Icicle) -> void:
	for n in 3:
		IceShatter.throw(self, icicle.place + Vector3.UP * (0.7 + n * 1.1), 3, Vector3.UP * 1.5, 0.3)
	FrostFx.chips(self, icicle.place + Vector3.UP * 1.6)
