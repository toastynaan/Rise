class_name PracticeMoves
extends Node
## Which move the player holds in the practice yard: one at a time, at any tier,
## in either form.
##
## Add to the yard as a Node named "Moves". The keys are in PracticeYard.
##
## It only swaps its own move. What the player took from the training menu (T)
## stays, so moves can still be tried together.

signal changed

## The schools being rebuilt come first. The others follow in their own order.
const _FIRST_SCHOOLS: Array[int] = [Schools.School.FIRE, Schools.School.BLADE, Schools.School.BLOOD, Schools.School.LIGHTNING, Schools.School.FORCE, Schools.School.FROST, Schools.School.NECROMANCY]
## A rebuilt move has a folder of its own in here.
const _REBUILT: String = "res://schools/"

## Remembered until the game is closed, for the next visit.
static var _last_school: int = Schools.School.FIRE
static var _last_move: StringName = &""

var school: int = Schools.School.FIRE
## The moves of the school, in the order they are shown.
var list: Array[AbilityDefinition] = []
var current: AbilityDefinition
## The tier that was asked for. A move that has nothing there gets the nearest
## lower one. See get_tier().
var tier: int = AbilityTier.Tier.COMMON
var form: int = 0
## False: as it is when its card has just been picked. True: every upgrade that
## its tier allows.
var has_upgrades: bool = false
## Why the last key did nothing, or empty.
var problem: String = ""

var _player: PlayerController


func _ready() -> void:
	_connect.call_deferred()


func step_move(by: int) -> void:
	_choose(list[wrapi(list.find(current) + by, 0, list.size())])


func step_school(by: int) -> void:
	_open_school(get_school_beside(by))


## The school that is `by` steps further on. 1 is the next one.
func get_school_beside(by: int) -> int:
	var order: Array[int] = _FIRST_SCHOOLS.duplicate()
	for other in Schools.NAMES.size():
		if other not in order and not _find_moves(other).is_empty():
			order.append(other)
	return order[wrapi(order.find(school) + by, 0, order.size())]


func is_rebuilt(definition: AbilityDefinition) -> bool:
	return definition.resource_path.begins_with(_REBUILT)


## The next tier at which this move gains something.
func step_tier(by: int) -> void:
	var next: int = get_tier() + by
	while next > 0 and next < AbilityTier.COUNT and not _has_tier(next):
		next += by
	if next >= 0 and next < AbilityTier.COUNT:
		tier = next
		_give()


func step_form() -> void:
	if get_forms().size() > 1:
		form = (form + 1) % get_forms().size()
		_give()


func toggle_upgrades() -> void:
	has_upgrades = not has_upgrades
	_give()


## The tier the move really has.
func get_tier() -> int:
	var result: int = tier
	while result > 0 and not _has_tier(result):
		result -= 1
	return result


## The Rare forms, of which a run gives one.
func get_forms() -> Array[AbilityMilestone]:
	return current.get_options(AbilityTier.Tier.RARE, [])


## The Epic form that goes with the chosen one, or null while the tier is lower.
func get_epic() -> AbilityMilestone:
	var owned: Ability = _player.loadout.find(current)
	if owned == null or get_tier() < AbilityTier.Tier.EPIC:
		return null
	for milestone in owned.get_milestones():
		if milestone.tier == AbilityTier.Tier.EPIC:
			return milestone
	return null


func _has_tier(wanted: int) -> bool:
	var forms: Array[AbilityMilestone] = get_forms()
	var chosen: Array[AbilityMilestone] = forms.slice(form, form + 1)
	return not current.get_options(wanted, _player.fusions.get_held(), [], chosen).is_empty()


func _connect() -> void:
	_player = PlayerController.find(self)
	_open_school(_last_school)


func _open_school(wanted: int) -> void:
	school = wanted
	_last_school = wanted
	list = _find_moves(wanted)
	var index: int = list.find_custom(func(definition: AbilityDefinition) -> bool: return definition.id == _last_move)
	_choose(list[maxi(index, 0)])


## The rebuilt moves first, then the old ones.
func _find_moves(of_school: int) -> Array[AbilityDefinition]:
	var moves: Array[AbilityDefinition] = _player.ability_pool.abilities.filter(func(definition: AbilityDefinition) -> bool:
		return definition.kind == AbilityDefinition.Kind.AUTO and definition.school == of_school and not definition.is_merged and definition.fusion == &"")
	var old: Array[AbilityDefinition] = moves.filter(func(definition: AbilityDefinition) -> bool: return not is_rebuilt(definition))
	moves = moves.filter(is_rebuilt)
	moves.append_array(old)
	return moves


func _choose(definition: AbilityDefinition) -> void:
	if current != null:
		TrainingBuild.remove_ability(_player, current.id)
	current = definition
	_last_move = definition.id
	form = mini(form, maxi(get_forms().size() - 1, 0))
	_give()


func _give() -> void:
	problem = ""
	var ability: Ability = TrainingBuild.set_ability(_player, current.id, get_tier(), form, 0 if has_upgrades else 1)
	if ability == null:
		problem = "All six slots are full. Turn a move off in the menu: T"
	changed.emit()
