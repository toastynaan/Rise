class_name HealOnHit
extends Node
## Heals the player each time one of their attacks hits an enemy.
##
## Add as a child of Player and set `attacker` and `health`. The player has
## two of these: SwordLifesteal (the sword) and SlamLifesteal (the ground
## slam). heal_amount starts at 0, so each does nothing until an upgrade or
## a synergy raises it.

## The attack to watch.
@export var attacker: MeleeAttacker
@export var health: HealthComponent
## Health restored for each enemy hit.
@export var heal_amount: float = 0.0


func _ready() -> void:
	attacker.hit_landed.connect(_on_hit_landed)


func _on_hit_landed(_hurtbox: Hurtbox, _hit: HitInfo) -> void:
	if heal_amount > 0.0:
		health.heal(heal_amount)
