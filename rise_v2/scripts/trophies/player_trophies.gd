class_name PlayerTrophies
extends Node
## The trophies the player has found, and how many of each. They work by
## themselves, have no slots, and stack without limit.
##
## Add as a child of Player, named "Trophies". It expects a sibling named
## "Stats".
##
## Chests give them. See LevelUpFlow and TrophyDealer. A trophy that only
## adds to a bonus is written to PlayerStats. One that does something gets a
## TrophyPower as a child of this node.

signal changed

## What the player reads. Rename them here, and nowhere else.
const NAME: String = "Trophy"
const PLURAL: String = "Trophies"

const _POOL_PATH: String = "res://resources/trophies/trophies.tres"

static var _pool: TrophyList

## Trophy id to how many the player has.
var _counts: Dictionary = {}

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _stats: PlayerStats = $"../Stats"


## Every trophy there is. Loaded when first asked for: the list names the
## scripts of the powers, and those need this class to be ready.
static func get_pool() -> TrophyList:
	if _pool == null:
		_pool = load(_POOL_PATH)
	return _pool


## What a chest shows. A trophy whose bonus is at its limit is left out.
func deal(count: int) -> Array[TrophyDefinition]:
	var closed: Array[TrophyDefinition] = get_pool().trophies.filter(func(trophy: TrophyDefinition) -> bool: return trophy.power == null and _stats.is_at_limit(trophy.bonus))
	return TrophyDealer.deal(get_pool(), count, _stats.get_luck_chance(), closed)


func take(id: StringName) -> void:
	_set_count(id, get_count(id) + 1)
	changed.emit()


func get_count(id: StringName) -> int:
	return _counts.get(id, 0)


## Every trophy the player has: id to count.
func get_counts() -> Dictionary:
	return _counts


## Puts back trophies carried over from the floor before.
func restore(counts: Dictionary) -> void:
	for id: StringName in counts:
		_set_count(id, counts[id])
	changed.emit()


## Drops them all. For the training menu and tests.
func clear() -> void:
	for id: StringName in _counts.keys():
		_set_count(id, 0)
	changed.emit()


func _set_count(id: StringName, count: int) -> void:
	_counts[id] = count
	if count == 0:
		_counts.erase(id)
	var trophy: TrophyDefinition = get_pool().find(id)
	if trophy.power == null:
		_stats.set_bonus(StringName("trophy_" + id), trophy.bonus, trophy.amount * count)
	else:
		_get_power(trophy).set_count(count)


func _get_power(trophy: TrophyDefinition) -> TrophyPower:
	var power: TrophyPower = get_node_or_null(NodePath(trophy.id)) as TrophyPower
	if power == null:
		power = trophy.power.new() as TrophyPower
		power.name = trophy.id
		power.player = _player
		add_child(power)
	return power
