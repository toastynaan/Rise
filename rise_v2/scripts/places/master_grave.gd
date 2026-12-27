class_name MasterGrave
extends WorldPlace
## The grave of a fighter who died on the way down. Touch it and the ghost
## stands up. Beat it, and it teaches you: one move evolves for free.

const _GHOST: PackedScene = preload("res://scenes/enemies/knight.tscn")
const _TINT: Color = Color(0.45, 0.85, 0.95)

## Multiplies the ghost's health.
@export var strength: float = 1.0

var _ghost: BigEnemy


func _on_near(_delta: float) -> void:
	if _ghost != null:
		return
	_ghost = _GHOST.instantiate() as BigEnemy
	_ghost.display_name = "Forgotten Master"
	_ghost.tint = _TINT
	Level.of(self).add_child(_ghost)
	_ghost.global_position = global_position + Vector3(0.0, 0.0, -1.5)
	_ghost.reset_physics_interpolation()
	_ghost.health.set_max_health(_ghost.health.max_health * strength * Ascent.plan.boss_health)
	_ghost.health.heal(_ghost.health.max_health)
	_ghost.died.connect(_on_beaten)
	GameEvents.boss_awakened.emit(_ghost)
	GameEvents.announced.emit("THE MASTER RISES")
	Sfx.play(&"boss_roar")


func _on_beaten(_enemy: BigEnemy) -> void:
	spend()
	player.rewards.offer_lesson()


func _build() -> void:
	near_radius = 2.4
	add_stone(Vector3(2.0, 0.35, 3.4), Vector3(0.0, 0.1, 0.4))
	add_stone(Vector3(1.5, 2.2, 0.35), Vector3(0.0, 1.0, -1.5), Vector3(-0.09, 0.0, 0.04))
	var sword: BoxMesh = BoxMesh.new()
	sword.size = Vector3(0.09, 1.7, 0.03)
	add_part(sword, Vector3(0.0, 0.9, 0.6), ForestLook.make_glow(color, 1.4), Vector3(0.12, 0.3, 0.0))
	var guard: BoxMesh = BoxMesh.new()
	guard.size = Vector3(0.5, 0.07, 0.07)
	add_part(guard, Vector3(0.0, 1.4, 0.66), ForestLook.make_glow(color, 1.4), Vector3(0.12, 0.3, 0.0))
	add_light(1.8)
