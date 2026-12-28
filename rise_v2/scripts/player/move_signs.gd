extends Node
## The sign of each move that takes skill: one small sound and one small
## thing to see, so that the player knows they did it.
##
## A child of Tech in the player, named "Signs". It listens to PlayerTech.
## What the signs look like is in MoveShapes. The plain sounds of jumping and
## landing are in MoveSteps.

const _SOUNDS: Dictionary[PlayerTech.Move, StringName] = {
	PlayerTech.Move.SLIDE_HOP: &"slide_hop",
	PlayerTech.Move.DASH_SLIDE: &"dash_slide",
	PlayerTech.Move.CLEAN_LANDING: &"clean_landing",
	PlayerTech.Move.HEAD_HOP: &"head_hop",
	PlayerTech.Move.KICK_OFF: &"kick_off",
	PlayerTech.Move.AIR_JUMP: &"air_jump",
}
const _VOLUMES: Dictionary[PlayerTech.Move, float] = {
	PlayerTech.Move.SLIDE_HOP: -10.0,
	PlayerTech.Move.DASH_SLIDE: -7.0,
	PlayerTech.Move.CLEAN_LANDING: -5.0,
	PlayerTech.Move.HEAD_HOP: -4.0,
	PlayerTech.Move.KICK_OFF: -4.0,
	PlayerTech.Move.AIR_JUMP: -6.0,
}

## How many head hops and clean landings came right before the next one.
var _rows: Dictionary[PlayerTech.Move, int] = {}
var _voice: MoveVoice = MoveVoice.new()
var _steps: MoveSteps = MoveSteps.new()
var _shapes: MoveShapes = MoveShapes.new()

@onready var _player: PlayerController = $"../.." as PlayerController


func _ready() -> void:
	add_child(_voice)
	add_child(_shapes)
	_steps.setup(_player)
	add_child(_steps)
	(get_parent() as PlayerTech).done.connect(_on_move_done)


## A row of head hops ends on the ground, a row of clean landings when the
## speed of the slide is gone.
func _physics_process(_delta: float) -> void:
	if not _player.is_on_floor():
		return
	_rows.erase(PlayerTech.Move.HEAD_HOP)
	if not _player.slide.is_coasting():
		_rows.erase(PlayerTech.Move.CLEAN_LANDING)


func _on_move_done(move: PlayerTech.Move, place: Vector3, way: Vector3) -> void:
	_voice.play(_SOUNDS[move], _VOLUMES[move], _count(move))
	match move:
		PlayerTech.Move.SLIDE_HOP:
			_shapes.show_fan(place, way)
		PlayerTech.Move.DASH_SLIDE:
			_shapes.show_streaks(place, way)
		PlayerTech.Move.CLEAN_LANDING:
			_shapes.show_ring(place, _player.velocity.slide(Vector3.UP))
		PlayerTech.Move.HEAD_HOP:
			_shapes.show_bones(place)
		PlayerTech.Move.KICK_OFF:
			_shapes.show_kick(place, _get_way_off(place, way))
		PlayerTech.Move.AIR_JUMP:
			_shapes.show_fire(place)


## How many of the same move came right before this one. Only the moves that
## are done in a row are counted.
func _count(move: PlayerTech.Move) -> int:
	if move != PlayerTech.Move.HEAD_HOP and move != PlayerTech.Move.CLEAN_LANDING:
		return 0
	var before: int = _rows.get(move, 0)
	_rows[move] = before + 1
	return before


## Straight away from the wall that was kicked, flat.
func _get_way_off(place: Vector3, way: Vector3) -> Vector3:
	var off: Vector3 = (_player.global_position - place).slide(Vector3.UP)
	if off.length() < 0.1:
		return way
	return off.normalized()
