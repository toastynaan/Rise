class_name GhostStones
extends RefCounted
## Ghost Stones, what Out of Body makes of Debris Storm. Souls that are out
## near the running player join the circling stones, ten at most. A sharp
## turn flings them, and they fly home from wherever they land.
##
## DebrisStorm owns one and calls circle() every tick and fling() at a turn.
## What a soul does to those it touches is in OutOfBodyRule.

const MOST: int = 10
const _JOIN_REACH: float = 6.0
const _MIN_RUN: float = 4.0
const _SPIN: float = 4.2
const _PULL: float = 0.22
const _FLING_SPEED: float = 22.0
const _FLING_REACH: float = 14.0
const _FAN: float = 0.5
## A soul that was flung does not join again on its way home.
const _TOO_LATE: int = LooseSoul.Leg.FLUNG

var _held: Array[LooseSoul] = []
var _spin: float = 0.0


func count() -> int:
	return _held.size()


func circle(player: PlayerController, radius: float, delta: float) -> void:
	var rule: OutOfBodyRule = OutOfBodyRule.find(player)
	if rule == null:
		_held.clear()
		return
	_spin += _SPIN * delta
	for n in range(_held.size() - 1, -1, -1):
		if not _held[n].is_held() or not _held[n].foe.is_alive():
			_held.remove_at(n)
	if player.get_horizontal_speed() >= _MIN_RUN:
		_join(rule, player.global_position)
	for n in _held.size():
		var angle: float = _spin + TAU * n / _held.size()
		var slot: Vector3 = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * (radius + 1.0)
		_held[n].hold(_held[n].place.lerp(slot, _PULL))


func _join(rule: OutOfBodyRule, here: Vector3) -> void:
	for soul in rule.find_near(here, _JOIN_REACH):
		if _held.size() >= MOST:
			return
		if soul.leg < _TOO_LATE and not soul.is_held():
			soul.hold(soul.place)
			_held.append(soul)


func fling(direction: Vector3) -> void:
	for n in _held.size():
		var angle: float = ((n + 0.5) / _held.size() - 0.5) * _FAN
		_held[n].fling(direction.rotated(Vector3.UP, angle) * _FLING_SPEED, _FLING_REACH)
	_held.clear()
