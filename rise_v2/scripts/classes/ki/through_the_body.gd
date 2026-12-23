extends TraitRule
## Through the Body, the Monk's Synergy step. A heavy blow on an enemy that
## carries a state of another school passes the state to two enemies behind
## it, at 60% strength. A state that builds up passes one stack.

const _COUNT: int = 2
const _SHARE: float = 0.6
const _REACH: float = 4.0

var _ki: KiRules
## The most enemies whose states are passed on in one second.
var _limit: PerSecond = PerSecond.new(20)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)


func _end() -> void:
	_ki.heavy_landed.disconnect(_on_heavy)


func _on_heavy(blow: HeavyBlow) -> void:
	for foe in blow.foes:
		var states: Array = blow.states.get(foe.get_key(), [])
		if not states.is_empty() and _limit.claim():
			_pass_on(blow, foe, states)


func _pass_on(blow: HeavyBlow, foe: Foe, states: Array) -> void:
	var place: Vector3 = foe.get_position()
	var way: Vector3 = RiftSpots.flat(place - blow.origin).normalized()
	if way == Vector3.ZERO:
		way = blow.way
	var skip: Dictionary = {foe.get_key(): true}
	for n in _COUNT:
		var next: Foe = LightningTargets.nearest(player, place, _REACH, skip, false, way)
		if next == null:
			return
		skip[next.get_key()] = true
		for state: Array in states:
			KiStates.give(horde, next, state, _SHARE)
		KiFx.streak(player, place + Vector3.UP * 1.1, next.get_position() + Vector3.UP * 1.1)
