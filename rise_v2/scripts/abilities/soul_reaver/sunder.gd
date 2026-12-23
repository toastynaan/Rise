extends Ability
## Sunder (Blood + Soul). Tears the soul out of the toughest enemy near. See
## SunderedSoul for what happens to the two halves.
##
## Values read from the data file: cooldown, range, damage (of the blow when
## body and soul come together again), time, share (of what hurts the soul
## that reaches the body), targets.

var _souls: Array[SunderedSoul] = []


func _activate() -> bool:
	var skip: Dictionary = {}
	# No type on `soul`: a freed one does not count as a SunderedSoul.
	_souls = _souls.filter(func(soul) -> bool: return is_instance_valid(soul))
	if player.offense.double_share > 0.0 and not _souls.is_empty():
		return false
	for soul in _souls:
		skip[soul.body.get_key()] = true
		skip[soul.get_key()] = true
	var is_any: bool = false
	for n in maxi(int(value("targets", 1.0)), 1):
		var foe: Foe = LightningTargets.toughest(self, global_position, value("range", 14.0), skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		var soul: SunderedSoul = SunderedSoul.new()
		soul.body = foe
		soul.player = player
		soul.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
		soul.time_left = value("time", 5.0) * player.stats.get_duration_multiplier()
		soul.share = value("share", 0.7)
		Level.of(self).add_child(soul)
		if soul.is_queued_for_deletion():
			break
		skip[soul.get_key()] = true
		_souls.append(soul)
		is_any = true
	return is_any
