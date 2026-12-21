class_name MeleeEnemyAI
extends Node
## Brain for a simple melee enemy: notice the player, walk up, attack.
##
## Add as a child of the enemy root, named "AI". It uses these siblings:
##
##   Enemy (CharacterBody3D)   <- enemy_body.gd
##   ├── Health                <- health_component.gd
##   ├── Hurtbox               <- hurtbox.gd
##   ├── MeleeAttacker         <- melee_attacker.gd
##   ├── Navigator             <- enemy_navigator.gd
##   └── AI                    <- this script
##
## States:
##   IDLE    -> stands still until the player comes within detection_range.
##   CHASE   -> walks straight at the player. Starts an attack when close.
##   ATTACK  -> stands still while MeleeAttacker runs the attack. The windup
##              is the telegraph. The enemy does not turn during an attack,
##              so stepping aside avoids it.
##   STAGGER -> interrupted by a hit. Cannot act for stagger_time.
##   DEAD    -> cannot be hit. The enemy is removed after corpse_time.
##
## Navigator finds the way around walls where the level has a navigation
## mesh.
##
## Other enemy brains extend this script and change one piece of it. See
## chaser_ai.gd (where to run to) and boss_ai.gd (which attack to use). The
## functions they replace are marked "Override point" below.

signal state_changed(new_state: State)

enum State { IDLE, CHASE, ATTACK, STAGGER, DEAD }

@export var attack: MeleeAttackStep
@export var move_speed: float = 3.2
## The enemy notices the player inside this distance, in meters.
@export var detection_range: float = 16.0
## The enemy gives up when the player is farther than this, in meters.
@export var give_up_range: float = 22.0
## The enemy starts its attack inside this distance, in meters.
@export var attack_range: float = 1.6
## Wait time after an attack before the next one can start.
@export var attack_cooldown: float = 0.8
@export var stagger_time: float = 0.35
## Heavy enemies set this to false. A hit still hurts them but does not
## interrupt them.
@export var can_be_staggered: bool = true
## How long the body stays after death before it is removed.
@export var corpse_time: float = 0.8

var _state: State = State.IDLE
var _target: Node3D
var _cooldown_left: float = 0.0
## Set by alert(). A hunting enemy ignores give_up_range.
var _is_hunting: bool = false
var _stagger_left: float = 0.0

@onready var _body: EnemyBody = get_parent() as EnemyBody
@onready var _health: HealthComponent = $"../Health"
@onready var _hurtbox: Hurtbox = $"../Hurtbox"
@onready var _attacker: MeleeAttacker = $"../MeleeAttacker"
@onready var _navigator: EnemyNavigator = $"../Navigator"


func _ready() -> void:
	_target = PlayerParts.find_player(get_tree())
	_health.died.connect(_on_died)
	_hurtbox.hit_received.connect(_on_hit_received)
	_attacker.attack_finished.connect(_on_attack_finished)


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _target == null:
		return

	match _state:
		State.IDLE:
			if _get_distance_to_target() <= detection_range:
				_set_state(State.CHASE)
		State.CHASE:
			_update_chase()
		State.STAGGER:
			_stagger_left -= delta
			if _stagger_left <= 0.0:
				_set_state(State.CHASE)


func get_state() -> State:
	return _state


## Makes the enemy hunt the player from any distance, and never give up.
## Wave spawners call this on the enemies they create.
func alert() -> void:
	_is_hunting = true
	if _state == State.IDLE:
		_set_state(State.CHASE)


func _update_chase() -> void:
	var distance: float = _get_distance_to_target()

	if distance > give_up_range and not _is_hunting:
		_body.stop_walking()
		_set_state(State.IDLE)
	elif distance > attack_range:
		_body.walk(_navigator.get_direction_to(_get_approach_point()), move_speed)
	else:
		# Close enough. Stand and face the player until the attack is ready.
		_body.stop_walking()
		_body.look_toward(_get_direction_to_target())
		if _cooldown_left <= 0.0:
			_set_state(State.ATTACK)
			_start_attack()


## Override point: the spot the enemy runs to while chasing.
func _get_approach_point() -> Vector3:
	return _target.global_position


## Override point: starts an attack. Called when the enemy is in range.
func _start_attack() -> void:
	_attacker.start(attack)


## Override point: stops whatever attack is running.
func _cancel_attack() -> void:
	_attacker.cancel()


func _get_direction_to_target() -> Vector3:
	var to_target: Vector3 = _target.global_position - _body.global_position
	to_target.y = 0.0
	return to_target.normalized()


func _get_distance_to_target() -> float:
	var to_target: Vector3 = _target.global_position - _body.global_position
	to_target.y = 0.0
	return to_target.length()


func _set_state(new_state: State) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(new_state)


func _on_attack_finished() -> void:
	_cooldown_left = attack_cooldown
	_set_state(State.CHASE)


func _on_hit_received(hit: HitInfo) -> void:
	if _state == State.DEAD:
		return

	_body.apply_knockback(hit.direction * hit.knockback_speed)
	if hit.causes_stagger and can_be_staggered:
		_cancel_attack()
		_body.stop_walking()
		_stagger_left = stagger_time
		_set_state(State.STAGGER)


func _on_died() -> void:
	_set_state(State.DEAD)
	_cancel_attack()
	_body.stop_walking()
	_hurtbox.enabled = false
	# Let the player walk through the body while it disappears.
	_body.collision_layer = 0
	# `false` makes the timer wait while the game is paused.
	get_tree().create_timer(corpse_time, false).timeout.connect(_body.queue_free)
	GameEvents.enemy_died.emit(_body)
