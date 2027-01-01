extends Ability
## Trial by Combat (Blade, with the Shatterguard Fusion). A dueling ring of
## light is drawn on the floor around the toughest enemy nearby. With no tough
## enemy it is drawn around the player. See DuelingRing.
##
## Values read from the data file: cooldown, damage, radius, time, reach (how
## far away it looks), strike (damage of the cut that opens armor).

const _FORCE: float = 3.0
const _CROWD_REACH: float = 9.0


func _activate() -> bool:
	var duelist: Foe = LightningTargets.toughest(self, player.global_position, value("reach", 14.0))
	if duelist == null:
		return false
	if duelist.get_boss() == null and not HordeSim.find(self).is_agent_heavy(duelist.get_index()):
		duelist = null
		if LightningTargets.nearest(self, player.global_position, _CROWD_REACH) == null:
			return false
	var ring: DuelingRing = DuelingRing.new()
	ring.player = player
	ring.duelist = duelist
	ring.radius = scaled_area(value("radius", 5.0))
	ring.left = value("time", 6.0) * player.stats.get_duration_multiplier()
	ring.line_hit = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	ring.opening_hit = make_hit(HitInfo.Kind.CUT, value("strike", 30.0), 0.0)
	ring.opening_hit.finds_gap = true
	Level.of(self).add_child(ring)
	ring.global_position = RiftSpots.on_floor(HordeSim.find(self), duelist.get_position() if duelist != null else player.global_position)
	Sfx.play(&"judgement", -7.0)
	return true
