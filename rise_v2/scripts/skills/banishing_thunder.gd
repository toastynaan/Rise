extends ManualSkill
## Banishing Thunder, the Riftstorm Mage's skill. Normal enemies in front of
## the player are Shocked and vanish. A second later they stand in a wide
## ring around the point the player aimed at, and a bolt runs to each. See
## BanishedRing.
##
## Values read from the data file: cooldown, damage (of a bolt), most, reach
## (how far in front), range (of the aim), ring (its radius), wait,
## status_time, status_power (arc damage).
##
## Traits handled here:
##   the_ring_closes         the ring folds in and a great bolt strikes it
##   thunder_without_a_sky   the bolts stay as a turning wheel

## The cosine of half the angle in front that counts.
const _CONE: float = 0.35
const _CLOSE_ARMS: float = 2.0
const _CLOSE_SHARE: float = 3.0
const _WHEEL_SHARE: float = 0.5


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_running():
		return
	var ring: BanishedRing = BanishedRing.new()
	var center: Vector3 = player.global_position
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var goal: Vector3 = RiftSpots.find_open(horde, SkillAim.get_ground_point(player, value("range", 18.0)))
	ring.position = goal if goal.is_finite() else center
	ring.store = RiftStore.new(horde)
	ring.from = _take(horde, ring.store, center, ahead)
	ring.radius = value("ring", 6.0) * player.stats.get_area_multiplier()
	ring.wait = value("wait", 1.0)
	ring.hit = DimensionalStormRule.make_bolt_hit(player, definition.id, value("damage"))
	if player.traits.has(&"the_ring_closes"):
		ring.close_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CLOSE_SHARE, 6.0)
	if player.traits.has(&"thunder_without_a_sky"):
		ring.wheel_hit = DimensionalStormRule.make_bolt_hit(player, definition.id, value("damage") * _WHEEL_SHARE)
	Level.of(self).add_child(ring)
	Sfx.play(&"well", -3.0)
	start_cooldown()


## Takes the nearest ones in front out of the world. Returns the middle of
## where they stood.
func _take(horde: HordeSim, store: RiftStore, center: Vector3, ahead: Vector3) -> Vector3:
	var agents: HordeAgents = horde.agents
	var found: Array[int] = []
	for index in horde.query_circle(center, value("reach", 9.0) * player.stats.get_area_multiplier()):
		var offset: Vector3 = RiftSpots.flat(agents.positions[index] - center)
		var is_in_front: bool = offset.length() < _CLOSE_ARMS or offset.normalized().dot(ahead) >= _CONE
		if is_in_front and horde.status.rift.can_fold(index):
			found.append(index)
	found.sort_custom(func(a: int, b: int) -> bool: return agents.positions[a].distance_squared_to(center) < agents.positions[b].distance_squared_to(center))
	var sample: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	var middle: Vector3 = Vector3.ZERO
	for index in found:
		if store.get_count() >= int(value("most", 20.0)):
			break
		var place: Vector3 = agents.positions[index]
		horde.status.shock.shock(index, sample.status_time, sample.status_power)
		if store.take(index):
			middle += place
			VoidFx.mark(self, place)
			LightningBolts.draw(self, place, place + Vector3.UP * 2.2, 0.24, 0.2, 0.4, DimensionalStormRule.TINT)
	if store.get_count() == 0:
		return center + ahead
	middle /= store.get_count()
	LightningFx.burst(self, middle, 2.5)
	LightningFx.flash(self, middle, 7.0, 0.8)
	return middle
