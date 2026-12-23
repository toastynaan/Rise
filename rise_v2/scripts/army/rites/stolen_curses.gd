class_name StolenCurses
extends RefCounted
## Stolen Curses, a step of the Necromancer. A summon that strikes an
## enemy carrying a status takes it up and passes it to the next enemy it
## strikes, at half strength. Once every two seconds for each summon.
##
## ArmyCombat calls pass_on() just before a strike lands.

const _EVERY: float = 2.0
const _STRENGTH: float = 0.5
const _REACH: float = 1.2


static func pass_on(army: ArmySim, summon: Summon, target: Vector3) -> void:
	if summon.curse_wait > 0.0 or not target.is_finite() or not army.has_trait(&"stolen_curses"):
		return
	var horde: HordeSim = army.horde
	var index: int = horde.find_nearest(target, _REACH)
	if index == -1:
		return
	if summon.curse == Status.Kind.NONE:
		_take(horde, summon, index)
	elif not horde.status.has(index, summon.curse):
		horde.status.apply(index, summon.curse, summon.curse_time, summon.curse_power)
		summon.curse = Status.Kind.NONE
		summon.curse_wait = _EVERY


static func _take(horde: HordeSim, summon: Summon, index: int) -> void:
	for kind in Status.SHOW_ORDER:
		if not horde.status.has(index, kind):
			continue
		var slot: int = index * Status.COUNT + kind
		summon.curse = kind as Status.Kind
		summon.curse_time = maxf(horde.agents.status_times[slot], 1.0)
		summon.curse_power = horde.agents.status_powers[slot] * _STRENGTH
		return
