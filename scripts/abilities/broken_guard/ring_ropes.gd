class_name RingRopes
extends Node3D
## The Ring (Bastion with Broken Guard): ropes of light around a BastionRing.
## An enemy that is knocked into them from inside bounces back toward the
## player's fists, twice at most. Enemies walk through the ropes freely. A
## child of the ring.

const MOST_BOUNCES: int = 2
## Slower than this it is only jostled, and nothing stops it.
const _KNOCKED: float = 1.2
## They come to rest this far from the player, before the fists.
const _BEFORE_FISTS: float = 1.4
const _FASTEST: float = 26.0
## As HordeSteering.knockback_friction.
const _FRICTION: float = 5.0
const _BAND: float = 0.7
const _HEIGHTS: Array[float] = [0.55, 0.95, 1.35]
const _POSTS: int = 4
const _THICK: float = 0.035
const _HIT_FADE: float = 4.0

## Counted for tests.
var bounce_count: int = 0

var _ring: BastionRing
var _horde: HordeSim
## Bounces of each, by serial.
var _bounces: Dictionary = {}
## How far from the middle each was in the last tick, by serial.
var _reach_before: Dictionary = {}
var _hit: float = 0.0
var _built_radius: float = 0.0
var _rope: TorusMesh = TorusMesh.new()
var _ropes: Array[MeshInstance3D] = []
var _posts: Array[MeshInstance3D] = []
var _look: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring = get_parent() as BastionRing
	_horde = HordeSim.find(self)
	_look = AegisLook.ghost(0.8)
	_look.set_shader_parameter("near_fade", Vector2(2.0, 5.0))
	_rope.rings = 56
	_rope.ring_segments = 6
	for height in _HEIGHTS:
		var rope: MeshInstance3D = SoulLook.show(_rope, _look)
		rope.position.y = height
		add_child(rope)
		_ropes.append(rope)
	var pole: CylinderMesh = CylinderMesh.new()
	pole.top_radius = 0.07
	pole.bottom_radius = 0.09
	pole.height = 1.55
	pole.radial_segments = 8
	for n in _POSTS:
		var post: MeshInstance3D = SoulLook.show(pole, _look)
		add_child(post)
		_posts.append(post)


func _physics_process(delta: float) -> void:
	_hit = move_toward(_hit, 0.0, _HIT_FADE * delta)
	_show()
	if _ring.left <= 0.0:
		return
	var agents: HordeAgents = _horde.agents
	var middle: Vector3 = _ring.global_position
	var before: Dictionary = _reach_before
	_reach_before = {}
	for index in _horde.query_circle(middle, _ring.radius + _BAND):
		var serial: int = agents.serials[index]
		var offset: Vector3 = RiftSpots.flat(agents.positions[index] - middle)
		var reach: float = offset.length()
		_reach_before[serial] = reach
		if reach < _ring.radius - 0.25 or float(before.get(serial, INF)) > _ring.radius:
			continue
		var out: Vector3 = offset / maxf(reach, 0.01)
		var speed: float = agents.knock_x[index] * out.x + agents.knock_z[index] * out.z
		if speed >= _KNOCKED and int(_bounces.get(serial, 0)) < MOST_BOUNCES:
			_bounce(index, serial)


func _bounce(index: int, serial: int) -> void:
	var agents: HordeAgents = _horde.agents
	_bounces[serial] = int(_bounces.get(serial, 0)) + 1
	bounce_count += 1
	_hit = 1.0
	var offset: Vector3 = RiftSpots.flat(_ring.player.global_position - agents.positions[index])
	var way: Vector3 = offset.normalized()
	# A knocked body slides on for its speed over the friction.
	var speed: float = clampf((offset.length() - _BEFORE_FISTS) * _FRICTION, 4.0, _FASTEST)
	agents.knock_x[index] = way.x * speed
	agents.knock_z[index] = way.z * speed
	_reach_before[serial] = INF
	AegisFx.streak(self, agents.positions[index], agents.positions[index] + way * 1.6)
	Sfx.play(&"arrow", -10.0)


func _show() -> void:
	if not is_equal_approx(_built_radius, _ring.radius):
		_built_radius = _ring.radius
		_rope.inner_radius = _built_radius - _THICK
		_rope.outer_radius = _built_radius + _THICK
		for n in _POSTS:
			_posts[n].position = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + 0.5) / _POSTS) * _built_radius + Vector3.UP * 0.77
	for n in _ropes.size():
		# They hum after a body has hit them.
		_ropes[n].position.y = _HEIGHTS[n] + sin(Time.get_ticks_msec() * 0.06 + n * 2.0) * 0.07 * _hit
	_look.set_shader_parameter("body", 0.55 + 0.45 * _hit)
	_look.set_shader_parameter("single_strength", _ring.get_shown())
