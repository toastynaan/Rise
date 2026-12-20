class_name HealOnKill
extends Node
## Heals the player each time an enemy dies.
##
## Add as a child of Player, named "HealOnKill", and set `health`.
## heal_amount starts at 0, so this does nothing until an upgrade such as
## Bloodlust raises it.

@export var health: HealthComponent
## Health restored per enemy death.
@export var heal_amount: float = 0.0


func _ready() -> void:
	GameEvents.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(_enemy: Node3D) -> void:
	if heal_amount > 0.0:
		health.heal(heal_amount)
