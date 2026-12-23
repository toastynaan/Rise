class_name HaloRing
extends Node3D
## The ring of Burning Halo. Enemies that cross it burn. While the player is
## inside, the barrier refills, faster for each enemy that burns on the ring.
## The refill counts in the 3% a second that everything shares.
##
## Made in code by burning_halo.gd: set the values below and add it to the level
## at its place on the floor. Its flames are knee-high, so they never stand
## between the camera and the player.

const _HALF_WIDTH: float = 0.7
const _BEAT: float = 0.2
const _AGAIN: float = 0.9
const _REFILL: float = 0.008
const _REFILL_PER_FOE: float = 0.003
const _HEIGHT: float = 0.7
const _RISE: float = 0.25
const _LIGHTS: int = 5

var player: PlayerController
var hit: HitInfo
var radius: float = 4.6
var time_left: float = 6.0
## Enemies that burned on the ring at the last look.
var burning: int = 0

var _age: float = 0.0
var _wait: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim
var _flames: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_cuts.again_after = _AGAIN
	for n in 2:
		var look: ShaderMaterial = FireLook.wall(radius * 7.0, 0.5 if n == 0 else -0.5, 0.1)
		FireLook.make_holy(look)
		var flame: MeshInstance3D = FireLook.make_visual(FireLook.tube(), look)
		add_child(flame)
		_flames.append(flame)
	FireFx.ring(self, global_position, radius)
	Sfx.play(&"spell", -5.0)
	Sfx.play(&"blast", -12.0)


func has_inside(place: Vector3) -> bool:
	return RiftSpots.flat_distance(place, global_position) <= radius


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_cuts.ring(self, global_position, radius - _HALF_WIDTH, radius + _HALF_WIDTH, hit)
		burning = _count_burning()
	if is_instance_valid(player) and has_inside(player.global_position):
		var barrier: AegisBarrier = player.barrier
		barrier.restore(barrier.get_full() * (_REFILL + _REFILL_PER_FOE * burning) * delta)


func _process(_delta: float) -> void:
	var share: float = smoothstep(0.0, _RISE, _age) * smoothstep(0.0, _RISE, time_left)
	for n in _flames.size():
		var wide: float = radius + (0.16 if n == 0 else -0.16)
		var tall: float = _HEIGHT * share * (1.0 if n == 0 else 0.7)
		_flames[n].scale = Vector3(wide, maxf(tall, 0.01), wide)
		_flames[n].position.y = tall * 0.5
	for n in _LIGHTS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _LIGHTS + _age)
		FireLights.offer(self, global_position + way * radius + Vector3.UP * 0.5, 0.8)


func _count_burning() -> int:
	var count: int = 0
	for foe in LightningTargets.around(self, global_position, radius + _HALF_WIDTH):
		if RiftSpots.flat_distance(foe.get_position(), global_position) < radius - _HALF_WIDTH:
			continue
		var index: int = foe.get_index()
		if index != -1 and _horde.status.burn.is_burning(index):
			count += 1
		elif index == -1 and foe.get_boss().status.has(Status.Kind.BURNING):
			count += 1
	return count
