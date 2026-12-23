class_name SwornKnife
extends RefCounted
## Shadow Assassin with the Deathwatch Fusion. It stops choosing the toughest
## enemy and appears at once behind whoever strikes the barrier, at most once
## every two seconds. Used by shadow_assassin.gd:
##
##   if sworn.is_called(self, delta): ...
##   sworn.foe            whoever struck
##   sworn.rest()         it has struck

const _WAIT: float = 2.0
## It still answers a blow this long after it, if it was busy.
const _MEMORY: float = 0.8

var foe: Foe

var _wait: float = 0.0
var _memory: float = 0.0
var _is_listening: bool = false


func is_called(ability: Ability, delta: float) -> bool:
	if not _is_listening:
		_is_listening = true
		ability.player.barrier.struck.connect(_on_struck)
	_wait -= delta
	_memory -= delta
	return _wait <= 0.0 and _memory > 0.0 and foe != null and foe.is_alive()


func rest() -> void:
	_wait = _WAIT
	_memory = 0.0


func _on_struck(blow: AegisBlow) -> void:
	if blow.landing == AegisBlow.Landing.BARRIER and blow.striker != null and (_memory <= 0.0 or not foe.is_alive()):
		foe = blow.striker
		_memory = _MEMORY
