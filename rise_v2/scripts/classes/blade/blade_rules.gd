class_name BladeRules
extends Node
## Runs the Blade passives and class steps that need a script of their own.
##
## Add as a child of Player, named "BladeRules". It expects a sibling named
## "Traits". While the player has a trait listed in RULES, its script lives
## here as a child node. A new rule is a script that extends TraitRule and
## one more line in the list.
##
## The other Blade traits are read where they matter:
##   whetstone, clean_cut   player_offense.gd (clean_cut: severing_slash.gd)
##   bleeding_edge          secondary_effects.gd
##   verdict                judgement_cut.gd
##   through_the_gap        player_crowd_push.gd
##   second_pass            sheathe.gd

const RULES: Dictionary = {
	&"stumbling_block": preload("res://scripts/classes/blade/stumbling_block.gd"),
	&"weak_seams": preload("res://scripts/classes/blade/weak_seams.gd"),
	&"standing_dead": preload("res://scripts/classes/blade/standing_dead.gd"),
	&"nothing_is_whole": preload("res://scripts/classes/blade/nothing_is_whole.gd"),
	&"carried_on_the_wind": preload("res://scripts/classes/blade/carried_on_the_wind.gd"),
	&"untouched": preload("res://scripts/classes/blade/untouched.gd"),
	&"unseen_edge": preload("res://scripts/classes/blade/unseen_edge.gd"),
	&"deathblade": preload("res://scripts/abilities/deathblade/deathblade_rule.gd"),
}

var _running: Dictionary = {}

@onready var _traits: PlayerTraits = $"../Traits"


func _ready() -> void:
	_traits.changed.connect(_refresh)
	_refresh()


## BloodRules overrides this with its own list.
func _get_rules() -> Dictionary:
	return RULES


func _refresh() -> void:
	var rules: Dictionary = _get_rules()
	for trait_name: StringName in rules:
		var is_running: bool = _running.has(trait_name)
		if _traits.has(trait_name) and not is_running:
			var rule: TraitRule = (rules[trait_name] as GDScript).new() as TraitRule
			rule.name = String(trait_name).to_pascal_case()
			rule.player = get_parent() as PlayerController
			rule.upgrade = PlayerPassives.UPGRADES.get_trait(trait_name)
			_running[trait_name] = rule
			add_child(rule)
		elif is_running and not _traits.has(trait_name):
			(_running[trait_name] as TraitRule).queue_free()
			_running.erase(trait_name)
