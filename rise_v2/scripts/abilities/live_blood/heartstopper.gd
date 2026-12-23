extends Ability
## Heartstopper (Blood + Lightning). Stops the heart of the toughest enemy
## near. See StoppedHeart for what happens to it.
##
## Values read from the data file: damage (of the burst, on top of what the
## wounds hold), cooldown, range, targets, time, spray (reach of the burst),
## charge (arc damage).

var _hearts: Array[StoppedHeart] = []


func _activate() -> bool:
	var skip: Dictionary = {}
	# No type on `heart`: a freed one does not count as a StoppedHeart.
	_hearts = _hearts.filter(func(heart) -> bool: return is_instance_valid(heart))
	for heart in _hearts:
		skip[heart.prey.key] = true
	var is_any: bool = false
	for n in int(value("targets", 1.0)):
		var prey: Prey = Prey.toughest(self, global_position, value("range", 14.0), skip)
		if prey == null:
			break
		skip[prey.key] = true
		is_any = true
		var heart: StoppedHeart = StoppedHeart.new()
		heart.prey = prey
		heart.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
		heart.time_left = value("time", 2.0)
		heart.spray = scaled_area(value("spray", 2.4))
		heart.charge = value("charge", 6.0)
		Level.of(self).add_child(heart)
		_hearts.append(heart)
		LightningBolts.draw(self, global_position + Vector3.UP * 1.3, prey.get_place() + Vector3.UP * 1.2 * prey.get_size(), 0.42, 0.25, 0.5, BloodCurrent.TINT)
	if is_any:
		Sfx.play(&"bolt", -6.0)
	return is_any
