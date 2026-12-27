class_name DamageLog
extends Node
## Adds up the damage the player's side has dealt, by what dealt it.
##
## Add as a child of Player, named "DamageLog". It is in group
## "damage_log".
##
## Every hit carries a `source` (see HitInfo). The swarm and the bosses
## report the damage they actually lost to record(). The end screen and
## the balance bot read the totals.

const GROUP: String = "damage_log"
## The source of a hit that did not name one.
const UNNAMED: StringName = &"other"

## Names for sources that are not abilities in the pool.
const _NAMES: Dictionary = {
	&"other": "Other",
	&"falling_tree": "Falling trees",
	&"river": "The river",
	&"adventurer": "Adventurers",
	&"slide": "Sliding into them",
	&"powder_keg": "Powder Keg",
	&"bowling_skull": "Bowling Skull",
	&"grave_call": "Grave Call",
	&"pack_leader": "Pack Leader",
	&"ruin": "Ruin",
	&"empty_sword": "Empty Sword",
	&"rebound": "Rebound",
	&"hollow_fist": "Hollow Fist",
	&"passing_the_fist": "Passing the Fist",
	&"wake_the_floor": "Wake the Floor",
	&"corner_bones": "Bones at the Corner",
	&"sparring_giant": "Sparring Giant",
	&"launched_bodies": "Launched bodies",
	&"volatile_blast": "Volatile blasts",
	&"wall_chunks": "Flying rubble",
	&"burning": "Burning",
	&"thermal_shock": "Thermal Shock",
	&"elemental_cataclysm": "Elemental Cataclysm",
	&"shock_arc": "Shock arcs",
	&"last_spark": "Last Sparks",
	&"thunder_at_your_heels": "Thunder at Your Heels",
	&"too_fast_to_touch": "Too Fast to Touch",
	&"become_the_storm": "Become the Storm",
	&"rupture": "Rupture bursts",
	&"shatter": "Shattered ice",
	&"brittle": "Brittle ice",
	&"breaker": "Breaker",
	&"winters_dominion": "Winter's Dominion",
	&"which_way_is_down": "Which Way Is Down",
	&"wounds": "Burst wounds",
	&"red_harvest": "The Red Harvest",
	&"crimson_edge": "Blood needles",
	&"bloodgrip": "Bloodgrip yanks",
	&"kinetic_inferno": "Landing fires",
	&"burning_dead": "Burning dead",
	&"red_communion": "Red Communion",
	&"arise": "Risen champion",
	&"grave_tide": "Thrown summons",
	&"hellfire": "Burning blood",
	&"glacial_cataclysm": "Sliding ice",
	&"red_ice": "Red ice",
	&"storm_legion": "Woken dead",
	&"live_blood": "Live blood",
	&"open_vein": "Open veins",
	&"dimensional_storm": "Chasing lightning",
	&"devouring_abyss": "The hungry hole",
	&"searing_edge": "Hanging lines",
	&"cinder_lines": "Cinder lines",
	&"world_cut": "Black lines",
	&"terminal_velocity": "Endless falls",
	&"rift_legion": "Hollow roads",
	&"no_vacancy": "No Vacancy",
	&"no_room": "No Room",
	&"overlap": "Overlap",
	&"left_open": "Left Open",
	&"loosed_soul": "Loosed souls",
	&"death_knell": "Death Knell",
	&"the_toll": "The Toll",
	&"deaths_due": "Death's Due",
	&"divided_soul": "Your echo",
	&"the_way_back": "The Way Back",
	&"ki_drum": "Drum",
	&"step_in": "Step In",
	&"slip": "Slip",
	&"never_stand_still": "Never Stand Still",
	&"five_steps": "Five Steps",
	&"ki_image": "Afterimages",
	&"aegis_answer": "Answers",
	&"aegis_break": "Broken barrier",
	&"friendly_fire": "Friendly Fire",
	&"first_blow": "First Blow",
	&"count_of_five": "Count of Five",
	&"stand_fast": "Stand Fast",
	&"human_shield": "Human Shield",
	&"bowl_over": "Bowl Over",
	&"headlong": "Headlong",
	&"the_long_charge": "The Long Charge",
	&"riftfire": "Riftfire",
	&"furnace_cell": "Furnace Cell",
	&"frozen_dimension": "Falling statues",
	&"bottomless_cup": "The Bottomless Cup",
	&"soulflame": "Blue wisps",
	&"last_light": "Last Light",
	&"spirit_of_winter": "The white wolf",
	&"snow_pack": "Snow Pack",
	&"chain_gang": "Chain Gang",
	&"stolen_shadow": "Stolen Shadow",
	&"death_dominion": "Death Dominion",
	&"shatterguard": "Shatterguard",
	&"recoil": "Recoil",
	&"deathwatch": "Deathwatch",
	&"out_of_body": "Out of Body",
	&"death_warrant": "Death Warrant bites",
	&"galvanic_fist": "Copied punches",
	&"second_teacher": "Second Teacher",
	&"call_and_answer": "Call and Answer",
	&"vanishing_blow": "Outlines",
	&"left_standing": "Left Standing",
	&"blow_from_nowhere": "The Blow from Nowhere",
	&"borrowed_strength": "Borrowed strengths",
	&"ancestors": "Ancestors",
	&"carried_off": "Carried Off",
	&"heartbeat": "Heartbeat",
	&"last_heartbeat": "The Last Heartbeat",
	&"dragon_fist": "Dragon Fist",
	&"white_crane": "Crane kicks",
	&"misdirection": "Blows out of rifts",
	&"hand_from_nowhere": "The Hand from Nowhere",
	&"afterlife": "Your ghost",
	&"broken_guard": "Plates",
	&"unbroken_fist": "The Unbroken Fist",
	&"martyr": "Martyr",
	&"hedge_of_thorns": "Hedge of Thorns",
	&"divine_flame": "Holy fire",
	&"sunwheel": "Sunwheel",
	&"hollow_ice": "Hollow shells",
	&"second_pulse": "Second Pulse",
	&"struck_in_passing": "Struck in Passing",
	&"every_brand_burns": "Every Brand Burns",
	&"flying_splinters": "Flying Splinters",
	&"the_empty_king": "The Empty King",
	&"shield_of_storms": "The Shield of Storms",
}

## Damage dealt, by source.
var _totals: Dictionary = {}

@onready var _player: PlayerController = get_parent() as PlayerController


static func find(node: Node) -> DamageLog:
	return node.get_tree().get_first_node_in_group(GROUP) as DamageLog


func _ready() -> void:
	add_to_group(GROUP)


func record(source: StringName, amount: float) -> void:
	if source == &"":
		source = UNNAMED
	_totals[source] = _totals.get(source, 0.0) + amount


## The totals by source, for carrying to the next floor.
func get_totals() -> Dictionary:
	return _totals.duplicate()


func set_totals(totals: Dictionary) -> void:
	_totals = totals.duplicate()


func get_total() -> float:
	var total: float = 0.0
	for amount: float in _totals.values():
		total += amount
	return total


func get_amount(source: StringName) -> float:
	return _totals.get(source, 0.0)


## Every source that dealt damage, biggest first.
func get_ranked_sources() -> Array[StringName]:
	var sources: Array[StringName] = []
	sources.assign(_totals.keys())
	sources.sort_custom(func(a: StringName, b: StringName) -> bool: return _totals[a] > _totals[b])
	return sources


## The name to show for a source: the ability's name if it is one.
func get_source_name(source: StringName) -> String:
	if _NAMES.has(source):
		return _NAMES[source]
	var definition: AbilityDefinition = _player.ability_pool.find(source)
	if definition != null:
		return definition.display_name
	return String(source).capitalize()


## One line per source, biggest first, for example "Cleave  41%".
func describe(max_lines: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var total: float = get_total()
	if total <= 0.0:
		return lines
	for source in get_ranked_sources().slice(0, max_lines):
		lines.append("%s  %d%%" % [get_source_name(source), roundi(get_amount(source) / total * 100.0)])
	return lines
