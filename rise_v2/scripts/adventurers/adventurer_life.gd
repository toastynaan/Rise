class_name AdventurerLife
extends Node
## What an adventurer does when it is not fighting the player: it follows its
## party, cuts through the swarm, fights rivals and runs when it is nearly
## dead.
##
## It is a child of a BigEnemy, named "Life", next to that enemy's own "AI".
## The AI only knows how to fight the player. It runs while the player is
## the target and sleeps otherwise.

enum Mode { TRAVEL, HUNT, RUN }

const _SIGHT: float = 21.0
## It gives up on a player who is further away than this.
const _LEASH: float = 36.0
const _WALK_SPEED: float = 4.4
const _RUN_SPEED: float = 9.5
const _RUN_BELOW: float = 0.25
const _RUN_SECONDS: float = 7.0
const _SAFE_RANGE: float = 40.0
const _HEALS_TO: float = 0.6
## The chance that it runs when its leader dies.
const _HEART_LOST: float = 0.45
const _THINK_EVERY: float = 0.3
## The swarm's bites, compared to what they do to the player.
const _SWARM_HARM: float = 0.7
const _MOST_BITERS: int = 6
## The swarm within this range comes for the adventurer, unless the player
## is closer to it than _PLAYER_FIRST.
const _LURE_RANGE: float = 9.0
const _PLAYER_FIRST: float = 9.0

var enemy: BigEnemy
var party: AdventurerParty
## Its place in the party.
var number: int = 0
var has_run: bool = false

var _mode: Mode = Mode.TRAVEL
var _player: PlayerController
var _horde: HordeSim
var _strikes: AdventurerStrikes
var _blocker: HordeBlockers.Blocker = HordeBlockers.Blocker.new()
var _think_wait: float = 0.0
var _run_left: float = 0.0
var _run_way: Vector3 = Vector3.ZERO
var _has_shown: bool = false


static func spawn(source: Node, of_party: AdventurerParty, scene: PackedScene, place: Vector3, its_name: String) -> AdventurerLife:
	var body: BigEnemy = scene.instantiate() as BigEnemy
	body.display_name = "%s  ·  %s" % [its_name, body.display_name]
	var life: AdventurerLife = AdventurerLife.new()
	life.name = "Life"
	life.enemy = body
	life.party = of_party
	body.add_child(life)
	Level.of(source).add_child(body)
	body.global_position = place
	body.reset_physics_interpolation()
	return life


func _ready() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)
	_strikes = AdventurerStrikes.new(self)
	_blocker.radius = enemy.radius
	_horde.blockers.list.append(_blocker)
	enemy.died.connect(func(_enemy: BigEnemy) -> void: _horde.blockers.list.erase(_blocker))
	_set_ai(false)


func _exit_tree() -> void:
	_horde.blockers.list.erase(_blocker)


func _physics_process(delta: float) -> void:
	if not enemy.is_alive() or self not in party.lives:
		return
	_blocker.position = enemy.global_position
	_think_wait -= delta
	if _think_wait <= 0.0:
		_think_wait = _THINK_EVERY
		_think()
		_draw_swarm()
		_take_bites(_THINK_EVERY)
		if not enemy.is_alive():
			return
	_strikes.step(delta * EnemyAttacks.tempo)
	match _mode:
		Mode.TRAVEL:
			_travel(delta)
		Mode.RUN:
			_run(delta)


## Its leader is dead. It may run.
func lose_heart() -> void:
	if not has_run and randf() < _HEART_LOST:
		_start_running()


func is_hunting() -> bool:
	return _mode == Mode.HUNT


func _think() -> void:
	var gap: float = enemy.get_flat_distance_to(_player.global_position)
	if _mode == Mode.RUN:
		return
	if enemy.health.get_ratio() < _RUN_BELOW and not has_run:
		_start_running()
	elif _mode == Mode.TRAVEL and gap < _SIGHT and not _player.health.is_dead():
		_hunt()
	elif _mode == Mode.HUNT and gap > _LEASH:
		_mode = Mode.TRAVEL
		_set_ai(false)


func _hunt() -> void:
	_mode = Mode.HUNT
	_set_ai(true)
	if not _has_shown:
		_has_shown = true
		GameEvents.boss_awakened.emit(enemy)
	# The others join in.
	for other in party.lives:
		if other._mode == Mode.TRAVEL:
			other._hunt()


func _travel(delta: float) -> void:
	var goal: Vector3 = party.get_waypoint()
	var is_leader: bool = party.lives[0] == self
	if not is_leader:
		goal = party.lives[0].enemy.global_position
	var way: Vector3 = (goal - enemy.global_position).slide(Vector3.UP)
	var stop: float = 0.6
	if not is_leader:
		stop = 3.0 + number * 0.8
	if way.length() < stop or (is_leader and party.is_waiting()):
		enemy.hold(delta)
		return
	_walk(way.normalized(), _WALK_SPEED, delta)


func _start_running() -> void:
	_mode = Mode.RUN
	has_run = true
	_run_left = _RUN_SECONDS
	_set_ai(false)
	GameEvents.announced.emit("%s RUNS" % enemy.display_name.get_slice("  ·  ", 0).to_upper())


func _run(delta: float) -> void:
	_run_left -= delta
	var away: Vector3 = (enemy.global_position - _player.global_position).slide(Vector3.UP).normalized()
	_run_way = _find_open_way(away)
	_walk(_run_way, _RUN_SPEED, delta)
	if _run_left > 0.0:
		return
	_mode = Mode.TRAVEL
	if enemy.get_flat_distance_to(_player.global_position) > _SAFE_RANGE:
		enemy.health.set_ratio(_HEALS_TO)


## The way closest to `wanted` that is open a few meters ahead.
func _find_open_way(wanted: Vector3) -> Vector3:
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var way: Vector3 = wanted.rotated(Vector3.UP, turn)
		if _horde.nav.has_clear_line(enemy.global_position, enemy.global_position + way * 5.0):
			return way
	return wanted


func _walk(way: Vector3, speed: float, delta: float) -> void:
	var pace: float = speed * enemy.status.get_speed_scale() * EnemyAttacks.tempo
	enemy.velocity.x = way.x * pace
	enemy.velocity.z = way.z * pace
	enemy.face(way)
	enemy.move(delta)


func _draw_swarm() -> void:
	var place: Vector3 = enemy.global_position
	var ticks: int = ceili(_THINK_EVERY * Engine.physics_ticks_per_second) + 2
	for index in _horde.query_circle(place, _LURE_RANGE):
		if _horde.get_agent_position(index).distance_to(_player.global_position) > _PLAYER_FIRST:
			_horde.lure(index, place, ticks)


## The swarm bites whoever stands in it.
func _take_bites(seconds: float) -> void:
	var harm: float = 0.0
	for index in _blocker.touching.slice(0, _MOST_BITERS):
		if index < _horde.get_count() and _horde.agents.healths[index] > 0.0:
			harm += _horde.agents.damages[index]
	if harm > 0.0:
		enemy.health.take_damage(harm * _SWARM_HARM * _horde.damage_scale * seconds)


func _set_ai(is_on: bool) -> void:
	enemy.get_node("AI").set_physics_process(is_on)
