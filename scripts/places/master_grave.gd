class_name MasterGrave
extends WorldPlace
## The grave of a fighter who died on the way down. Touch it and the ghost
## stands up. Beat it, and it teaches you: one move evolves for free. Their
## giant sword still stands in the ground.

const _GHOST: PackedScene = preload("res://scenes/enemies/knight.tscn")
const _TINT: Color = Color(0.45, 0.85, 0.95)
const _STEEL: Color = Color(0.42, 0.47, 0.54)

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
	add_stone(Vector3(2.4, 0.4, 3.8), Vector3(0.0, 0.1, 0.6))
	var tilt: Vector3 = Vector3(-0.10, 0.25, 0.24)
	add_part(PlaceShapes.make_sword(), Vector3(-0.6, 0.0, -2.2), ForestLook.get_flat(_STEEL, ForestLook.METAL), tilt)
	add_part(PlaceShapes.make_sword_line(), Vector3(-0.6, 0.0, -2.2), ForestLook.make_glow(color, 1.6), tilt)
	add_light(3.0, 13.0, 2.6)
