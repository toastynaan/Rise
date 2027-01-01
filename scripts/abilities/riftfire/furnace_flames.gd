class_name FurnaceFlames
extends Node3D
## Furnace Cell: the fire caught in a Rift Prison. Fireballs, bursts, burning
## floor and burning prisoners each put a flame in, eight at most. The flames
## bounce from wall to wall and burn whom they pass, until the prison ends.
##
## A child of the RiftCell. Set the values, then add it.

const GROUP: StringName = &"furnace_flames"
const MOST: int = 8
const _SPEED: float = 10.5
const _HALF_WIDTH: float = 0.75
const _AGAIN: float = 0.55
const _HEIGHT: float = 0.8
const _LOOK_TICKS: int = 6
## A burst adds one flame, and the next one only after this many ticks.
const _BURST_GAP: int = 10

var hit: HitInfo
var radius: float = 3.2
## How often a flame has bounced off the wall.
var bounces: int = 0

var _places: Array[Vector3] = []
var _ways: Array[Vector3] = []
var _balls: Array[MeshInstance3D] = []
var _burned: CutOnce = CutOnce.new()
## What has put a flame in already: patches and burning enemies.
var _given: Dictionary = {}
var _tick: int = 0
var _next_burst: int = 0
var _horde: HordeSim


## A burst of fire went off here. Any cell it reaches keeps a flame of it.
static func catch_burst(source: Node, center: Vector3, reach: float) -> void:
	for node in source.get_tree().get_nodes_in_group(GROUP):
		(node as FurnaceFlames)._catch(center, reach)


func get_count() -> int:
	return _places.size()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_burned.again_after = _AGAIN


func _physics_process(delta: float) -> void:
	_tick += 1
	if _places.size() < MOST:
		_catch_shots()
		if _tick % _LOOK_TICKS == 0:
			_catch_patches()
			_catch_burning()
	for n in _places.size():
		_move(n, delta)


func _process(_delta: float) -> void:
	for n in _places.size():
		_balls[n].position = _places[n] + Vector3.UP * _HEIGHT
		_balls[n].rotation.y += 0.2
	if not _places.is_empty():
		FireLights.offer(self, global_position + Vector3.UP * _HEIGHT, minf(_places.size() * 0.5, 2.5))


func _move(n: int, delta: float) -> void:
	var from: Vector3 = _places[n]
	var to: Vector3 = from + _ways[n] * _SPEED * delta
	var out: Vector3 = to / maxf(to.length(), 0.001)
	if to.length() > radius * 0.93 and _ways[n].dot(out) > 0.0:
		# A little crooked, or it would run the same line for ever.
		_ways[n] = _ways[n].bounce(out).rotated(Vector3.UP, randf_range(-0.4, 0.4)).normalized()
		to = out * radius * 0.93
		bounces += 1
		FireFx.ring(self, to_global(to), 0.9)
	_places[n] = to
	_burned.strip(self, to_global(from), to_global(to), _HALF_WIDTH, hit, _ways[n])


func _catch(center: Vector3, reach: float) -> void:
	var distance: float = RiftSpots.flat_distance(center, global_position)
	var now: int = Engine.get_physics_frames()
	# The burst of one that is far wider than the cell only washes over it.
	if distance > radius + reach or now < _next_burst:
		return
	_next_burst = now + _BURST_GAP
	_put(center)


## A fireball that flies in stays in.
func _catch_shots() -> void:
	for node in get_tree().get_nodes_in_group(FireShot.GROUP):
		var shot: FireShot = node as FireShot
		if shot != null and not shot.is_queued_for_deletion() and RiftSpots.flat_distance(shot.global_position, global_position) < radius * 0.85:
			_put(shot.global_position, shot.get_direction())
			shot.queue_free()


func _catch_patches() -> void:
	for patch: FirePatch in FirePatches.find(self).find_near(global_position, radius * 0.8):
		if not _given.has(patch):
			_given[patch] = true
			_put(patch.position)


## Prisoners that burn.
func _catch_burning() -> void:
	for index in _horde.query_circle(global_position, radius):
		var serial: int = _horde.agents.serials[index]
		if _horde.status.burn.is_burning(index) and not _given.has(serial):
			_given[serial] = true
			_put(_horde.agents.positions[index])
			return


func _put(place: Vector3, way: Vector3 = Vector3.ZERO) -> void:
	if _places.size() >= MOST:
		return
	var spot: Vector3 = RiftSpots.flat(place - global_position).limit_length(radius * 0.85)
	if way.length_squared() < 0.01:
		way = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_places.append(spot)
	_ways.append(RiftSpots.flat(way).normalized())
	var ball: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
	ball.scale = Vector3.ONE * 0.36
	add_child(ball)
	ball.position = spot + Vector3.UP * _HEIGHT
	_balls.append(ball)
	FireFx.embers(self, to_global(spot) + Vector3.UP * _HEIGHT)
