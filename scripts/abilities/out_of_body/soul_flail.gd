extends Ability
## Soul Flail (Soul + Force). An unseen hand grips the soul of the toughest
## enemy by its cord and swings it around its own body, through the crowd.
## The body stands empty as long as Out of Body lets it. One swing is a
## FlailSwing.
##
## Values read from the data file: cooldown, damage, range, cord (how far
## from the body the soul swings), duration, force, status_time, status_power.


func _activate() -> bool:
	var rule: OutOfBodyRule = OutOfBodyRule.find(self)
	if rule == null:
		return false
	var foe: Foe = LightningTargets.toughest(self, global_position, value("range", 14.0))
	if foe == null:
		return false
	var soul: LooseSoul = rule.grip(foe)
	if soul == null:
		return false
	var swing: FlailSwing = FlailSwing.new()
	swing.soul = soul
	swing.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	swing.hit.throws = true
	swing.cord = scaled_area(value("cord", 4.0))
	swing.seconds = value("duration", 3.0) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(swing)
	Sfx.play(&"grasp", -4.0)
	return true
