class_name LightningRules
extends BladeRules
## Runs the Lightning passives and class steps.
##
## Add as a child of Player, named "LightningRules". It expects a sibling
## named "Traits". A trait listed in LIGHTNING_RULES has a script that lives
## here as a child node while the player has it.
##
## Lightning does not jump from enemy to enemy until something opens its arcs: a
## class or a Fusion with Lightning, or a passive in `_OPENERS`.
##
## Traits that change how arcs behave are passed on to ShockRules:
##   last_spark   the dying throw their charge at the toughest enemy near
##   long_arc     arcs jump twice as far, to the farthest enemy
##   conduction   an arc carries one state of another school
##   no_distance  arcs reach any enemy in sight
##
## Handled elsewhere: conductor in StatusTraits; lightning_rod, three_rods
## and forked_spear in thunder_spear.gd; two_places_at_once in TwoPlaces;
## ahead_of_the_thunder in too_fast_to_touch.gd; lit_path in
## ride_the_lightning.gd.

const LIGHTNING_RULES: Dictionary = {
	&"slip_through": preload("res://scripts/classes/lightning/slip_through.gd"),
	&"thunder_at_your_heels": preload("res://scripts/classes/lightning/thunder_at_your_heels.gd"),
	&"too_fast_to_touch": preload("res://scripts/classes/lightning/too_fast_to_touch.gd"),
	&"become_the_storm": preload("res://scripts/classes/lightning/become_the_storm.gd"),
	&"storm_edge": preload("res://scripts/abilities/storm_edge/storm_edge_rule.gd"),
	&"skyhold": preload("res://scripts/abilities/skyhold/skyhold_rule.gd"),
	&"storm_legion": preload("res://scripts/abilities/storm_legion/storm_legion_rule.gd"),
	&"live_blood": preload("res://scripts/abilities/live_blood/live_blood_rule.gd"),
	&"absolute_storm": preload("res://scripts/abilities/absolute_storm/absolute_storm_rule.gd"),
	&"dimensional_storm": preload("res://scripts/abilities/dimensional_storm/dimensional_storm_rule.gd"),
	&"spirit_storm": preload("res://scripts/abilities/spirit_storm/spirit_storm_rule.gd"),
	&"countercurrent": preload("res://scripts/abilities/countercurrent/countercurrent_rule.gd"),
}
const _SHOCK_TIME: float = 4.0
## Passives that open the arcs.
const _OPENERS: Array[StringName] = [&"conductor", &"last_spark"]

@export var long_reach: float = 8.0


## A finished Lightning hit for a class step. `power` is its arc damage.
static func make_hit(player: PlayerController, source: StringName, damage: float, force: float, power: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.LIGHTNING)
	hit.source = source
	player.offense.add_status(hit, Status.Kind.SHOCKED, _SHOCK_TIME, power)
	return hit


func _get_rules() -> Dictionary:
	return LIGHTNING_RULES


func _physics_process(_delta: float) -> void:
	var shock: ShockRules = ShockRules.find(self)
	if shock == null:
		return
	shock.arcs.is_open = _opens_arcs()
	shock.throws_sparks = _traits.has(&"last_spark")
	shock.arcs.is_long = _traits.has(&"long_arc")
	shock.arcs.reach = long_reach if shock.arcs.is_long else ShockArcs.RANGE
	shock.arcs.carries_states = _traits.has(&"conduction")
	shock.arcs.is_boundless = _traits.has(&"no_distance")


func _opens_arcs() -> bool:
	if _OPENERS.any(func(passive: StringName) -> bool: return _traits.has(passive)):
		return true
	var player: PlayerController = get_parent() as PlayerController
	if player.classes.current != null and Schools.School.LIGHTNING in player.classes.current.schools:
		return true
	return player.fusions.get_held().any(func(id: StringName) -> bool: return Schools.School.LIGHTNING in Fusions.find_definition(id).schools)
