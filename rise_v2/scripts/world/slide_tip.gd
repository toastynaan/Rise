class_name SlideTip
extends Node
## Teaches sliding and the moves of skill, one line each, at the moment the
## move would help. When that is, MoveMoments decides.
##
## A node of the level, named "SlideTip". It needs a WorldMap to show its
## lines, and does nothing without one.
##
## Each line is shown once, and never again after the player has done the
## move by themselves. A restart does not bring them back. A line gives way
## to the hint of a place, and keeps quiet while the player is close to
## death.

## Sliding itself. It is not a move of PlayerTech, so it has no number there.
const _SLIDE: int = -1
const _NONE: int = -2
## If two moves would help at once, the first in this list is taught.
const _LINES: Dictionary[int, String] = {
	_SLIDE: "Hold C or the right mouse button to slide",
	PlayerTech.Move.SLIDE_HOP: "Jump out of a fast slide to keep its speed",
	PlayerTech.Move.KICK_OFF: "Press jump beside a trunk or a wall to kick off it",
	PlayerTech.Move.HEAD_HOP: "Press jump above an enemy to spring off its head",
	PlayerTech.Move.CLEAN_LANDING: "Press C just as you land for a push. Holding it does not count",
	PlayerTech.Move.DASH_SLIDE: "Hold C while you dash to slide on with its speed",
}
## Moves the player cannot do yet. Take one out once it works.
const _NOT_BUILT: Array[int] = [PlayerTech.Move.HEAD_HOP, PlayerTech.Move.KICK_OFF]

const _SHOW_SECONDS: float = 4.5
## Time to rest between two different lines.
const _REST_SECONDS: float = 20.0
## A line that a place cut off before this much of its time may come again.
const _READ_SHARE: float = 0.5
## With less health than this the player has other worries.
const _LOW_HEALTH: float = 0.35

## The lines that are no longer needed, kept for as long as the game is open.
static var _learned: Dictionary[int, bool] = {}

var _player: PlayerController
var _map: WorldMap
var _moments: MoveMoments
## Line to the function that says whether now is the moment for it.
var _checks: Dictionary[int, Callable] = {}
var _shown: int = _NONE
var _show_left: float = 0.0
var _rest_left: float = 0.0


func _physics_process(delta: float) -> void:
	if _map == null and not _start():
		return
	if _player.slide.has_slid:
		_learn(_SLIDE)
	_rest_left = maxf(_rest_left - delta, 0.0)
	if _shown != _NONE:
		_go_on(delta)
	elif _rest_left <= 0.0 and _is_calm() and _map.get_hint().is_empty():
		_offer()


## False as long as the level has no player or no map.
func _start() -> bool:
	_player = PlayerController.find(self)
	_map = WorldMap.find(self)
	if _player == null or _map == null:
		_map = null
		return false
	_moments = MoveMoments.new(_player)
	_checks = {
		_SLIDE: _moments.can_slide,
		PlayerTech.Move.SLIDE_HOP: _moments.can_slide_hop,
		PlayerTech.Move.KICK_OFF: _moments.can_kick_off,
		PlayerTech.Move.HEAD_HOP: _moments.can_head_hop,
		PlayerTech.Move.CLEAN_LANDING: _moments.can_land_clean,
		PlayerTech.Move.DASH_SLIDE: _moments.can_dash_slide,
	}
	_player.tech.done.connect(_on_move_done)
	return true


func _on_move_done(move: PlayerTech.Move, _place: Vector3, _way: Vector3) -> void:
	_learn(move)


## The line goes away at once when the player does what it says.
func _learn(line: int) -> void:
	_learned[line] = true
	if _shown == line:
		_stop()


func _offer() -> void:
	for line in _LINES:
		if _learned.has(line) or line in _NOT_BUILT or not _checks[line].call():
			continue
		_shown = line
		_show_left = _SHOW_SECONDS
		_map.show_hint(_LINES[line])
		return


func _go_on(delta: float) -> void:
	_show_left -= delta
	if _show_left <= 0.0:
		_learn(_shown)
	elif _map.get_hint() != _LINES[_shown] or not _is_calm():
		_give_way()
	else:
		_map.show_hint(_LINES[_shown])


func _give_way() -> void:
	if _show_left < _SHOW_SECONDS * _READ_SHARE:
		_learn(_shown)
	else:
		_stop()


func _stop() -> void:
	_shown = _NONE
	_rest_left = _REST_SECONDS


func _is_calm() -> bool:
	return not _player.health.is_dead() and _player.health.get_ratio() > _LOW_HEALTH
