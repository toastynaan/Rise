class_name KiEcho
extends RefCounted
## Fires a copy of one ability once, from another place and weaker, and goes
## on running it until end(). For Many Bodies. It works the way SoulDoubles
## does: PlayerOffense.double_share is set, and the player counts as standing
## there for as long as the copy acts.

const _LATE: int = 6

var _player: PlayerController
var _place: Vector3
var _share: float
var _copy: Ability
var _hands: Node3D
var _wait: int = _LATE
var _has_fired: bool = false


func _init(parent: Node3D, player: PlayerController, place: Vector3, share: float, ability: Ability) -> void:
	_player = player
	_place = place
	_share = share
	_hands = Node3D.new()
	parent.add_child(_hands)
	_hands.global_position = place
	_copy = (ability.definition.behaviour as GDScript).new() as Ability
	_copy.setup(ability.definition, player)
	_copy.set("_cooldown_left", INF)
	_hands.add_child(_copy)
	_copy.set_physics_process(false)
	_copy.restore(ability.get_steps(), ability.get_milestones(), ability.tier)


func step(delta: float) -> void:
	if not is_instance_valid(_copy):
		return
	var here: Vector3 = _player.global_position
	_player.offense.double_share = _share
	_player.global_position = _place
	_wait -= 1
	if _wait <= 0 and not _has_fired:
		# With nobody to aim at it tries again shortly.
		_has_fired = _copy._activate()
		_wait = _LATE
	_copy._physics_process(delta)
	_player.global_position = here
	_player.offense.double_share = 0.0


func end() -> void:
	if is_instance_valid(_hands):
		_hands.queue_free()
