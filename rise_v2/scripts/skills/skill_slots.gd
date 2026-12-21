class_name SkillSlots
extends Node
## The player's three hand-fired skills.
##
## Add as a child of Player, named "Skills". Each equipped skill is a child
## node running its own script.
##
##   PRIMARY    left mouse. The first class's skill.
##   SECONDARY  right mouse. The second school's skill, from a Tier 2 class.
##   MOVEMENT   Shift. A movement skill picked from a level-up card.

signal changed

enum Slot { PRIMARY, SECONDARY, MOVEMENT }

const SLOT_COUNT: int = 3
const SLOT_LABELS: Array[String] = ["LMB", "RMB", "Shift"]

var _skills: Array[ManualSkill] = [null, null, null]

@onready var _player: PlayerController = get_parent() as PlayerController


func get_skill(slot: Slot) -> ManualSkill:
	return _skills[slot]


## Puts a skill in a slot, replacing whatever was there.
func equip(slot: Slot, definition: AbilityDefinition) -> void:
	if _skills[slot] != null:
		_skills[slot].queue_free()
	var skill: ManualSkill = (definition.behaviour as GDScript).new() as ManualSkill
	skill.setup(definition, _player)
	add_child(skill)
	_skills[slot] = skill
	changed.emit()


func has_equipped(definition: AbilityDefinition) -> bool:
	for skill in _skills:
		if skill != null and skill.definition == definition:
			return true
	return false


func press(slot: Slot) -> void:
	if _skills[slot] != null:
		_skills[slot].press()


func release(slot: Slot) -> void:
	if _skills[slot] != null:
		_skills[slot].release()


## The functions below pass PlayerController's questions on to every skill.
func adjust_velocity(velocity: Vector3, on_floor: bool, delta: float) -> Vector3:
	for skill in _skills:
		if skill != null:
			velocity = skill.adjust_velocity(velocity, on_floor, delta)
	return velocity


func after_move(on_floor: bool) -> void:
	for skill in _skills:
		if skill != null:
			skill.after_move(on_floor)


func blocks_jump() -> bool:
	for skill in _skills:
		if skill != null and skill.blocks_jump():
			return true
	return false


func ignores_crowd() -> bool:
	for skill in _skills:
		if skill != null and skill.ignores_crowd():
			return true
	return false
