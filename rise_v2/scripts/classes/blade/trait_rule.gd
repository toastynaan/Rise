class_name TraitRule
extends Node
## Base script for a rule that runs while the player has a trait. See
## BladeRules, which makes and removes them.
##
## Override _on_horde_ready() to change the swarm's rules, _step() for work
## on every tick, and _end() to put things back.

var player: PlayerController
var horde: HordeSim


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


func _on_horde_ready() -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _end() -> void:
	pass
