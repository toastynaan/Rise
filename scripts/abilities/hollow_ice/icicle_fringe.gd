class_name IcicleFringe
extends Node3D
## Icicle Fringe, what Water Bolt becomes with Hollow Ice. The shards wait on
## the edge of the barrier, points outward. Each blow fires three of them
## through whoever struck and into those behind. When the barrier breaks, the
## rest fly out by themselves. Made by ice_volley.gd as a child of Water Bolt.
##
##   fringe.add(2, 12, hit, 13.0)    false if there is no room for any

const _RADIUS: float = 1.02
const _HEIGHT: float = 0.75
const _VOLLEY: int = 3
const _FAN: float = 0.14
const _PIERCE: int = 5
const _SPEED: float = 28.0
const _SPIN: float = 0.9
const _CAPACITY: int = 12

var count: int = 0
var player: PlayerController

var _hit: HitInfo
var _range: float = 13.0
var _angle: float = 0.0
var _batch: MultiMesh
## Ways to fire, noted in the middle of a tick.
var _due: Array[Vector3] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_shard(), FrostLook.ice(), _CAPACITY, false)
	_batch.visible_instance_count = 0
	player.barrier.struck.connect(_on_struck)
	player.barrier.broke.connect(_on_broke)


func add(amount: int, most: int, hit: HitInfo, reach: float) -> bool:
	_hit = hit
	_range = reach
	var before: int = count
	count = mini(count + amount, mini(most, _CAPACITY))
	if count > before:
		Sfx.play(&"arrow", -16.0)
	return count > before


func _on_struck(blow: AegisBlow) -> void:
	if not blow.is_broken:
		_due.append(blow.way)


func _on_broke(_broken: BarrierBreak) -> void:
	while count > 0:
		_fire(Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * count / _CAPACITY))
		count -= 1


func _physics_process(delta: float) -> void:
	_angle += _SPIN * delta
	for way in _due:
		var volley: int = mini(count, _VOLLEY)
		for n in volley:
			_fire(way.rotated(Vector3.UP, (n - (volley - 1) * 0.5) * _FAN))
		count -= volley
		if volley > 0:
			Sfx.play(&"bolt", -5.0)
	_due.clear()


func _process(_delta: float) -> void:
	_batch.visible_instance_count = count
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * n / _CAPACITY)
		var place: Vector3 = player.global_position + way * _RADIUS + Vector3.UP * (_HEIGHT + 0.25 * (n % 3))
		_batch.set_instance_transform(n, SoulLook.aim(place, way, Vector3(1.3, 1.3, 0.75)))
		_batch.set_instance_color(n, FrostLook.TINT)
		_batch.set_instance_custom_data(n, Color(n * 0.13, 0.35, 0.0, 0.0))


func _fire(way: Vector3) -> void:
	var shard: FrostShard = FrostShards.find(self).fly(player.global_position + Vector3.UP * 1.1 + way * _RADIUS, way, _hit)
	if shard != null:
		shard.pierce = _PIERCE
		shard.speed = _SPEED
		shard.size = 1.3
		shard.range_left = _range
