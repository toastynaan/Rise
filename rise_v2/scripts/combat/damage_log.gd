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
	&"launched_bodies": "Launched bodies",
	&"volatile_blast": "Volatile blasts",
	&"wall_chunks": "Flying rubble",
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
