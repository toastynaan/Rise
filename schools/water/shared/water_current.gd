class_name WaterCurrent
extends Node3D
## Shallow water that stays on the ground for a while and runs one way. Enemies in it
## are pushed along, so they get to the player later. It deals no damage.
##
##   WaterCurrent.pour_lane(self, from, to, 1.2, 2.0)     half its width, seconds
##   WaterCurrent.pour_pool(self, place, 3.0, 2.0)        it runs outward

## How fast it pushes, in m/s. Heavy enemies and bosses stand in it.
const _PACE: float = 2.3
const _RUNS_OFF: float = 0.5
const _OVER_GROUND: float = 0.07

var _way: Vector3 = Vector3.ZERO
var _half_size: Vector2 = Vector2.ONE
var _time_left: float = 2.0
var _horde: HordeSim
var _pool: WaterPool


static func pour_lane(source: Node, from: Vector3, to: Vector3, half_width: float, seconds: float) -> void:
	var way: Vector3 = (to - from).slide(Vector3.UP)
	if way.length() > 0.5:
		_pour(source, (from + to) * 0.5, way.normalized(), Vector2(half_width, way.length() * 0.5), seconds)


static func pour_pool(source: Node, place: Vector3, radius: float, seconds: float) -> void:
	_pour(source, place, Vector3.ZERO, Vector2(radius, radius), seconds)


static func _pour(source: Node, place: Vector3, way: Vector3, half_size: Vector2, seconds: float) -> void:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null or not horde.nav.is_walkable_at(place):
		return
	var current: WaterCurrent = WaterCurrent.new()
	current._horde = horde
	current._way = way
	current._half_size = half_size
	current._time_left = seconds
	Level.of(source).add_child(current)
	current.global_position = Vector3(place.x, horde.nav.height_at(place) + _OVER_GROUND, place.z)
	if way != Vector3.ZERO:
		current.rotation.y = atan2(-way.x, -way.z)
	GroundTilt.lay(current)


func _ready() -> void:
	_pool = WaterPool.circle(_half_size.x) if _way == Vector3.ZERO else WaterPool.lane(_half_size.x, _half_size.y)
	add_child(_pool)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_pool.let_go(_RUNS_OFF)
		queue_free()
		return
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, _half_size.length()):
		var offset: Vector3 = (agents.positions[index] - global_position).slide(Vector3.UP)
		if _is_inside(offset) and not _horde.is_agent_heavy(index):
			push(_horde, index, _way if _way != Vector3.ZERO else offset.normalized(), _PACE)


## Moves an enemy along at `pace` or faster. Call it every tick.
static func push(horde: HordeSim, index: int, way: Vector3, pace: float) -> void:
	var agents: HordeAgents = horde.agents
	var missing: float = pace - (agents.knock_x[index] * way.x + agents.knock_z[index] * way.z)
	if missing > 0.0:
		agents.knock_x[index] += way.x * missing
		agents.knock_z[index] += way.z * missing


func _is_inside(offset: Vector3) -> bool:
	if _way == Vector3.ZERO:
		return offset.length() <= _half_size.x
	return absf(offset.dot(_way)) <= _half_size.y and absf(offset.dot(_way.cross(Vector3.UP))) <= _half_size.x
