class_name VoidRules
extends BladeRules
## Runs the Void passives and class steps.
##
## Add as a child of Player, named "VoidRules". It expects a sibling named
## "Traits". A trait listed in VOID_RULES has a script that lives here as a
## child node while the player has it.
##
## Traits that are switches of RiftRules:
##   lost     a relocated enemy looks around for a second
##   carrier  a relocated enemy passes on what other schools did to it
##
## Handled elsewhere: unravel in StatusTraits; left_open in rift_step.gd;
## white_hole in black_hole.gd; dead_star in pocket_dimension.gd; no_vacancy
## in displacement.gd; no_room in borrowed_ground.gd.

const VOID_RULES: Dictionary = {
	&"tears": preload("res://scripts/classes/void/tears.gd"),
	&"displacement": preload("res://scripts/classes/void/displacement.gd"),
	&"no_walls": preload("res://scripts/classes/void/no_walls.gd"),
	&"borrowed_ground": preload("res://scripts/classes/void/borrowed_ground.gd"),
	&"overlap": preload("res://scripts/classes/void/overlap.gd"),
	&"short_distance": preload("res://scripts/classes/void/short_distance.gd"),
	&"the_long_yard": preload("res://scripts/classes/void/the_long_yard.gd"),
	&"world_cut": preload("res://scripts/abilities/world_cut/world_cut_rule.gd"),
	&"terminal_velocity": preload("res://scripts/abilities/terminal_velocity/terminal_velocity_rule.gd"),
	&"rift_legion": preload("res://scripts/abilities/rift_legion/rift_legion_rule.gd"),
}
const CORRUPT_TIME: float = 4.0
const CORRUPT_SHARE: float = 0.18


## A finished Void hit for a class step.
static func make_hit(player: PlayerController, source: StringName, damage: float, force: float = 0.0) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.VOID)
	hit.source = source
	player.offense.add_status(hit, Status.Kind.CORRUPTED, CORRUPT_TIME, CORRUPT_SHARE)
	return hit


func _get_rules() -> Dictionary:
	return VOID_RULES


func _physics_process(_delta: float) -> void:
	var rift: RiftRules = RiftRules.find(self)
	if rift == null:
		return
	rift.loses_them = _traits.has(&"lost")
	rift.carries_states = _traits.has(&"carrier")
