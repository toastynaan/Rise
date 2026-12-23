extends Ability
## Returning Thunder (Storm Edge: Lightning + Blade). A blade of lightning
## falls on the furthest enemy in reach and cuts its way back to the player,
## from body to body. Each is cut from behind. The blade is a ReturningBlade.
##
## Values read from the data file: damage, cooldown, range, bodies,
## status_time, status_power.

const _FORCE: float = 3.0


func _activate() -> bool:
	var first: Foe = LightningTargets.farthest(self, global_position, value("range", 18.0), {}, {})
	if first == null:
		return false
	var blade: ReturningBlade = ReturningBlade.new()
	blade.player = player
	blade.bodies_left = int(value("bodies", 15.0))
	blade.make_cut = _make_cut
	Level.of(self).add_child(blade)
	blade.start(first)
	var way: Vector3 = global_position - first.get_position()
	way.y = 0.0
	player.offense.report_cut(way.normalized(), self)
	return true


func _make_cut() -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
