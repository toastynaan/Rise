class_name ThreadRun
extends Node3D
## The thread of White Thread on its way: it steps from body to body, always
## toward where the camera looks. Everyone it enters is Frozen and Shocked.
## Made by the skill, which sets the values. Frees itself.

const _FIRST_REACH: float = 14.0
const _REACH: float = 6.0
const _HAND: Vector3 = Vector3(0.0, 1.25, 0.0)
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
## The thread hangs at head height, or the crowd would hide it.
const _OVER: Vector3 = Vector3(0.0, 1.85, 0.0)
const _HAND_GAP: float = 0.1
const _WHITE: Color = Color(0.9, 0.97, 1.0)
## Back Down the Line.
const _BACK_WAIT: float = 0.45
const _BACK_GAP: float = 0.07

var player: PlayerController
var hit: HitInfo
var bodies: int = 20
var time_left: float = 4.0
var freeze_time: float = 4.0
## True if it runs back at the end and sets everyone off.
var comes_back: bool = false
## Everyone it has entered, in order.
var line: Array[Foe] = []

var _entered: Dictionary = {}
var _step_gap: float
var _step_wait: float = 0.0
var _hand_wait: float = 0.0
var _way_back: int = -1


func _ready() -> void:
	_step_gap = time_left / bodies


func _physics_process(delta: float) -> void:
	time_left -= delta
	_step_wait -= delta
	if _way_back >= 0:
		_run_back()
		return
	_draw_from_hand(delta)
	if _step_wait <= 0.0:
		_step()
	if time_left <= 0.0 or line.size() >= bodies:
		_end()


func _step() -> void:
	var from: Vector3 = player.global_position if line.is_empty() else line.back().get_position()
	var next: Foe = _find_next(from)
	if next == null:
		return
	_step_wait = _step_gap
	var to: Vector3 = next.get_position()
	_entered[next.get_key()] = true
	line.append(next)
	var start: Vector3 = from + (_HAND if line.size() == 1 else _OVER)
	LightningBolts.draw(self, start, to + _OVER, 0.5, 0.25, 0.5, _WHITE)
	if line.size() > 1:
		LightningBolts.draw(self, start, to + _OVER, 0.2, time_left + 0.8, 0.0, _WHITE)
	LightningFx.sparks(self, to + _CHEST)
	LightningFx.flash(self, to, 5.0, 0.5)
	Sfx.play(&"bolt", -12.0)
	next.strike(hit, Vector3.ZERO)
	if next.is_alive():
		_freeze(next)


## The one that lies best toward where the camera looks.
func _find_next(from: Vector3) -> Foe:
	var heading: Vector3 = SkillAim.get_flat_direction(player)
	var reach: float = _FIRST_REACH if line.is_empty() else _REACH
	var nav: NavGrid = HordeSim.find(self).nav
	var best: Foe = null
	var best_score: float = 0.0
	for foe in LightningTargets.around(self, from, reach):
		if _entered.has(foe.get_key()):
			continue
		var offset: Vector3 = (foe.get_position() - from).slide(Vector3.UP)
		var ahead: float = offset.normalized().dot(heading)
		# The first one is simply the nearest ahead.
		var score: float = ahead * (1.0 if line.is_empty() else 2.0) + 1.0 - offset.length() / reach
		if ahead > 0.15 and score > best_score and nav.has_clear_line(from, foe.get_position()):
			best = foe
			best_score = score
	return best


func _freeze(foe: Foe) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index != -1:
		horde.status.ice.freeze(index, freeze_time, true)
	else:
		horde.status.ice.freeze_boss(foe.get_boss(), freeze_time)
	horde.status.shock.shock_foe(foe, hit.status_time, hit.status_power)
	IceSpikes.ring(self, foe.get_position(), 0.55, 0.7, 0.35)
	FrostFx.chips(self, foe.get_position() + _CHEST)


func _draw_from_hand(delta: float) -> void:
	_hand_wait -= delta
	if _hand_wait > 0.0:
		return
	_hand_wait = _HAND_GAP
	var hand: Vector3 = player.global_position + _HAND + player.get_facing_direction() * 0.4
	var to: Vector3 = hand + SkillAim.get_flat_direction(player) * 1.5
	if not line.is_empty() and line[0].get_position().distance_to(hand) < _FIRST_REACH + 4.0:
		to = line[0].get_position() + _OVER
	LightningBolts.draw(self, hand, to, 0.26, 0.16, 0.2, _WHITE)


func _end() -> void:
	if not comes_back or line.is_empty():
		queue_free()
		return
	_way_back = line.size() - 1
	_step_wait = _BACK_WAIT


func _run_back() -> void:
	if _step_wait > 0.0:
		return
	_step_wait = _BACK_GAP
	var foe: Foe = line[_way_back]
	var to: Vector3 = player.global_position + _HAND
	if _way_back > 0:
		to = line[_way_back - 1].get_position() + _OVER
	LightningBolts.draw(self, foe.get_position() + _OVER, to, 0.5, 0.28, 0.7)
	LightningFx.sparks(self, foe.get_position() + _CHEST)
	LightningFx.flash(self, foe.get_position(), 7.0)
	Sfx.play(&"bolt", -8.0)
	AbsoluteStormRule.set_off(self, foe, hit)
	_way_back -= 1
	if _way_back < 0:
		queue_free()
