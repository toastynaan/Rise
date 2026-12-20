class_name TestEnemySpawner
extends Marker3D
## Keeps one enemy alive at this spot, for testing combat.
##
## Place a Marker3D where the enemy should appear and set `enemy_scene`.
## When the enemy is removed, a new one appears after respawn_delay.
##
## This is a test tool. Real encounters will come from wave and run logic.

@export var enemy_scene: PackedScene
@export var respawn_delay: float = 3.0


func _ready() -> void:
	_spawn()


func _spawn() -> void:
	var enemy: Node3D = enemy_scene.instantiate() as Node3D
	enemy.position = Vector3.ZERO
	add_child(enemy)
	enemy.tree_exited.connect(_on_enemy_removed)


func _on_enemy_removed() -> void:
	# This also fires when the whole scene is closing. Do nothing then.
	if not is_inside_tree():
		return
	# `false` makes the timer wait while the game is paused.
	await get_tree().create_timer(respawn_delay, false).timeout
	_spawn()
