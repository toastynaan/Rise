class_name FireRules
extends Node
## Runs the Fire passives and class steps.
##
## Add as a child of Player, named "FireRules". It expects siblings named
## "Traits" and "Stats".
##
## Traits that change how fire burns are passed on to BurnRules:
##   flashpoint     a body that burns for four seconds bursts
##   combustion     a second fire ability sets a burning enemy off
##   open_flame     a second state makes fire burn twice as fast
##   undying_flame  fire never goes out until its victim dies
##   smother        enemies with a state hit the player softer. Passed on
##                  to HordeSteering and EnemyAttacks
##
## Traits that act by themselves get a node of their own, a child of this
## one, for as long as the player has them. See _RULES.
##
## Handled elsewhere: wildfire in StatusTraits, meteor_shower in Meteor,
## scorched_earth in Detonate. "second_dawn" belongs to critical_mass.gd and
## "phoenix" to backblaze.gd.

const _RULES: Dictionary = {
	&"ashes": preload("res://scripts/classes/fire/ashes.gd"),
	&"critical_mass": preload("res://scripts/classes/fire/critical_mass.gd"),
	&"heat": preload("res://scripts/classes/fire/heat.gd"),
	&"backblaze": preload("res://scripts/classes/fire/backblaze.gd"),
	&"heart_of_the_volcano": preload("res://scripts/classes/fire/volcano_heart.gd"),
	&"kinetic_inferno": preload("res://scripts/abilities/kinetic_inferno/kinetic_inferno_rule.gd"),
	&"infernal_legion": preload("res://scripts/abilities/infernal_legion/infernal_legion_rule.gd"),
	&"hellfire": preload("res://scripts/abilities/hellfire/hellfire_rule.gd"),
	&"searing_edge": preload("res://scripts/abilities/searing_edge/searing_edge_rule.gd"),
	&"thermal_shock": preload("res://scripts/abilities/thermal_shock/thermal_shock_rule.gd"),
	&"plasma": preload("res://scripts/abilities/plasma/plasma_rule.gd"),
	&"riftfire": preload("res://scripts/abilities/riftfire/riftfire_rule.gd"),
	&"soulflame": preload("res://scripts/abilities/soulflame/soulflame_rule.gd"),
	&"dragon_fist": preload("res://scripts/abilities/dragon_fist/dragon_fist_rule.gd"),
	&"divine_flame": preload("res://scripts/abilities/divine_flame/divine_flame_rule.gd"),
}

@export var flashpoint_seconds: float = 4.0
## Damage of the bursts, before the player's bonus.
@export var flashpoint_damage: float = 16.0
@export var combustion_damage: float = 6.5
## What the damage of an enemy with a state is multiplied by.
@export var smother_scale: float = 0.8
@export var open_flame_speed: float = 2.0

@export_group("Upgraded")
@export var better_flashpoint_seconds: float = 2.0
@export var better_combustion_damage: float = 13.0
@export var better_smother_scale: float = 0.65
@export var better_open_flame_speed: float = 3.0

var _running: Dictionary = {}
var _was_undying: bool = false
## False until the rules have reached a swarm that runs.
var _is_passed_on: bool = false

@onready var _traits: PlayerTraits = $"../Traits"
@onready var _stats: PlayerStats = $"../Stats"


func _ready() -> void:
	_traits.changed.connect(_apply_later)
	_stats.changed.connect(_apply_later)
	_apply_later()


func _exit_tree() -> void:
	# This one is shared by every level, so it must not outlive the player.
	EnemyAttacks.state_damage_scale = 1.0


## The swarm may not be ready when a trait arrives, so wait for the end
## of the frame.
func _apply_later() -> void:
	_apply.call_deferred()


func _physics_process(_delta: float) -> void:
	if not _is_passed_on:
		_apply()
	# Bosses that arrive later must burn on too.
	var is_undying: bool = _traits.has(&"undying_flame")
	if is_undying or _was_undying:
		for enemy in Hits.get_big_enemies(self):
			enemy.status.burns_on = is_undying
	_was_undying = is_undying


func _apply() -> void:
	for trait_name: StringName in _RULES:
		_set_rule(trait_name, _traits.has(trait_name))
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_running():
		return
	_is_passed_on = true
	var strength: float = _stats.get_damage_multiplier(Schools.School.FIRE)
	var burn: BurnRules = horde.status.burn
	burn.flash_after = PlayerPassives.UPGRADES.grade(_traits, &"flashpoint", flashpoint_seconds, better_flashpoint_seconds) if _traits.has(&"flashpoint") else 0.0
	burn.flash_damage = flashpoint_damage * strength
	burn.combustion_damage = PlayerPassives.UPGRADES.grade(_traits, &"combustion", combustion_damage, better_combustion_damage) * strength if _traits.has(&"combustion") else 0.0
	burn.quickens = _traits.has(&"open_flame")
	burn.quick_speed = PlayerPassives.UPGRADES.grade(_traits, &"open_flame", open_flame_speed, better_open_flame_speed)
	burn.is_undying = _traits.has(&"undying_flame")
	var softness: float = PlayerPassives.UPGRADES.grade(_traits, &"smother", smother_scale, better_smother_scale) if _traits.has(&"smother") else 1.0
	horde.set_state_damage_scale(softness)
	EnemyAttacks.state_damage_scale = softness


func _set_rule(trait_name: StringName, is_wanted: bool) -> void:
	if is_wanted == _running.has(trait_name):
		return
	if is_wanted:
		var rule: TraitRule = (_RULES[trait_name] as GDScript).new() as TraitRule
		rule.name = String(trait_name).to_pascal_case()
		rule.player = get_parent() as PlayerController
		rule.upgrade = PlayerPassives.UPGRADES.get_trait(trait_name)
		add_child(rule)
		_running[trait_name] = rule
	else:
		(_running[trait_name] as TraitRule).queue_free()
		_running.erase(trait_name)
