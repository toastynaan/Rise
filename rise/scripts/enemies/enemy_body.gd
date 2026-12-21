class_name EnemyBody
extends CharacterBody3D
## Moves an enemy: walking, turning, knockback and gravity.
##
## Attach to the enemy's root CharacterBody3D. The whole enemy turns to face
## where it is going, so child nodes such as the attack hitbox turn with it.
## Forward is -Z.
##
## This script does not decide anything. The AI node tells it where to walk
## and where to look, and this script does the moving.

## How quickly the enemy turns toward its look direction.
@export var turn_speed: float = 10.0
## How quickly knockback fades, in m/s per second.
@export var knockback_friction: float = 30.0
## Scales every push this enemy takes. 1 is normal, 0 cannot be pushed.
@export var knockback_scale: float = 1.0
@export var gravity: float = 24.0
@export var max_fall_speed: float = 40.0

var _walk_velocity: Vector3 = Vector3.ZERO
var _knockback_velocity: Vector3 = Vector3.ZERO
var _look_direction: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)
	velocity.x = _walk_velocity.x + _knockback_velocity.x
	velocity.z = _walk_velocity.z + _knockback_velocity.z

	if not is_on_floor():
		velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)

	move_and_slide()
	_turn_toward_look_direction(delta)


## The enemy's Health node. Scripts outside the enemy scene use this and
## get_ai() rather than node paths.
func get_health() -> HealthComponent:
	return $Health as HealthComponent


func get_ai() -> MeleeEnemyAI:
	return $AI as MeleeEnemyAI


## Walks in a flat direction at a speed in m/s, and looks that way.
func walk(direction: Vector3, speed: float) -> void:
	_walk_velocity = direction * speed
	look_toward(direction)


func stop_walking() -> void:
	_walk_velocity = Vector3.ZERO


## Turns to face a flat direction without walking.
func look_toward(direction: Vector3) -> void:
	_look_direction = direction


## Pushes the enemy. The push fades out by knockback_friction.
func apply_knockback(push_velocity: Vector3) -> void:
	_knockback_velocity = push_velocity * knockback_scale


func _turn_toward_look_direction(delta: float) -> void:
	if _look_direction.is_zero_approx():
		return

	var target_yaw: float = atan2(-_look_direction.x, -_look_direction.z)
	var weight: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, target_yaw, weight)
