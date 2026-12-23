class_name DeadStar
extends Node3D
## What Pocket Dimension swallowed, crushed into a ball. It flies where the
## camera looks and collapses at the first tough enemy, at a wall or at the
## end of its way. The more bodies inside, the harder. They die in it.
##
## Made by Pocket Dimension: create it, set the values, add it to the level.

const _SPEED: float = 15.0
const _RANGE: float = 16.0
const _BLAST: float = 4.6
const _TOUCH: float = 1.0
const _PULL: float = 12.0
## A tough enemy takes no more than this many bodies' worth.
const _MOST_FOR_TOUGH: int = 20

var store: RiftStore
var direction: Vector3 = Vector3.FORWARD
## The collapse without any bodies.
var hit: HitInfo
## What each body adds to it.
var body_damage: float = 9.0

var _travelled: float = 0.0
var _horde: HordeSim
var _ball: MeshInstance3D
var _floor: MeshInstance3D


func _ready() -> void:
	_horde = HordeSim.find(self)
	_ball = VoidLook.make_ball(1.7)
	_ball.scale = Vector3.ONE * (0.4 + 0.012 * store.get_count())
	_ball.position.y = 1.2
	add_child(_ball)
	_floor = VoidLook.make_floor(0.5, 6.0)
	_floor.scale = Vector3(1.8, 1.0, 1.8)
	_floor.position.y = 0.1
	add_child(_floor)
	reset_physics_interpolation.call_deferred()
	Sfx.play(&"bolt", -2.0)


func _exit_tree() -> void:
	if store != null:
		store.let_out(global_position)


func _physics_process(delta: float) -> void:
	var next: Vector3 = global_position + direction * _SPEED * delta
	_travelled += _SPEED * delta
	var is_blocked: bool = not _horde.nav.is_walkable_at(next + direction * 0.5)
	if not is_blocked:
		next.y = lerpf(global_position.y, _horde.nav.height_at(next), 0.2)
		global_position = next
	_horde.pull_circle(global_position, 2.5, _PULL)
	if is_blocked or _travelled >= _RANGE or _meets_tough():
		_collapse()


func _meets_tough() -> bool:
	for index in _horde.query_circle(global_position, _TOUCH + 0.6):
		if _horde.is_agent_heavy(index):
			return true
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= enemy.radius + _TOUCH:
			return true
	return false


func _collapse() -> void:
	var bodies: int = store.get_count()
	store.let_out(global_position)
	store = null
	var for_all: HitInfo = PortalShots.copy_hit(hit, 1.0)
	for_all.damage += body_damage * bodies
	var for_tough: HitInfo = PortalShots.copy_hit(hit, 1.0)
	for_tough.damage += body_damage * mini(bodies, _MOST_FOR_TOUGH)
	CrushLater.book(self, global_position, _BLAST, for_all, for_tough, 3)
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.04)
	queue_free()
