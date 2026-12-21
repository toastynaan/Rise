class_name XpShrine
extends Node3D
## A shrine that gives XP orbs the first time the player reaches it. Used as
## the reward in a side area.
##
## Expected children:
##
##   XpShrine (Node3D)          <- this script
##   ├── Trigger (Area3D)       <- player_trigger.gd
##   └── Glow (OmniLight3D)     <- goes dark once the shrine is used

@export var orb_scene: PackedScene
@export var orb_count: int = 6
@export var xp_per_orb: int = 2
## The orbs appear in a ring of this radius around the shrine, in meters.
@export var ring_radius: float = 1.4

var _is_used: bool = false

@onready var _trigger: PlayerTrigger = $Trigger
@onready var _glow: OmniLight3D = $Glow


func _ready() -> void:
	_trigger.player_entered.connect(_on_player_entered)


func is_used() -> bool:
	return _is_used


func _on_player_entered() -> void:
	if _is_used:
		return
	_is_used = true

	for i in orb_count:
		var angle: float = TAU * i / orb_count
		var orb: XpOrb = orb_scene.instantiate() as XpOrb
		orb.xp_value = xp_per_orb
		orb.position = position + Vector3(cos(angle) * ring_radius, 0.8, sin(angle) * ring_radius)
		# The orbs go next to the shrine in the tree.
		get_parent().add_child.call_deferred(orb)

	create_tween().tween_property(_glow, "light_energy", 0.0, 1.0)
