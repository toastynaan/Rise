class_name HeldHands
extends RefCounted
## Held Hands, what Soul Drain becomes with Spirit Storm. Its threads also
## catch standing souls. A soul on a thread stays for up to eight seconds
## and walks after the player, so the bridge comes along.
##
## Owned by Soul Drain, which calls step() on every tick and drop() at the end.

const _HAND: Vector3 = Vector3(0.0, 1.0, 0.0)
const _PACE: float = 7.6
const _NEAREST: float = 2.4
const _ROW: float = 1.5
const _WIDTH: float = 0.055

var _held: Array[StandingSoul] = []


func count() -> int:
	return _held.size()


func step(ability: Ability, reach: float, most: int) -> void:
	var souls: StandingSouls = SpiritStormRule.get_souls(ability)
	if souls == null:
		_held.clear()
		return
	var from: Vector3 = ability.global_position
	for soul in _held.duplicate():
		var is_far: bool = RiftSpots.flat_distance(soul.place, from) > reach * 1.4
		if not souls.has(soul) or is_far or soul.age >= StandingSouls.LONGEST or soul.is_carried:
			_let_go(soul)
	_catch(souls, from, reach, most)
	var view: SoulThreads = SoulThreads.of(ability)
	for n in _held.size():
		var soul: StandingSoul = _held[n]
		view.draw(ability.get_instance_id() * 37 + soul.id, from + _HAND, soul.place + _HAND * soul.size, _WIDTH)
		_lead(soul, n, from)


func drop() -> void:
	for soul in _held.duplicate():
		_let_go(soul)


func _catch(souls: StandingSouls, from: Vector3, reach: float, most: int) -> void:
	var skip: Dictionary = {}
	while _held.size() < most:
		var soul: StandingSoul = souls.nearest(from, reach, skip)
		if soul == null:
			return
		skip[soul.id] = true
		if soul.is_tied or soul.is_kept or soul.is_walking() or soul.age >= StandingSouls.LONGEST:
			continue
		soul.is_tied = true
		_held.append(soul)


## They follow in a loose row, each further back than the last.
func _lead(soul: StandingSoul, n: int, from: Vector3) -> void:
	var away: Vector3 = RiftSpots.flat(soul.place - from)
	var wanted: float = _NEAREST + _ROW * n
	soul.pace = _PACE
	soul.goal = Vector3.INF
	if away.length() > wanted + 0.4:
		soul.goal = from + away.normalized() * wanted


func _let_go(soul: StandingSoul) -> void:
	soul.is_tied = false
	soul.goal = Vector3.INF
	_held.erase(soul)
