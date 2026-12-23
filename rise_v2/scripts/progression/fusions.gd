class_name Fusions
extends Node
## The Fusions the player has unlocked. Two schools make a Fusion once the
## player has `mastery_needed` cards in both.
##
## Add as a child of Player, named "Fusions". It expects siblings named
## "Abilities" and "Traits".
##
## A Fusion gives three things:
##   its rule       a trait with the Fusion's id. The scripts that carry
##                  the rule ask `traits.has(&"sword_dominion")`.
##   one ability    a card whose data has this `fusion`.
##   transformations  AbilityMilestone entries with this `fusion`.
## A Fusion class brings its hand-fired skill. See ClassDefinition.
##
## To add a Fusion, make a FusionDefinition file in resources/fusions/ and
## list it in ALL.

signal unlocked(fusion: FusionDefinition)

const ALL: Array[FusionDefinition] = [
	preload("res://resources/fusions/sword_dominion.tres"),
	preload("res://resources/fusions/deathblade.tres"),
	preload("res://resources/fusions/grave_tide.tres"),
	preload("res://resources/fusions/bloodbound.tres"),
	preload("res://resources/fusions/bloodgrip.tres"),
	preload("res://resources/fusions/crimson_edge.tres"),
	preload("res://resources/fusions/kinetic_inferno.tres"),
	preload("res://resources/fusions/infernal_legion.tres"),
	preload("res://resources/fusions/hellfire.tres"),
	preload("res://resources/fusions/searing_edge.tres"),
	preload("res://resources/fusions/thermal_shock.tres"),
	preload("res://resources/fusions/cold_steel.tres"),
	preload("res://resources/fusions/glacial_cataclysm.tres"),
	preload("res://resources/fusions/frozen_legion.tres"),
	preload("res://resources/fusions/red_ice.tres"),
	preload("res://resources/fusions/storm_edge.tres"),
	preload("res://resources/fusions/skyhold.tres"),
	preload("res://resources/fusions/plasma.tres"),
	preload("res://resources/fusions/absolute_storm.tres"),
	preload("res://resources/fusions/live_blood.tres"),
	preload("res://resources/fusions/storm_legion.tres"),
	preload("res://resources/fusions/open_vein.tres"),
	preload("res://resources/fusions/dimensional_storm.tres"),
	preload("res://resources/fusions/world_cut.tres"),
	preload("res://resources/fusions/terminal_velocity.tres"),
	preload("res://resources/fusions/rift_legion.tres"),
	preload("res://resources/fusions/riftfire.tres"),
	preload("res://resources/fusions/frozen_dimension.tres"),
	preload("res://resources/fusions/soul_reaver.tres"),
	preload("res://resources/fusions/soulflame.tres"),
	preload("res://resources/fusions/spirit_of_winter.tres"),
	preload("res://resources/fusions/spirit_storm.tres"),
	preload("res://resources/fusions/devouring_abyss.tres"),
	preload("res://resources/fusions/death_warrant.tres"),
	preload("res://resources/fusions/out_of_body.tres"),
	preload("res://resources/fusions/death_dominion.tres"),
	preload("res://resources/fusions/galvanic_fist.tres"),
	preload("res://resources/fusions/vanishing_blow.tres"),
	preload("res://resources/fusions/borrowed_strength.tres"),
	preload("res://resources/fusions/empty_sword.tres"),
	preload("res://resources/fusions/rebound.tres"),
	preload("res://resources/fusions/hollow_fist.tres"),
	preload("res://resources/fusions/heartbeat.tres"),
	preload("res://resources/fusions/dragon_fist.tres"),
	preload("res://resources/fusions/white_crane.tres"),
	preload("res://resources/fusions/misdirection.tres"),
	preload("res://resources/fusions/afterlife.tres"),
	preload("res://resources/fusions/broken_guard.tres"),
	preload("res://resources/fusions/shatterguard.tres"),
	preload("res://resources/fusions/recoil.tres"),
	preload("res://resources/fusions/deathwatch.tres"),
	preload("res://resources/fusions/martyr.tres"),
	preload("res://resources/fusions/divine_flame.tres"),
	preload("res://resources/fusions/hollow_ice.tres"),
	preload("res://resources/fusions/countercurrent.tres"),
]

@export var mastery_needed: int = 8

var _held: Array[StringName] = []

@onready var _loadout: AbilityLoadout = $"../Abilities"
@onready var _traits: PlayerTraits = $"../Traits"


func _ready() -> void:
	_loadout.mastery_changed.connect(_check)


func get_held() -> Array[StringName]:
	return _held


func has(id: StringName) -> bool:
	return id in _held


func unlock(fusion: FusionDefinition) -> void:
	if has(fusion.id):
		return
	_held.append(fusion.id)
	_traits.add(fusion.id)
	unlocked.emit(fusion)
	GameEvents.announced.emit("FUSION  ·  %s" % fusion.display_name.to_upper())
	Sfx.play(&"level_up")


static func find_definition(id: StringName) -> FusionDefinition:
	for fusion in ALL:
		if fusion.id == id:
			return fusion
	return null


func _check() -> void:
	for fusion in ALL:
		if _loadout.get_school_cards(fusion.schools[0]) >= mastery_needed and _loadout.get_school_cards(fusion.schools[1]) >= mastery_needed:
			unlock(fusion)
