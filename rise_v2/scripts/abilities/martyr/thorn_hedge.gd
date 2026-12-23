class_name ThornHedge
extends Node3D
## A hedge of thorns of blood that breaks out of the floor and runs outward, the
## Mythic step of Martyr's class. It throws light enemies and bursts the wounds
## of everyone it passes.
##
##   ThornHedge.grow(player, place, 11.0, hit)

const _SPEED: float = 15.0
const _ROW_GAP: float = 0.95
const _THORN_GAP: float = 0.75
const _STAND: float = 0.28
const _RISE: float = 0.09
const _SINK: float = 0.3
const _CAPACITY: int = 620

var _reach: float = 11.0
var _hit: HitInfo
var _radius: float = 0.8
var _next_row: float = 1.2
var _age: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim
var _batch: MultiMesh
var _places: Array[Transform3D] = []
var _births: PackedFloat32Array = PackedFloat32Array()


static func grow(source: Node, place: Vector3, reach: float, hit: HitInfo) -> void:
	var hedge: ThornHedge = ThornHedge.new()
	hedge._reach = reach
	hedge._hit = hit
	Level.of(source).add_child(hedge)
	hedge.global_position = place


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_batch = PooledBatch.add_to(self, ThornLook.thorn(), BloodLook.liquid(0.0, 0.0, 0.35), _CAPACITY, false)
	_batch.visible_instance_count = 0


func _physics_process(delta: float) -> void:
	_age += delta
	if _radius < _reach:
		_radius = minf(_radius + _SPEED * delta, _reach)
		_cuts.ring(self, global_position, 0.0, _radius, _hit)
		while _next_row <= _radius:
			_plant_row(_next_row)
			_next_row += _ROW_GAP
	_draw()
	if _age > _reach / _SPEED + _STAND + _SINK:
		queue_free()


func _plant_row(radius: float) -> void:
	var count: int = roundi(TAU * radius / _THORN_GAP)
	var turn: float = randf() * TAU
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / count)
		var place: Vector3 = global_position + way * (radius + randf_range(-0.25, 0.25))
		if _places.size() >= _CAPACITY or not _horde.nav.is_walkable_at(place):
			continue
		place.y = _horde.nav.height_at(place)
		var up: Vector3 = (Vector3.UP + way * randf_range(0.35, 0.8) + way.cross(Vector3.UP) * randf_range(-0.3, 0.3)).normalized()
		var size: Vector3 = Vector3(1.5, randf_range(0.8, 1.35), 1.5)
		_places.append(Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis.from_scale(size), place))
		_births.append(_age)


func _draw() -> void:
	_batch.visible_instance_count = _places.size()
	for n in _places.size():
		var age: float = _age - _births[n]
		var tall: float = smoothstep(0.0, _RISE, age) * (1.0 - smoothstep(_STAND, _STAND + _SINK, age))
		var at: Transform3D = _places[n]
		at.basis = at.basis * Basis.from_scale(Vector3(1.0, maxf(tall, 0.001), 1.0))
		_batch.set_instance_transform(n, Transform3D(at.basis, at.origin - global_position))
