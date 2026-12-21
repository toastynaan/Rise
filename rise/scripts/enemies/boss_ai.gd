class_name BossAI
extends MeleeEnemyAI
## Brain for the boss. It works like MeleeEnemyAI with two changes.
##
## 1. Two attacks. Most attacks are the normal one in front (`attack`, run
##    by MeleeAttacker). Every few attacks it uses a shockwave all around
##    itself (`shockwave`, run by ShockwaveAttacker).
## 2. Phase two. Below phase_two_health_ratio it moves faster, rests less
##    between attacks, and uses the shockwave more often.
##
## Expected siblings, on top of the ones MeleeEnemyAI needs:
##
##   ├── ShockwaveHitbox     <- melee_hitbox.gd, a round area around the boss
##   └── ShockwaveAttacker   <- melee_attacker.gd, uses ShockwaveHitbox

signal phase_two_started

## The shockwave's damage, timing and knockback.
@export var shockwave: MeleeAttackStep
## Every Nth attack is a shockwave. 3 means two normal attacks, then one.
@export var shockwave_every: int = 3

@export_group("Phase two")
## Phase two starts when health falls to this share of the maximum.
@export_range(0.0, 1.0) var phase_two_health_ratio: float = 0.5
@export var phase_two_shockwave_every: int = 2
@export var phase_two_speed_scale: float = 1.3
@export var phase_two_cooldown_scale: float = 0.6

var _attack_count: int = 0
var _is_phase_two: bool = false

@onready var _shockwave_attacker: MeleeAttacker = $"../ShockwaveAttacker"


func _ready() -> void:
	super()
	_shockwave_attacker.attack_finished.connect(_on_attack_finished)
	_health.health_changed.connect(_on_health_changed)


func is_phase_two() -> bool:
	return _is_phase_two


func _start_attack() -> void:
	_attack_count += 1
	if _attack_count % shockwave_every == 0:
		_shockwave_attacker.start(shockwave)
	else:
		_attacker.start(attack)


func _cancel_attack() -> void:
	super()
	_shockwave_attacker.cancel()


func _on_health_changed(_current: float, _maximum: float) -> void:
	if _is_phase_two or _health.is_dead() or _health.get_ratio() > phase_two_health_ratio:
		return

	_is_phase_two = true
	shockwave_every = phase_two_shockwave_every
	move_speed *= phase_two_speed_scale
	attack_cooldown *= phase_two_cooldown_scale
	phase_two_started.emit()
