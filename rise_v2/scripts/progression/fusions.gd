class_name Fusions
extends Node
## The Fusions the player has. A class of two schools brings the Fusion of
## those schools. See PlayerClasses.
##
## Add as a child of Player, named "Fusions". It expects a sibling named
## "Traits".
##
## A Fusion gives three things:
##   its rule       a trait with the Fusion's id. The scripts that carry
##                  the rule ask `traits.has(&"sword_dominion")`.
##   one ability    a card whose data has this `fusion`.
##   transformations  AbilityMilestone entries with this `fusion`. Some of
##                  them mix: they need no Fusion, only MIX_CARDS cards in
##                  the other school.
## A Fusion class brings its hand-fired skill. See ClassDefinition.
##
## To add a Fusion, make a FusionDefinition file in resources/fusions/ and
## list it in ALL.

signal unlocked(fusion: FusionDefinition)

## Cards in a second school that let an ability take a mixed form.
const MIX_CARDS: int = 5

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

var _held: Array[StringName] = []

@onready var _traits: PlayerTraits = $"../Traits"
@onready var _loadout: AbilityLoadout = $"../Abilities"


func get_held() -> Array[StringName]:
	return _held


func has(id: StringName) -> bool:
	return id in _held


## The Fusions whose mixed forms an ability of `school` can take, held or not:
## those with a school the player has enough cards in.
func get_mixed_for(school: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for fusion in ALL:
		if school in fusion.schools and _has_cards_beside(school, fusion):
			result.append(fusion.id)
	return result


func _has_cards_beside(school: int, fusion: FusionDefinition) -> bool:
	for other in fusion.schools:
		if other != school and _loadout.get_school_cards(other) < MIX_CARDS:
			return false
	return true


func unlock(fusion: FusionDefinition) -> void:
	if has(fusion.id):
		return
	_held.append(fusion.id)
	_traits.add(fusion.id)
	unlocked.emit(fusion)
	GameEvents.announced.emit("FUSION  ·  %s" % fusion.display_name.to_upper())
	Sfx.play(&"level_up")


## Puts back Fusions carried over from the floor below, without a banner.
## Their traits are carried separately. See PlayerSnapshot.
func restore(held: Array[StringName]) -> void:
	_held = held.duplicate()


static func find_definition(id: StringName) -> FusionDefinition:
	for fusion in ALL:
		if fusion.id == id:
			return fusion
	return null
