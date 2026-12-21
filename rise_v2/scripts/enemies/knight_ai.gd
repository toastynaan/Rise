extends Node
## The brain of the Knight, an adventurer mini-boss.
##
## Add as a child of a BigEnemy, named "AI".
##
## The Knight walks at the player and uses two attacks:
##   Cleave  Up close. A wide circle in front of it, shown before it lands.
##   Charge  From a distance. A straight rush with a warning line. It
##           breaks breakable walls it runs into.

enum State { CHASE, CLEAVE, CHARGE, RECOVER }

@export var move_speed: float = 5.4
@export_group("Cleave")
## The Knight starts a cleave when the player is this close.
@export var cleave_range: float = 3.6
@export var cleave_radius: float = 3.8
@export var cleave_damage: float = 22.0
@export var cleave_windup: float = 0.75
@export_group("Charge")
@export var charge_min_range: float = 9.0
@export var charge_max_range: float = 22.0
@export var charge_cooldown: float = 7.0
@export var charge_damage: float = 28.0
@export_group("")
@export var recover_time: float = 0.8

var _state: State = State.CHASE
var _timer: float = 0.0
var _charge_wait: float = 3.0
var _cleave_center: Vector3 = Vector3.ZERO
var _charge: BossCharge
var _player: PlayerController

@onready var _enemy: BigEnemy = get_parent() as BigEnemy


func _ready() -> void:
	_charge = BossCharge.new(_enemy)
	_charge.damage = charge_damage
	_player = get_tree().get_first_node_in_group("player") as PlayerController


func _physics_process(delta: float) -> void:
	if _player == null or not _enemy.is_alive():
		return
	_charge_wait -= delta
	match _state:
		State.CHASE:
			_chase(delta)
		State.CLEAVE:
			_enemy.hold(delta)
			_timer -= delta
			if _timer <= 0.0:
				_land_cleave()
		State.CHARGE:
			if _charge.tick(_player, delta) != BossCharge.Result.RUNNING:
				_recover(recover_time)
		State.RECOVER:
			_enemy.hold(delta)
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE


func _chase(delta: float) -> void:
	var distance: float = _enemy.get_flat_distance_to(_player.global_position)
	if distance <= cleave_range:
		_start_cleave()
	elif _charge_wait <= 0.0 and distance >= charge_min_range and distance <= charge_max_range:
		_charge_wait = charge_cooldown
		_state = State.CHARGE
		_charge.begin(_player.global_position)
	else:
		_enemy.walk_toward(_player.global_position, move_speed, delta)


func _start_cleave() -> void:
	var direction: Vector3 = _player.global_position - _enemy.global_position
	direction.y = 0.0
	direction = direction.normalized()
	_enemy.face(direction)
	_cleave_center = _enemy.global_position + direction * cleave_radius * 0.6
	_state = State.CLEAVE
	_timer = cleave_windup
	Telegraph.circle(Level.of(self), _cleave_center, cleave_radius, cleave_windup)


func _land_cleave() -> void:
	var offset: Vector3 = _player.global_position - _cleave_center
	if absf(offset.y) < 2.0 and Vector2(offset.x, offset.z).length() <= cleave_radius:
		_player.health.take_damage(cleave_damage)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"cleave")
	_recover(recover_time)


func _recover(seconds: float) -> void:
	_state = State.RECOVER
	_timer = seconds
