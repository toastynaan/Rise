class_name BloodRules
extends BladeRules
## Runs the Blood passives and class steps, the way BladeRules does for
## Blade: one TraitRule script for each trait listed in BLOOD_RULES.
##
## Add as a child of Player, named "BloodRules". It expects a sibling named
## "Traits".
##
## It also passes three traits on to the swarm (see WoundRules):
##   open_wounds  enemies with five wounds walk 25% slower and drip more
##   thin_blood   enemies with another school's state take two wounds
##   ripe         a normal enemy with ten wounds dies and wounds others
##
## The other Blood traits are read where they matter:
##   blood_price, red_shell   player_blood.gd
##   nothing_to_lose          cornered.gd
##   blood_returned           exsanguinate.gd
##   paid_in_full             offering.gd

const BLOOD_RULES: Dictionary = {
	&"red_footprints": preload("res://scripts/classes/blood/red_footprints.gd"),
	&"blood_debt": preload("res://scripts/classes/blood/blood_debt.gd"),
	&"bloodthirst": preload("res://scripts/classes/blood/bloodthirst.gd"),
	&"red_shell": preload("res://scripts/classes/blood/red_shell.gd"),
	&"red_harvest": preload("res://scripts/classes/blood/red_harvest.gd"),
	&"red_haze": preload("res://scripts/classes/blood/red_haze.gd"),
	&"cornered": preload("res://scripts/classes/blood/cornered.gd"),
	&"too_angry_to_die": preload("res://scripts/classes/blood/too_angry_to_die.gd"),
	&"bloodbound": preload("res://scripts/abilities/bloodbound/bloodbound_rule.gd"),
	&"crimson_edge": preload("res://scripts/abilities/crimson_edge/crimson_edge_rule.gd"),
	&"bloodgrip": preload("res://scripts/abilities/bloodgrip/bloodgrip_rule.gd"),
	&"open_vein": preload("res://scripts/abilities/open_vein/open_vein_rule.gd"),
	&"soul_reaver": preload("res://scripts/abilities/soul_reaver/soul_reaver_rule.gd"),
	&"heartbeat": preload("res://scripts/abilities/heartbeat/heartbeat_rule.gd"),
	&"martyr": preload("res://scripts/abilities/martyr/martyr_rule.gd"),
}
const _OPEN_PACE: float = 0.75
const _BETTER_OPEN_PACE: float = 0.55
const _THIN_WOUNDS: int = 2
const _BETTER_THIN_WOUNDS: int = 3
const _RIPE_WOUNDS: int = 1
const _BETTER_RIPE_WOUNDS: int = 3


func _get_rules() -> Dictionary:
	return BLOOD_RULES


func _refresh() -> void:
	super()
	# The swarm may not be ready when a trait arrives.
	_pass_on.call_deferred()


func _pass_on() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.wounds == null:
		return
	var rules: WoundRules = horde.wounds.rules
	rules.thins_blood = _traits.has(&"thin_blood")
	rules.thin_wounds = int(PlayerPassives.UPGRADES.grade(_traits, &"thin_blood", _THIN_WOUNDS, _BETTER_THIN_WOUNDS))
	rules.is_ripe = _traits.has(&"ripe")
	rules.ripe_wounds = int(PlayerPassives.UPGRADES.grade(_traits, &"ripe", _RIPE_WOUNDS, _BETTER_RIPE_WOUNDS))
	rules.open_pace = PlayerPassives.UPGRADES.grade(_traits, &"open_wounds", _OPEN_PACE, _BETTER_OPEN_PACE) if _traits.has(&"open_wounds") else 1.0
