class_name IceRow
extends Node3D
## A row of ice spikes that runs along the floor and strikes each enemy it
## reaches once. Glacier Breaker and Ice Age use it.
##
##   var row: IceRow = IceRow.new()
##   row.hit = make_hit(...)
##   row.direction = way        flat, length 1
##   row.length = 8.0
##   row.release(self, place)
##
## The extras are optional. Rows that share one `forks` array have one
## count of forks between them. Spikes never count as walls.

const _SPEED: float = 34.0
const _SPIKE_GAP: float = 0.72
const _FORK_ANGLE: float = 0.5
const _FORK_LENGTH: float = 5.0
const _STAND_BEAT: float = 0.3
const _SHORT_STAND: float = 0.55
## Spikes next to each other, and how big the first and the last of a row are.
const _ABREAST: int = 3
const _FIRST: float = 0.7
const _LAST: float = 1.6

var hit: HitInfo
var direction: Vector3 = Vector3.FORWARD
var length: float = 8.0
var half_width: float = 1.2
## Seconds the spikes stay standing, and what they do to those between them.
var stand_time: float = 0.0
var stand_hit: HitInfo
## How many forks are left, in an array of one number that rows share.
var forks: Array[int] = [0]
## Above 0 it breaks marked walls that this force is strong enough for.
var wall_force: float = 0.0
## Optional. Raises one spike in place of IceSpikes.raise, which has the same
## arguments after the first.
var raise: Callable
## Optional. Called once the row has grown, with where it starts and ends.
var on_grown: Callable

var _horde: HordeSim
var _origin: Vector3
var _run: float = 0.0
var _ground: FrozenGround
var _shown: float = 0.0
var _touched: Dictionary = {}
var _standing: CutOnce = CutOnce.new()
var _stand_wait: float = 0.0
var _is_ended: bool = false


func release(source: Node, place: Vector3) -> void:
	_origin = place
	Level.of(source).add_child(self)


func _ready() -> void:
	_horde = HordeSim.find(self)
	_standing.again_after = 0.8
	_break_ground()


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	if not _is_ended:
		var from: float = _run
		_run = minf(_run + _SPEED * delta, length)
		var front: Vector3 = _origin + direction * _run
		_show_to(_run)
		if wall_force > 0.0:
			Destruction.blast(get_tree(), front, half_width + 0.8, wall_force)
		_is_ended = _strike(_origin + direction * from, front) or _run >= length or not _horde.nav.is_walkable_at(front)
		if _is_ended and is_instance_valid(_ground):
			_ground.stop()
		if _is_ended and on_grown.is_valid():
			on_grown.call(_origin, _origin + direction * _run)
		return
	stand_time -= delta
	_stand_wait -= delta
	if stand_time <= 0.0 or stand_hit == null:
		queue_free()
	elif _stand_wait <= 0.0:
		_stand_wait = _STAND_BEAT
		_standing.strip(self, _origin, _origin + direction * _run, half_width, stand_hit, direction)


## Returns true if the row forked, and so ends here.
func _strike(from: Vector3, to: Vector3) -> bool:
	var fork_at: Vector3 = Vector3.INF
	var ice: IceRules = _horde.status.ice
	for index in _horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5 + half_width):
		var serial: int = _horde.agents.serials[index]
		if _touched.has(serial) or Hits.distance_to_line(_horde.agents.positions[index], from, to) > half_width:
			continue
		_touched[serial] = true
		if ice.is_iced(index) and forks[0] > 0:
			fork_at = _horde.agents.positions[index]
		_horde.damage_agent(index, hit, direction)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if _touched.has(key) or Hits.distance_to_line(enemy.global_position, from, to) > half_width + enemy.radius:
			continue
		_touched[key] = true
		if ice.get_boss_ice(enemy) != null and forks[0] > 0:
			fork_at = to
		enemy.take_hit(hit, direction)
	if fork_at == Vector3.INF:
		return false
	forks[0] -= 1
	_fork(fork_at)
	return true


## Two rows run on from here. They skip what this row has already struck.
func _fork(place: Vector3) -> void:
	for turn: float in [-_FORK_ANGLE, _FORK_ANGLE]:
		var row: IceRow = IceRow.new()
		row.hit = hit
		row.direction = direction.rotated(Vector3.UP, turn)
		row.length = maxf(length - _run, _FORK_LENGTH)
		row.half_width = half_width
		row.stand_time = stand_time
		row.stand_hit = stand_hit
		row.forks = forks
		row.wall_force = wall_force
		row.raise = raise
		row.on_grown = on_grown
		row._touched = _touched
		row.release(self, place)
	IceSpikes.ring(self, place, 0.7, 1.4, 0.5)
	FrostFx.burst(self, place, 1.8)


## Spikes rise behind the front. They lean the way the row runs, and the last ones are
## the longest.
func _show_to(run: float) -> void:
	var side: Vector3 = direction.cross(Vector3.UP)
	while _shown < run:
		_shown += _SPIKE_GAP
		var growth: float = lerpf(_FIRST, _LAST, _shown / length)
		for n in _ABREAST:
			var across: float = (n - 1) * half_width * 0.55 + randf_range(-0.22, 0.22)
			var place: Vector3 = _origin + direction * (_shown + randf_range(-0.25, 0.25)) + side * across
			if not _horde.nav.is_walkable_at(place):
				continue
			place.y = _horde.nav.height_at(place)
			var tall: float = (1.55 if n == 1 else 0.95) * growth * randf_range(0.8, 1.2)
			_raise_spike(place, tall, across, side)


func _raise_spike(place: Vector3, tall: float, across: float, side: Vector3) -> void:
	var seconds: float = maxf(stand_time, _SHORT_STAND)
	if raise.is_valid():
		raise.call(place, tall, tall * randf_range(0.32, 0.42), seconds, direction * 0.3 + side * across * 0.25)
		return
	IceSpikes.raise(self, place, tall * 1.35, tall * randf_range(0.46, 0.62), seconds, direction * randf_range(0.55, 1.0) + side * across * 0.45)
	var away: Vector3 = direction * randf_range(1.0, 6.0) + side * across * 3.0 + Vector3.UP * randf_range(3.0, 7.0)
	WaterShed.of(self).splinters.add(place + Vector3.UP * tall * 0.5, away, randf_range(0.14, 0.42), 0.0, place.y + 0.05)


## The ground breaks open under the whole row as it runs.
func _break_ground() -> void:
	if not raise.is_valid():
		_ground = FrozenGround.split(self, _origin, _origin + direction * length, half_width * 1.15, length / _SPEED, maxf(stand_time, _SHORT_STAND) + 0.5)
