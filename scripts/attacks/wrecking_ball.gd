class_name WreckingBall
extends Node3D
## One heavy enemy, or a ball of light ones, swung around the player as if
## on a chain. It throws what it hits. Every blow wears the bodies in it.
##
## Made in code by Telekinetic Grasp: set the values below, then add it to
## the level. It frees itself when it is let go or worn out.

const _RADIUS: float = 4.2
const _SPIN_SPEED: float = 4.6
const _HEIGHT: float = 1.5
## From the middle of a body down to its feet, which is where it is held.
const _HANG_LOW: float = 1.0
const _CARRY_SPEED: float = 32.0
const _HIT_RADIUS: float = 1.6
## The same enemy is not hit again for this long, in seconds.
const _HIT_GAP: float = 0.5
const _LIFT: float = 0.5
const _WALL_FORCE: float = 20.0
## Share of its full health a heavy body loses for each enemy it hits.
const _WEAR: float = 0.025
## A ball of light bodies loses one for this many enemies it hits.
const _HITS_PER_BODY: int = 4
const _CHAIN_WIDTH: float = 0.13
const _BALL_SIZE: float = 0.75

var player: PlayerController
## Serials of the bodies in the ball.
var bodies: Array[int] = []
## Built by the ability. Dealt to everything the ball meets.
var hit: HitInfo
## 1 or -1: which way around it goes.
var spin: float = 1.0
var angle: float = 0.0
## Seconds before it is let go. INF for one that never stops.
var time_left: float = 3.0
## Damage and reach of the landing when it is let go.
var landing_damage: float = 0.0
var landing_radius: float = 2.5

## Seconds before each enemy can be hit again, by serial or instance id.
var _recent: Dictionary = {}
var _hits: int = 0
var _horde: HordeSim
var _chain: MeshInstance3D
var _halo: MeshInstance3D


func _ready() -> void:
	_horde = HordeSim.find(self)
	var link: CylinderMesh = CylinderMesh.new()
	link.top_radius = 1.0
	link.bottom_radius = 0.6
	link.height = 1.0
	link.radial_segments = 10
	_chain = ForceLook.make_visual(link, ForceLook.beam(0.9, 0.0, 3.0))
	add_child(_chain)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.25
	ball.height = 2.5
	_halo = ForceLook.make_visual(ball, ForceLook.air(0.05, 0.5))
	add_child(_halo)
	global_position = _get_slot()
	reset_physics_interpolation()
	_place_chain()
	Sfx.play(&"grasp")


func is_heavy() -> bool:
	return bodies.size() == 1


func _physics_process(delta: float) -> void:
	time_left -= delta
	_drop_the_dead()
	if bodies.is_empty():
		queue_free()
		return
	if time_left <= 0.0:
		_let_go()
		return
	angle += spin * _SPIN_SPEED * delta
	global_position = _get_slot()
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		_horde.bodies.carry(index, global_position + _get_offset(n) + Vector3.DOWN * _HANG_LOW, _CARRY_SPEED)
	_place_chain()
	for key: int in _recent.keys():
		_recent[key] -= delta
		if _recent[key] <= 0.0:
			_recent.erase(key)
	_strike()


## Where the ball is on its circle. A wall in the way pulls it in.
func _get_slot() -> Vector3:
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var origin: Vector3 = player.global_position
	var reach: float = _RADIUS
	while reach > 1.2 and not _horde.nav.is_walkable_at(origin + outward * reach):
		if is_heavy():
			Destruction.blast(get_tree(), origin + outward * reach, 1.0, _WALL_FORCE)
		reach -= 0.6
	return origin + outward * reach + Vector3.UP * _HEIGHT


## The place of one body in the ball. Bodies are spread over a small
## sphere so that it looks packed.
func _get_offset(n: int) -> Vector3:
	if is_heavy():
		return Vector3.ZERO
	var height: float = 1.0 - 2.0 * (n + 0.5) / bodies.size()
	var around: float = n * 2.4 + angle * 2.0
	var width: float = sqrt(1.0 - height * height)
	return Vector3(cos(around) * width, height, sin(around) * width) * _BALL_SIZE


func _strike() -> void:
	var agents: HordeAgents = _horde.agents
	var ahead: Vector3 = Vector3(-sin(angle), 0.0, cos(angle)) * spin
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var push: Vector3 = (ahead + outward * 0.6).normalized()
	hit.throws = true
	hit.lift = _LIFT
	for index in _horde.query_circle(global_position, _HIT_RADIUS):
		var serial: int = agents.serials[index]
		if _recent.has(serial) or serial in bodies or agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
			continue
		_recent[serial] = _HIT_GAP
		_horde.damage_agent(index, hit, push)
		_wear()
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _recent.has(key) and enemy.get_flat_distance_to(global_position) <= _HIT_RADIUS + enemy.radius:
			_recent[key] = _HIT_GAP
			enemy.take_hit(hit, push)
			_wear()
			Sfx.play(&"impact")


## The bodies in the ball pay for every blow.
func _wear() -> void:
	_hits += 1
	Sfx.play(&"impact", -8.0)
	var index: int = _horde.agents.find(bodies[bodies.size() - 1]) if not bodies.is_empty() else -1
	if index == -1:
		return
	var wear: HitInfo = HitInfo.new()
	wear.is_secondary = true
	wear.source = hit.source
	if is_heavy():
		wear.damage = _horde.agents.max_healths[index] * _WEAR
	elif _hits % _HITS_PER_BODY == 0:
		wear.damage = _horde.agents.max_healths[index] * 3.0
	else:
		return
	_horde.damage_agent(index, wear, Vector3.ZERO)
	_drop_the_dead()


func _drop_the_dead() -> void:
	for n in range(bodies.size() - 1, -1, -1):
		if _horde.agents.find(bodies[n]) == -1:
			bodies.remove_at(n)


## Throws the ball at the thickest group, or straight on.
func _let_go() -> void:
	var target: Vector3 = Targeting.densest(self, global_position, 16.0, 3.0)
	if not Targeting.found(target):
		target = global_position + Vector3(-sin(angle), 0.0, cos(angle)) * spin * 10.0
	target.y = _horde.nav.height_at(target)
	for serial in bodies:
		var index: int = _horde.agents.find(serial)
		var offset: Vector3 = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * (bodies.size() - 1) * 0.12
		_horde.bodies.force.lob(index, target + offset, landing_damage, landing_radius, hit.source)
	GameEvents.camera_shake_requested.emit(0.3)
	queue_free()


## Stretches the chain from the player's chest to the ball.
func _place_chain() -> void:
	var chest: Vector3 = player.global_position + Vector3.UP * 1.2
	_chain.global_transform = ForceLook.stretch(chest, global_position, _CHAIN_WIDTH)
