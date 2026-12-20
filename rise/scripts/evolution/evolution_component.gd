class_name EvolutionComponent
extends Node
## Changes how the character looks to match the build.
##
## Add as a child of Player, named "Evolution". Set `upgrades`,
## `experience` and `visual_root`, and fill the `evolutions` list.
##
## How it works:
## 1. The player scene has EvolutionSlot nodes under VisualRoot: places where
##    a piece can go.
## 2. Each EvolutionDefinition names a slot, a piece, and what the build
##    needs to earn it (a level and tag counts).
## 3. When the player levels up or takes an upgrade, this node picks the
##    best earned evolution for each slot and shows its piece there.
##
## Different slots can show pieces from different tags at once, so a mixed
## build looks mixed. When two evolutions want the same slot, see
## _is_better() for which one wins.
##
## Looks only. This node never changes collision, movement or combat.

## Sent when one or more slots change. `new_pieces` are the pieces added.
signal evolved(new_pieces: Array[EvolutionDefinition])

@export var upgrades: UpgradeManager
@export var experience: Experience
## Slots are searched for under this node.
@export var visual_root: Node3D
@export var evolutions: Array[EvolutionDefinition] = []

var _slots: Dictionary[StringName, EvolutionSlot] = {}
## The evolution each slot shows now. A slot with nothing is not in here.
var _shown: Dictionary[StringName, EvolutionDefinition] = {}


func _ready() -> void:
	for node: Node in visual_root.find_children("*", "Node3D"):
		var slot: EvolutionSlot = node as EvolutionSlot
		if slot != null:
			_slots[slot.slot_name] = slot

	upgrades.upgrade_acquired.connect(_on_upgrade_acquired)
	experience.leveled_up.connect(_on_leveled_up)


## True when the build has the level and the tags this evolution needs.
func is_earned(evolution: EvolutionDefinition) -> bool:
	return experience.get_level() >= evolution.required_level and upgrades.has_tags(evolution.required_tags)


## The evolution a slot shows now, or null.
func get_shown(slot_name: StringName) -> EvolutionDefinition:
	return _shown.get(slot_name)


## Every evolution shown now.
func get_all_shown() -> Array[EvolutionDefinition]:
	var all_shown: Array[EvolutionDefinition] = []
	for slot_name: StringName in _shown:
		all_shown.append(_shown[slot_name])
	return all_shown


## The lowest level at which anything can appear. For UI hints.
func get_first_level() -> int:
	var first_level: int = 0
	for evolution: EvolutionDefinition in evolutions:
		if first_level == 0 or evolution.required_level < first_level:
			first_level = evolution.required_level
	return first_level


## Works out what every slot should show and updates the slots that changed.
func refresh() -> void:
	var new_pieces: Array[EvolutionDefinition] = []
	for slot_name: StringName in _slots:
		var best: EvolutionDefinition = _find_best_for(slot_name)
		if best == get_shown(slot_name):
			continue

		if best == null:
			_shown.erase(slot_name)
			_slots[slot_name].clear()
		else:
			_shown[slot_name] = best
			_slots[slot_name].show_piece(best.piece_scene)
			new_pieces.append(best)

	if not new_pieces.is_empty():
		evolved.emit(new_pieces)


func _find_best_for(slot_name: StringName) -> EvolutionDefinition:
	var best: EvolutionDefinition = null
	for evolution: EvolutionDefinition in evolutions:
		if evolution.slot != slot_name or not is_earned(evolution):
			continue
		if best == null or _is_better(evolution, best):
			best = evolution
	return best


## The rule for two evolutions that want the same slot:
## 1. Higher priority wins.
## 2. On equal priority, the one whose tags the build has more of wins.
## 3. If that is equal too, the one earlier in the `evolutions` list wins.
func _is_better(candidate: EvolutionDefinition, current: EvolutionDefinition) -> bool:
	if candidate.priority != current.priority:
		return candidate.priority > current.priority
	return _get_tag_strength(candidate) > _get_tag_strength(current)


## How many upgrades the build has of the tags this evolution needs.
func _get_tag_strength(evolution: EvolutionDefinition) -> int:
	var strength: int = 0
	for tag: StringName in evolution.required_tags:
		strength += upgrades.get_tag_count(tag)
	return strength


func _on_upgrade_acquired(_upgrade: UpgradeDefinition, _stacks: int) -> void:
	refresh()


func _on_leveled_up(_new_level: int) -> void:
	refresh()
