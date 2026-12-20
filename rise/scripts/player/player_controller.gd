class_name PlayerController
extends CharacterBody3D
## The player's body. It owns the velocity and applies all movement.
##
## Attach this script to the Player root. Each child below decides one thing.
## This script asks them and moves the body:
##
##   Player (CharacterBody3D)
##   ├── Input (Node)           <- player_input.gd, reads keys and mouse buttons
##   ├── VisualRoot (Node3D)    <- player_facing.gd, turns the model
##   ├── CameraPivot (Node3D)   <- camera_rig.gd
##   ├── Walk (Node)            <- player_walk.gd, walk and sprint speed
##   ├── Dodge (Node)           <- player_dodge.gd
##   ├── Jump (Node)            <- player_jump.gd
##   ├── Combat (Node)          <- player_combat.gd, the sword combo
##   ├── Targeting (Node3D)     <- player_targeting.gd, aim assist
##   ├── Ability (Node3D)       <- player_ability.gd, the ground slam
##   └── Hurtbox (Area3D)       <- hurtbox.gd
##
## The Player root never rotates. Only VisualRoot turns, so collision stays
## the same no matter which way the character faces.
##
## Animation should read from the getters below and must not drive movement.
## Scripts outside this scene find the player through PlayerParts.

## How quickly an attack's forward lunge slows down, in m/s per second.
@export var attack_friction: float = 30.0

var _move_direction: Vector3 = Vector3.ZERO
var _is_sprinting: bool = false

@onready var _input: PlayerInput = $Input
@onready var _facing: PlayerFacing = $VisualRoot
@onready var _camera_rig: CameraRig = $CameraPivot
@onready var _walk: PlayerWalk = $Walk
@onready var _dodge: PlayerDodge = $Dodge
@onready var _jump: PlayerJump = $Jump
@onready var _combat: PlayerCombat = $Combat
@onready var _targeting: PlayerTargeting = $Targeting
@onready var _ability: PlayerAbility = $Ability
@onready var _hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	# Each button press goes to the node that handles it.
	_input.dodge_pressed.connect(_dodge.request)
	_input.jump_pressed.connect(_jump.request)
	_input.attack_pressed.connect(_combat.request_attack)
	_input.ability_pressed.connect(_ability.request)

	_dodge.started.connect(_on_dodge_started)
	_dodge.ended.connect(_on_dodge_ended)
	_combat.attack_started.connect(_on_attack_started)
	_hurtbox.hit_received.connect(_on_hit_received)


func _physics_process(delta: float) -> void:
	_move_direction = _get_move_direction()
	_is_sprinting = _input.is_sprint_held() and _move_direction.length() > 0.1

	_update_dodge(delta)
	if _dodge.is_active():
		_set_horizontal_velocity(_dodge.get_direction() * _dodge.get_speed())
	elif is_attacking():
		_slow_horizontal_velocity(attack_friction * delta)
	else:
		_set_horizontal_velocity(_walk.get_next_velocity(_get_horizontal_velocity(), _move_direction, _is_sprinting, is_on_floor(), delta))

	_update_vertical_velocity(delta)
	move_and_slide()
	_update_facing(delta)


func is_dodging() -> bool:
	return _dodge.is_active()


## True during a sword attack or the ability. Normal movement is locked.
func is_attacking() -> bool:
	return _combat.is_attacking() or _ability.is_active()


## True when the player is free to start a sword attack or the ability.
## Always false while input is switched off, for example after death.
func can_start_action() -> bool:
	return _input.enabled and is_on_floor() and not _dodge.is_active() and not is_attacking()


func is_sprinting() -> bool:
	return _is_sprinting and not _dodge.is_active() and not is_attacking()


func get_horizontal_speed() -> float:
	return _get_horizontal_velocity().length()


## The direction the character model is facing, flat on the ground.
func get_facing_direction() -> Vector3:
	return _facing.get_direction()


## Where the player is steering. With no input, this is the facing direction.
func get_aim_direction() -> Vector3:
	if _move_direction.length() > 0.1:
		return _move_direction.normalized()
	return get_facing_direction()


## Turns the movement keys into a world direction relative to the camera.
## The length is between 0 and 1.
func _get_move_direction() -> Vector3:
	var input_vector: Vector2 = _input.get_move_vector()
	var local_direction: Vector3 = Vector3(input_vector.x, 0.0, input_vector.y)
	return _camera_rig.get_flat_basis() * local_direction


func _update_dodge(delta: float) -> void:
	if _dodge.wants_to_start() and _input.enabled and is_on_floor():
		_dodge.start(get_aim_direction())
	_dodge.tick(delta)


func _update_vertical_velocity(delta: float) -> void:
	var can_jump: bool = _input.enabled and not _dodge.is_active() and not is_attacking()
	velocity.y = _jump.get_next_vertical_speed(velocity.y, is_on_floor(), can_jump, delta)


func _update_facing(delta: float) -> void:
	# An attack keeps the direction it started with.
	if is_attacking():
		return

	if _dodge.is_active():
		_facing.turn_toward(_dodge.get_direction(), delta)
	elif _move_direction.length() > 0.1:
		_facing.turn_toward(_move_direction, delta)


func _get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func _set_horizontal_velocity(horizontal_velocity: Vector3) -> void:
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z


func _slow_horizontal_velocity(amount: float) -> void:
	_set_horizontal_velocity(_get_horizontal_velocity().move_toward(Vector3.ZERO, amount))


func _on_dodge_started(_direction: Vector3) -> void:
	# A dodge always wins over an attack or the ability.
	_combat.cancel_attack()
	_ability.cancel()


func _on_dodge_ended() -> void:
	# Drop back to walking speed so the dodge ends crisply instead of sliding.
	_set_horizontal_velocity(_get_horizontal_velocity().limit_length(_walk.walk_speed))


func _on_attack_started(step: MeleeAttackStep, _step_index: int) -> void:
	# Aim assist: turn to the nearest enemy and step up to it. With no enemy
	# near, attack where the player is steering, with a short step forward.
	var direction: Vector3 = get_aim_direction()
	var lunge_speed: float = step.lunge_speed
	var target: Hurtbox = _targeting.find_target()
	if target != null:
		direction = _targeting.get_direction_to(target)
		lunge_speed = _targeting.get_closing_speed(target, attack_friction)
	_facing.face_instantly(direction)
	_set_horizontal_velocity(direction * lunge_speed)


func _on_hit_received(hit: HitInfo) -> void:
	_set_horizontal_velocity(_get_horizontal_velocity() + hit.direction * hit.knockback_speed)
