class_name TraitRule
extends Node
## Base script for a rule that runs while the player has a trait. See
## BladeRules, which makes and removes them.
##
## Override _on_horde_ready() to change the swarm's rules, _step() for work
## on every tick, and _end() to put things back.

var player: PlayerController
var horde: HordeSim
## The trait of this passive's upgrade. Empty when it has none. See
## PassiveUpgrade.
var upgrade: StringName = &""


func _physics_process(delta: float) -> void:
	if horde == null:
		horde = HordeSim.find(self)
		if horde == null or not horde.is_running():
			horde = null
			return
		_on_horde_ready()
	_step(delta)


func _exit_tree() -> void:
	if horde != null and is_instance_valid(horde):
		_end()


## A number of the rule: `better` once the player has upgraded the passive,
## `base` before that.
func grade(base: float, better: float) -> float:
	if upgrade != &"" and player.traits.has(upgrade):
		return better
	return base


func _on_horde_ready() -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _end() -> void:
	pass
