class_name BladeSurge
extends Node
## Makes the orbiting blades spin faster for a moment after a sword hit.
##
## Add as a child of Player, named "BladeSurge". Set `attacker` (the sword's
## MeleeAttacker) and `blades`. speed_bonus starts at 0, so this does nothing
## until the Spellblade synergy raises it.

@export var attacker: MeleeAttacker
@export var blades: OrbitingBlades
## Extra orbit speed during a surge. 1.5 means 150% faster. 0 switches the
## surge off.
@export var speed_bonus: float = 0.0
## How long a surge lasts, in seconds. A new hit restarts it.
@export var duration: float = 2.0

var _time_left: float = 0.0


func _ready() -> void:
	attacker.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	if _time_left <= 0.0:
		return

	_time_left -= delta
	if _time_left <= 0.0:
		blades.speed_multiplier = 1.0


func is_surging() -> bool:
	return _time_left > 0.0


func _on_hit_landed(_hurtbox: Hurtbox, _hit: HitInfo) -> void:
	if speed_bonus <= 0.0:
		return
	_time_left = duration
	blades.speed_multiplier = 1.0 + speed_bonus
