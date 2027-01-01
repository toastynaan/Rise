class_name ReturnFlame
extends Node3D
## Round Trip: the flame that runs from the far crowd back to the player and
## burns everything on its way, each enemy once. Behind a wall it takes the
## way that the swarm takes. Made by the Fireball ability.

const GROUP: StringName = &"return_flames"
const MOST: int = 14
const _SPEED: float = 17.0
const _LONGEST: float = 3.5
const _END: float = 1.0
const _HEIGHT: float = 0.75
const _TAIL: float = 2.6
const _LOOK_TICKS: int = 6

var hit: HitInfo
var half_width: float = 1.1

var _age: float = 0.0
var _tick: int = 0
var _is_clear: bool = false
var _way: Vector3 = Vector3.ZERO
var _burned: CutOnce = CutOnce.new()
var _horde: HordeSim
var _player: PlayerController
var _tail: Node3D


static func has_room(source: Node) -> bool:
	return source.get_tree().get_nodes_in_group(GROUP).size() < MOST


func start(source: Node, place: Vector3) -> void:
	add_to_group(GROUP)
	Level.of(source).add_child(self)
	global_position = place + Vector3.UP * _HEIGHT
	reset_physics_interpolation()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
	var ball: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
	ball.scale = Vector3.ONE * 0.42
	add_child(ball)
	_tail = Node3D.new()
	add_child(_tail)
	var flames: MeshInstance3D = FireLook.make_visual(FireLook.funnel(), FireLook.wall(5.0, 2.0))
	flames.basis = Basis(Vector3.RIGHT * 0.55, Vector3.BACK * _TAIL, Vector3.DOWN * 0.55)
	flames.position = Vector3.BACK * _TAIL * 0.42
	_tail.add_child(flames)


func _physics_process(delta: float) -> void:
	_age += delta
	var here: Vector3 = global_position
	var home: Vector3 = _player.global_position
	if _age > _LONGEST or RiftSpots.flat_distance(here, home) < _END:
		FireFx.embers(self, here)
		queue_free()
		return
	if _tick % _LOOK_TICKS == 0:
		_is_clear = _horde.nav.has_clear_line(here, home)
	_tick += 1
	var goal: Vector3 = RiftSpots.flat(home - here).normalized()
	if not _is_clear:
		goal = _horde.get_flow_direction(here)
	if goal.length_squared() > 0.01:
		_way = goal if _way == Vector3.ZERO else _way.lerp(goal, minf(delta * 14.0, 1.0)).normalized()
	var next: Vector3 = here + _way * _SPEED * delta
	if not _horde.nav.is_walkable_at(next) and goal.length_squared() > 0.01:
		_way = goal
		next = here + goal * _SPEED * delta
	next.y = _horde.nav.height_at(next) + _HEIGHT
	_burned.strip(self, here, next, half_width, hit, _way)
	global_position = next
	if _way.length_squared() > 0.01:
		_tail.look_at(next + _way, Vector3.UP)


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position, 1.0)
