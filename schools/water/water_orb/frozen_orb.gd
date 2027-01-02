class_name FrozenOrb
extends Node3D
## Frozen Orb, what Water Orb becomes as ice. It flies slowly through the crowd and
## throws a shard after the other, each a little further around. Where its way ends, a
## ring of cold freezes everyone near.
##
## Made in code by water_orb.gd: set the values below and call release().

## Radians between two shards.
const _STEP: float = 2.39996
const _SHARD_RANGE: float = 5.5
const _SHARD_SPEED: float = 17.0
const _SPIN: float = 3.4
const _PULL_REACH: float = 3.2
const _PULL_PACE: float = 3.0
const _TOUCH: float = 0.9
const _HEIGHT: float = 1.1
const _THORNS: int = 14

var player: PlayerController
var way: Vector3 = Vector3.FORWARD
var speed: float = 5.5
var distance: float = 12.0
var size: float = 0.4
## How far the ring at its end reaches.
var reach: float = 2.3
var shards_a_second: float = 7.0
## Still Winter: seconds it stays at its end.
var hangs: float = 0.0
var pulls: bool = false
var hit: HitInfo
var shard_hit: HitInfo

var _flown: float = 0.0
var _due: float = 0.0
var _angle: float = randf() * TAU
var _touched: CutOnce = CutOnce.new()
var _body: Node3D
var _horde: HordeSim


func release(source: Node, from: Vector3) -> void:
	_horde = HordeSim.find(source)
	position = from
	Level.of(source).add_child(self)
	reset_physics_interpolation()


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var look: ShaderMaterial = FrostLook.crystal_single(0.3)
	for n in _THORNS:
		# Evenly spread over a ball.
		var high: float = 1.0 - 2.0 * (n + 0.5) / _THORNS
		var out: Vector3 = Vector3(cos(n * _STEP) * sqrt(1.0 - high * high), high, sin(n * _STEP) * sqrt(1.0 - high * high))
		var thorn: MeshInstance3D = ForceLook.make_visual(FrostLook.get_spike(), look)
		thorn.basis = Basis(Quaternion(Vector3.UP, out)).scaled_local(Vector3(size * 1.1, size * randf_range(1.3, 1.9), size * 1.1))
		_body.add_child(thorn)


func _process(delta: float) -> void:
	_body.rotate_y(_SPIN * delta)
	_body.rotate_x(_SPIN * 0.4 * delta)


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	_throw_shards(delta)
	_touched.strip(self, global_position, global_position + way * 0.1, _TOUCH + size * 0.5, shard_hit, way)
	if pulls:
		WaterOrbShot.draw_in(_horde, global_position, _PULL_REACH, _PULL_PACE)
	if _flown < distance:
		var next: Vector3 = global_position + way * speed * delta
		if _horde.nav.is_walkable_at(next):
			_flown += speed * delta
			next.y = maxf(global_position.y, _horde.nav.height_at(next) + _HEIGHT * 0.6)
			global_position = next
			return
		_flown = distance
	hangs -= delta
	if hangs <= 0.0:
		_burst()


func _throw_shards(delta: float) -> void:
	_due += shards_a_second * delta
	while _due >= 1.0:
		_due -= 1.0
		_angle += _STEP
		var heading: Vector3 = WaterFx.around(_angle)
		var shard: FrostShard = FrostShards.find(self).fly(global_position + heading * size, heading + Vector3.DOWN * 0.03, shard_hit)
		if shard != null:
			shard.speed = _SHARD_SPEED
			shard.range_left = _SHARD_RANGE
			shard.pierce = 0
			shard.size = 0.6


func _burst() -> void:
	var ground: Vector3 = Vector3(global_position.x, _horde.nav.height_at(global_position), global_position.z)
	var ring: FrostRing = FrostRing.new()
	ring.hit = hit
	ring.reach = reach
	ring.release(self, player, ground)
	IceShatter.throw(self, global_position, 8, way * 2.0 + Vector3.UP * 2.0, 0.9)
	Sfx.play(&"impact", -5.0)
	queue_free()
