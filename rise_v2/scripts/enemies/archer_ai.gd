extends Node
## The brain of the Archer, an adventurer mini-boss.
##
## Add as a child of a BigEnemy, named "AI".
##
## The Archer keeps its distance and fires volleys. Each shot shows a
## warning line first and stops at the first wall. When the player gets
## close it runs away, then starts again.

enum State { MOVE, AIM, FLEE }

const _WORLD_MASK: int = 1
const _AIM_HEIGHT: float = 1.2

@export var move_speed: float = 6.0
## The Archer walks closer when the player is further away than this.
@export var max_range: float = 20.0
@export_group("Volley")
@export var shots_per_volley: int = 3
@export var shot_windup: float = 0.75
@export var shot_damage: float = 16.0
@export var shot_width: float = 1.4
@export var shot_length: float = 34.0
## Seconds between one volley and the next.
@export var volley_cooldown: float = 2.4
@export_group("Flee")
## The Archer runs when the player is this close.
@export var flee_range: float = 7.0
@export var flee_speed: float = 10.0
@export var flee_time: float = 1.4
@export var flee_cooldown: float = 4.0

var _state: State = State.MOVE
var _timer: float = 0.0
var _volley_wait: float = 2.0
var _flee_wait: float = 0.0
var _shots_left: int = 0
var _warning: Telegraph
var _aim: Vector3 = Vector3.FORWARD
var _aim_length: float = 0.0
var _player: PlayerController

@onready var _enemy: BigEnemy = get_parent() as BigEnemy


func _ready() -> void:
	_player = PlayerController.find(self)


func _physics_process(delta: float) -> void:
	if _player == null or not _enemy.is_alive():
		return
	delta *= EnemyAttacks.tempo
	_volley_wait -= delta
	_flee_wait -= delta
	match _state:
		State.MOVE:
			_move(delta)
		State.AIM:
			_enemy.hold(delta)
			_timer -= delta
			if _timer <= 0.0:
				_loose()
		State.FLEE:
			_flee(delta)


func _move(delta: float) -> void:
	var distance: float = _enemy.get_flat_distance_to(_player.global_position)
	if distance <= flee_range and _flee_wait <= 0.0:
		_state = State.FLEE
		_timer = flee_time
		_flee_wait = flee_cooldown
	elif _volley_wait <= 0.0 and distance <= max_range and _can_see_player():
		_shots_left = shots_per_volley
		_start_shot()
	elif distance > max_range or not _can_see_player():
		_enemy.walk_toward(_player.global_position, move_speed, delta)
	else:
		_enemy.hold(delta)


func _flee(delta: float) -> void:
	var away: Vector3 = _enemy.global_position - _player.global_position
	away.y = 0.0
	away = away.normalized()
	_enemy.velocity.x = away.x * flee_speed * EnemyAttacks.tempo
	_enemy.velocity.z = away.z * flee_speed * EnemyAttacks.tempo
	_enemy.face(away)
	_enemy.move(delta)
	_timer -= delta
	if _timer <= 0.0:
		_state = State.MOVE


## Aims at where the player is now and shows the warning line.
func _start_shot() -> void:
	_aim = _player.global_position - _enemy.global_position
	_aim.y = 0.0
	_aim = _aim.normalized()
	_aim_length = _get_clear_length(_aim)
	_enemy.face(_aim)
	_state = State.AIM
	_timer = shot_windup + _enemy.claim_delay()
	_warning = Telegraph.line(Level.of(self), _enemy.global_position, _aim, _aim_length, shot_width, _timer)


## Stops the volley it is preparing. See BigEnemy.interrupt().
func interrupt() -> bool:
	if _state != State.AIM:
		return false
	if is_instance_valid(_warning):
		_warning.queue_free()
	_shots_left = 0
	_finish_shot()
	return true


func _loose() -> void:
	# A blade of the player's may cut the arrow down on its way.
	_aim_length = ArrowGuard.clip(self, _enemy.global_position + Vector3.UP * _AIM_HEIGHT, _aim, _aim_length)
	# A Debris Storm's stone may stop the arrow and send it back.
	for guard in get_tree().get_nodes_in_group(DebrisStorm.GUARD_GROUP):
		if (guard as DebrisStorm).try_return(_enemy, _aim, _aim_length, shot_damage):
			_finish_shot()
			return
	EnemyAttacks.hit_line(self, _enemy.global_position, _aim, _aim_length, shot_width * 0.5 + 0.4, shot_damage)
	var from: Vector3 = _enemy.global_position + Vector3.UP * _AIM_HEIGHT
	ArrowTrail.spawn(Level.of(self), from, from + _aim * _aim_length)
	Sfx.play(&"arrow", -4.0)
	_finish_shot()


func _finish_shot() -> void:
	_shots_left -= 1
	if _shots_left > 0:
		_start_shot()
	else:
		_volley_wait = volley_cooldown
		_state = State.MOVE


func _can_see_player() -> bool:
	var to_player: Vector3 = _player.global_position - _enemy.global_position
	to_player.y = 0.0
	return _get_clear_length(to_player.normalized()) >= to_player.length()


## How far a shot in `direction` flies before it meets a wall.
func _get_clear_length(direction: Vector3) -> float:
	var from: Vector3 = _enemy.global_position + Vector3.UP * _AIM_HEIGHT
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + direction * shot_length, _WORLD_MASK)
	var result: Dictionary = _enemy.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return shot_length
	var hit_point: Vector3 = result["position"]
	return from.distance_to(hit_point)
