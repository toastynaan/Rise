class_name SkillSlots
extends Node
## The player's two hand-fired skills.
##
## Add as a child of Player, named "Skills". Each equipped skill is a child
## node running its own script.
##
##   PRIMARY    left mouse. The skill of the player's first class. A run
##              has one: a pairing class does not add a second.
##   MOVEMENT   Shift. A movement skill picked from a level-up card.

signal changed

enum Slot { PRIMARY, MOVEMENT }

const SLOT_COUNT: int = 2
const SLOT_LABELS: Array[String] = ["LMB", "Shift"]

## Rules that also move the player (White Crane). Each has adjust_velocity(),
## after_move(), blocks_jump() and ignores_crowd(), as a ManualSkill does. They
## are asked after the skills.
var movers: Array[Node] = []

var _skills: Array[ManualSkill] = [null, null]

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
	for mover in movers:
		velocity = mover.call(&"adjust_velocity", velocity, on_floor, delta)
	return velocity


func after_move(on_floor: bool) -> void:
	for skill in _skills:
		if skill != null:
			skill.after_move(on_floor)
	for mover in movers:
		mover.call(&"after_move", on_floor)


func blocks_jump() -> bool:
	for skill in _skills:
		if skill != null and skill.blocks_jump():
			return true
	return movers.any(func(mover: Node) -> bool: return mover.call(&"blocks_jump"))


func ignores_crowd() -> bool:
	for skill in _skills:
		if skill != null and skill.ignores_crowd():
			return true
	return movers.any(func(mover: Node) -> bool: return mover.call(&"ignores_crowd"))


## True while one of the two skills carries the player.
func is_skill_moving() -> bool:
	for skill in _skills:
		if skill != null and skill.ignores_crowd():
			return true
	return false
