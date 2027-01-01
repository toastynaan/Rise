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
	var next: int = school
	for n in Schools.NAMES.size():
		next = wrapi(next + by, 0, Schools.NAMES.size())
		if not _find_moves(next).is_empty():
			break
	_open_school(next)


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


func _find_moves(of_school: int) -> Array[AbilityDefinition]:
	return _player.ability_pool.abilities.filter(func(definition: AbilityDefinition) -> bool:
		return definition.kind == AbilityDefinition.Kind.AUTO and definition.school == of_school and not definition.is_merged and definition.fusion == &"")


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
