class_name MoveSteps
extends Node
## The plain sounds of the body: a jump, a landing, the start of a slide.
## They keep quiet when a move with a sound of its own happens in the same
## moment. The dust of jumps and landings is in RisenDust.
##
## Made by MoveSigns, as its child.

const _JUMP_DB: float = -9.0
const _SLIDE_DB: float = -9.0
## A landing slower than this makes no sound, in m/s. A normal jump lands at
## about 9.
const _SOFT: float = 3.0
const _HARD: float = 11.0
const _SOFT_DB: float = -18.0
const _HARD_DB: float = -6.0
const _HARDEST_DB: float = -1.0
## In the air for less than this is a bump in the ground, in seconds.
const _BUMP_TIME: float = 0.1
## Ticks after a move in which a slide starts in silence.
const _MOVE_TICKS: int = 10
const _SLIDE_PAUSE: float = 0.4

var _player: PlayerController
var _fall_speed: float = 0.0
var _air_time: float = 0.0
var _was_sliding: bool = false
var _slide_wait: float = 0.0
var _move_tick: int = -100


func setup(player: PlayerController) -> void:
	_player = player
	(player.get_node("Tech") as PlayerTech).done.connect(_on_move_done)
	(player.get_node("Jump") as PlayerJump).jumped.connect(_on_jumped)


func _physics_process(delta: float) -> void:
	_watch_landing(delta)
	_watch_slide(delta)


func _on_move_done(_move: PlayerTech.Move, _place: Vector3, _way: Vector3) -> void:
	_move_tick = Engine.get_physics_frames()


## Waits for the end of the tick, because the move may be told of after the
## jump.
func _on_jumped() -> void:
	_play_jump.call_deferred()


func _play_jump() -> void:
	if _move_tick != Engine.get_physics_frames():
		Sfx.play(&"jump", _JUMP_DB)


func _watch_landing(delta: float) -> void:
	if not _player.is_on_floor():
		_air_time += delta
		_fall_speed = maxf(-_player.velocity.y, 0.0)
		return
	if _air_time > _BUMP_TIME and _fall_speed > _SOFT:
		_play_landing(_fall_speed)
	_air_time = 0.0
	_fall_speed = 0.0


func _play_landing(speed: float) -> void:
	if speed < _HARD:
		Sfx.play(&"land", remap(speed, _SOFT, _HARD, _SOFT_DB, _HARD_DB))
	else:
		Sfx.play(&"land_hard", minf(remap(speed, _HARD, _HARD * 2.0, _HARD_DB, _HARDEST_DB), _HARDEST_DB))


func _watch_slide(delta: float) -> void:
	_slide_wait = maxf(_slide_wait - delta, 0.0)
	var slides: bool = _player.slide.is_sliding
	if slides and not _was_sliding:
		if _slide_wait <= 0.0 and Engine.get_physics_frames() - _move_tick > _MOVE_TICKS:
			Sfx.play(&"slide_start", _SLIDE_DB)
		_slide_wait = _SLIDE_PAUSE
	_was_sliding = slides
