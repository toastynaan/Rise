class_name ManualSkill
extends Node
## Base script for a skill the player fires by hand: a class skill on a
## mouse button, or a movement skill on Shift.
##
## SkillSlots makes one node per equipped skill, as its own child. A new
## skill extends this script and overrides the functions at the bottom.
##
## A skill that moves the player does it through adjust_velocity(), which
## PlayerController calls every tick.

var definition: AbilityDefinition
var player: PlayerController

var _cooldown_left: float = 0.0


## Called by SkillSlots before the node enters the scene.
func setup(skill_definition: AbilityDefinition, owner_player: PlayerController) -> void:
	definition = skill_definition
	player = owner_player
	name = String(skill_definition.id).to_pascal_case()


## The number called `key` in the skill's data file.
func value(key: String, fallback: float = 0.0) -> float:
	return definition.base_values.get(key, fallback)


func is_ready() -> bool:
	return _cooldown_left <= 0.0


## 0 when the skill is ready, 1 just after it was used.
func get_cooldown_ratio() -> float:
	return clampf(_cooldown_left / value("cooldown", 1.0), 0.0, 1.0)


func start_cooldown() -> void:
	_cooldown_left = value("cooldown", 1.0)


## A finished hit with the player's bonuses, marked as dealt by this skill.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(kind, damage, force)
	hit.source = definition.id
	return hit


## The button went down.
func press() -> void:
	if is_ready():
		_on_pressed()


## The button came up.
func release() -> void:
	_on_released()


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta * player.stats.get_cooldown_rate(), 0.0)


## Override: the button went down and the skill is off cooldown. Call
## start_cooldown() once the skill has actually been used.
func _on_pressed() -> void:
	pass


## Override for skills that are held and released.
func _on_released() -> void:
	pass


## Override to move the player. Receives the velocity the player would
## have this tick and returns the velocity to use.
func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	return velocity


## Override to react once the player has moved this tick.
func after_move(_on_floor: bool) -> void:
	pass


## Override: true while the skill should stop the player from jumping.
func blocks_jump() -> bool:
	return false


## Override: true while the swarm should not push or slow the player.
func ignores_crowd() -> bool:
	return false
