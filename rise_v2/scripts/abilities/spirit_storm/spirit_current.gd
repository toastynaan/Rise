class_name SpiritCurrent
extends RefCounted
## How the chains of one Chain Lightning cast go over standing souls. All
## chains of a cast share one: each soul is used once, and makes the whole
## cast stronger.
##
## With `takes` above 0 the chain takes the souls along (Line of the
## Departed). At its last enemy that many fly out as loosed souls, and the
## rest fly to the player.
##
## Owned by ChainCast, made by Chain Lightning. ChainRun calls cross(),
## get_strength() and finish().

const _LOOSED_SHARE: float = 0.8

var takes: int = 0
var damage: float = 0.0

var _rule: SpiritStormRule
var _used: Dictionary = {}
var _taken: Array[StandingSoul] = []


## Null without the Fusion.
static func make(source: Node, most_taken: int, chain_damage: float) -> SpiritCurrent:
	var rule: SpiritStormRule = SpiritStormRule.find(source)
	if rule == null or rule.souls == null:
		return null
	var current: SpiritCurrent = SpiritCurrent.new()
	current._rule = rule
	current.takes = most_taken
	current.damage = chain_damage
	return current


func get_strength() -> float:
	return SpiritStormRule.get_strength(_used.size())


func count_taken() -> int:
	return _taken.size()


## Goes over the souls between here and the next enemy. Returns where the
## chain stands then.
func cross(from: Vector3, reach: float, skip: Dictionary) -> Vector3:
	if not _is_ready():
		return from
	var path: Array[StandingSoul] = _rule.lead(from, reach, skip, _used)
	var at: Vector3 = _rule.cross(from, path)
	if takes > 0:
		for soul in path:
			_rule.souls.take(soul)
			SoulFx.tear(_rule, soul.place, soul.yaw, soul.body)
			_taken.append(soul)
	return at


## The chain has struck its last enemy at `place`.
func finish(place: Vector3) -> void:
	if _taken.is_empty() or not _is_ready():
		return
	var flights: SoulFlights = SoulFlights.of(_rule)
	var left: int = takes
	for soul in _taken:
		if left > 0:
			var hit: HitInfo = SoulRules.make_hit(_rule.player, Souls.LOOSED, damage * _LOOSED_SHARE)
			if flights.loose(place, hit):
				left -= 1
				continue
		soul.place = place
		_rule.souls.send_home(soul)
	SoulFx.ring(_rule, place, 2.2)
	Sfx.play(&"spell", -8.0)
	_taken.clear()


func _is_ready() -> bool:
	return is_instance_valid(_rule) and is_instance_valid(_rule.souls)
