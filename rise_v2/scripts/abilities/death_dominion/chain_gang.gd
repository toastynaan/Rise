class_name ChainGang
extends RefCounted
## Chain Gang, what Death Dominion makes of Soul Chains. A shackled enemy
## that dies gets up again, still shackled, and turns on the tough enemy at
## the other end. Five for each chain, until the chain ends.
##
## SoulChain owns one, reports the dead and calls step() every tick.

const MOST: int = 5
const SOURCE: StringName = &"chain_gang"
const _STRENGTH: float = 1.3

var raised: int = 0
var gang: Array[Summon] = []

var _waiting: PackedVector3Array = PackedVector3Array()


## A prisoner died there of `source`.
func note_death(place: Vector3, source: StringName) -> void:
	if raised + _waiting.size() < MOST and not DeathDominionRule.QUIET.has(source):
		_waiting.append(place)


func step(chain: Node, anchor: Foe, seconds: float) -> void:
	var rule: DeathDominionRule = DeathDominionRule.of(chain)
	if rule == null:
		return
	for place in _waiting:
		var summon: Summon = rule.raise_shadow(place, seconds, SOURCE, _STRENGTH)
		if summon != null:
			raised += 1
			gang.append(summon)
			SoulFx.ring(chain, place, 1.1)
	_waiting.clear()
	for n in range(gang.size() - 1, -1, -1):
		var summon: Summon = gang[n]
		if not summon.is_alive() or summon.life_left <= 0.0:
			gang.remove_at(n)
		else:
			summon.foe = anchor


## The chain is gone, and so are they.
func end() -> void:
	for summon in gang:
		summon.life_left = minf(summon.life_left, 0.01)
