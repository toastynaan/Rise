class_name Breath
extends RefCounted
## One bolt of Breath of Life: whoever it kills sits up as one of the
## passing dead, Galvanized. Only normal enemies do.
##
##   var risen: int = Breath.strike(self, place, 3.2, hit, 8, 8.0)


static func strike(source: Node, place: Vector3, radius: float, hit: HitInfo, most: int, seconds: float) -> int:
	var army: ArmySim = ArmySim.find(source)
	var horde: HordeSim = HordeSim.find(source)
	var found: Array = Array(horde.query_circle(place, radius))
	found.sort_custom(func(a: int, b: int) -> bool:
		return horde.agents.positions[a].distance_squared_to(place) < horde.agents.positions[b].distance_squared_to(place))
	var spots: Array[Vector3] = []
	for index: int in found:
		var spot: Vector3 = horde.agents.positions[index]
		var may_rise: bool = spots.size() < most and not horde.is_agent_heavy(index) and army != null
		# Whoever gets up again leaves no body.
		hit.vanishes = may_rise
		horde.damage_agent(index, hit, (spot - place).slide(Vector3.UP).normalized())
		if may_rise and horde.agents.healths[index] <= 0.0:
			spots.append(spot)
	hit.vanishes = false
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(place) <= radius + enemy.radius:
			enemy.take_hit(hit, (enemy.global_position - place).slide(Vector3.UP).normalized())
	var risen: int = 0
	var rule: StormLegionRule = StormLegionRule.of(source)
	for spot in spots:
		if army.get_count() >= ArmySim.MAX_BODIES or not horde.nav.is_walkable_at(spot):
			continue
		var summon: Summon = army.raise_passing(spot, seconds, hit.source)
		if summon == null:
			continue
		risen += 1
		if rule != null:
			rule.galvanized.charge(summon, seconds + Summon.RISE_TIME)
		LightningBolts.draw(source, place + Vector3.UP * 0.2, spot + Vector3.UP * 0.2, 0.34, 0.35, 0.7, LightningBolts.COLD)
	return risen
