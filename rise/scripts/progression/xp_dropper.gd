class_name XpDropper
extends Node
## Makes an enemy drop an XP orb when it dies.
##
## Add as a child of the enemy root and set `health` and `orb_scene`.

@export var health: HealthComponent
@export var orb_scene: PackedScene
@export var xp_value: int = 2
## Height above the enemy's feet where the orb appears, in meters.
@export var drop_height: float = 0.6


func _ready() -> void:
	health.died.connect(_on_died)


func _on_died() -> void:
	var enemy: Node3D = owner as Node3D
	var orb: XpOrb = orb_scene.instantiate() as XpOrb
	orb.xp_value = xp_value
	orb.position = enemy.position + Vector3.UP * drop_height
	# The orb goes next to the enemy in the tree, so it outlives the enemy.
	enemy.get_parent().add_child(orb)
