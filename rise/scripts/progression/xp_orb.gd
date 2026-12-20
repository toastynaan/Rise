class_name XpOrb
extends Node3D
## An XP pickup. It flies to the player when they come near, then gives XP.
##
## Scene: scenes/pickups/xp_orb.tscn. Enemies create one through XpDropper.
## It finds the player through PlayerParts. Orbs stay where they are once
## the player is dead.

@export var xp_value: int = 1
## The orb starts flying to the player inside this distance, in meters.
@export var magnet_radius: float = 4.5
## The orb is collected inside this distance, in meters.
@export var collect_radius: float = 0.9
@export var fly_speed: float = 14.0
## Height above the player's feet that the orb flies to.
@export var target_height: float = 0.9

var _player: Node3D
var _player_health: HealthComponent
var _experience: Experience


func _ready() -> void:
	_player = PlayerParts.find_player(get_tree())
	_player_health = PlayerParts.find_health(get_tree())
	_experience = PlayerParts.find_experience(get_tree())


func _physics_process(delta: float) -> void:
	if _player == null or _player_health.is_dead():
		return

	var target: Vector3 = _player.global_position + Vector3.UP * target_height
	var distance: float = global_position.distance_to(target)
	if distance <= collect_radius:
		_collect()
	elif distance <= magnet_radius:
		global_position = global_position.move_toward(target, fly_speed * delta)


func _collect() -> void:
	_experience.add_xp(xp_value)
	queue_free()
