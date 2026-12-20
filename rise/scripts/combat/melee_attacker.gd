class_name MeleeAttacker
extends Node
## Runs one melee attack at a time: windup, then active, then recovery.
##
## Add as a child node named "MeleeAttacker" and point `hitbox` at the
## MeleeHitbox to use. The player and enemies both use this script.
##
## It knows nothing about combos, input or AI. Something else decides when to
## call start(). This script only handles timing and applying hits.

signal windup_started(step: MeleeAttackStep)
signal hit_window_opened(step: MeleeAttackStep)
signal hit_window_closed(step: MeleeAttackStep)
## The attack ran through all three phases.
signal attack_finished
## The attack was stopped early by cancel().
signal attack_cancelled
signal hit_landed(hurtbox: Hurtbox, hit: HitInfo)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

@export var hitbox: MeleeHitbox
## Scales the damage of every attack. Upgrades change this. 1 is normal.
@export var damage_multiplier: float = 1.0
## Scales the recovery time of every attack. Below 1 recovers faster.
@export var recovery_multiplier: float = 1.0

var _phase: Phase = Phase.IDLE
var _step: MeleeAttackStep
var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	if _phase == Phase.IDLE:
		return

	if _phase == Phase.ACTIVE:
		_apply_hits()

	_time_left -= delta
	if _time_left <= 0.0:
		_enter_next_phase()


func is_attacking() -> bool:
	return _phase != Phase.IDLE


func get_phase() -> Phase:
	return _phase


func start(step: MeleeAttackStep) -> void:
	_step = step
	_phase = Phase.WINDUP
	_time_left = step.windup_time
	windup_started.emit(step)


## Stops the attack immediately. An attack cancelled before its active phase
## never hits.
func cancel() -> void:
	if _phase == Phase.IDLE:
		return

	if _phase == Phase.ACTIVE:
		hit_window_closed.emit(_step)
	_phase = Phase.IDLE
	attack_cancelled.emit()


func _enter_next_phase() -> void:
	match _phase:
		Phase.WINDUP:
			_phase = Phase.ACTIVE
			_time_left = _step.active_time
			hitbox.start_swing()
			hit_window_opened.emit(_step)
		Phase.ACTIVE:
			_phase = Phase.RECOVERY
			_time_left = _step.recovery_time * recovery_multiplier
			hit_window_closed.emit(_step)
		Phase.RECOVERY:
			_phase = Phase.IDLE
			attack_finished.emit()


func _apply_hits() -> void:
	for hurtbox: Hurtbox in hitbox.find_new_targets():
		var hit: HitInfo = _build_hit(hurtbox)
		hurtbox.receive_hit(hit)
		hit_landed.emit(hurtbox, hit)


func _build_hit(hurtbox: Hurtbox) -> HitInfo:
	var attacker: Node3D = owner as Node3D
	var direction: Vector3 = hurtbox.global_position - attacker.global_position
	direction.y = 0.0

	var hit: HitInfo = HitInfo.new()
	hit.source = attacker
	hit.damage = _step.damage * damage_multiplier
	hit.direction = direction.normalized()
	hit.knockback_speed = _step.knockback_speed
	hit.causes_stagger = _step.causes_stagger
	return hit
