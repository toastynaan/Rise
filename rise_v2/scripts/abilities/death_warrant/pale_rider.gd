extends Ability
## Pale Rider (Soul + Blade). A ghost on horseback charges from the player
## to the Condemned enemy, cuts everything in between and knocks normal
## enemies aside. It leaves the Condemned for the player, and the lane stays
## clear for a moment. The ride itself is a RiderCharge.
##
## Values read from the data file: damage, cooldown, range, width, lane
## (seconds the lane stays clear), force, status_time, status_power.


func _activate() -> bool:
	var rule: DeathWarrantRule = DeathWarrantRule.find(self)
	if rule == null:
		return false
	var foe: Foe = rule.get_nearest(global_position, value("range", 18.0))
	if foe == null:
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), value("force", 8.0))
	hit.throws = true
	hit.lift = 0.4
	var charge: RiderCharge = RiderCharge.new()
	charge.hit = hit
	charge.half_width = scaled_area(value("width", 1.2))
	charge.lane_time = value("lane", 1.5) * player.stats.get_duration_multiplier()
	charge.spared = rule.get_keys()
	Level.of(self).add_child(charge)
	charge.launch(global_position, foe)
	player.offense.report_cut(charge.get_way(), self)
	Sfx.play(&"boss_roar", -13.0)
	return true
