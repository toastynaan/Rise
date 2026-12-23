class_name WolfHunt
extends RefCounted
## Whom the Spirit of Winter takes, and what its passing does. SpiritWolf
## calls these.

const _REACH: float = 11.0
const _CHILL_TIME: float = 3.0
const _CHILL_SHARE: float = 0.35
const _DAMAGE: float = 24.0
## The share that those beside its prey feel.
const _LANDING_SHARE: float = 0.4


## A Fading normal enemy first, then a tough one. Null for nobody.
static func find_prey(wolf: SpiritWolf) -> Foe:
	var horde: HordeSim = HordeSim.find(wolf)
	var best: int = -1
	var best_gap: float = INF
	for index in horde.status.marks.find_fading_near(wolf.place, _REACH):
		var gap: float = wolf.place.distance_to(horde.agents.positions[index])
		if gap < best_gap and not horde.is_agent_heavy(index):
			best_gap = gap
			best = index
	if best != -1:
		return Foe.from_swarm(horde, best)
	var tough: Foe = LightningTargets.toughest(wolf, wolf.place, _REACH)
	if tough != null and (tough.get_boss() != null or horde.is_agent_heavy(tough.get_index())):
		return tough
	return null


## The end of a leap: `foe` is executed or bitten, and those around are hurt.
static func land(wolf: SpiritWolf, foe: Foe) -> void:
	var marks: MarkRules = MarkRules.find(wolf)
	var hit: HitInfo = SpiritWolf.make_hit(wolf.player, _DAMAGE * wolf.size, 5.0)
	if foe.is_alive() and not marks.execute_foe(foe, SpiritWolf.SOURCE, wolf.heading, 7.0) and foe.is_alive():
		foe.strike(hit, wolf.heading)
		marks.mark_foe(foe)
	Hits.circle(wolf, wolf.place, 0.9 * wolf.size, FrostShards.weaken(hit, _LANDING_SHARE))


## Everyone it runs past is Chilled and Marked.
static func touch(wolf: SpiritWolf) -> void:
	var horde: HordeSim = HordeSim.find(wolf)
	var status: HordeStatus = horde.status
	for index in horde.query_circle(wolf.place, wolf.get_reach()):
		status.ice.chill(index, _CHILL_TIME, _CHILL_SHARE)
		status.marks.mark(index)
	for enemy in Hits.get_big_enemies(wolf):
		if enemy.get_flat_distance_to(wolf.place) <= wolf.get_reach() + enemy.radius:
			status.ice.chill_boss(enemy, _CHILL_TIME, _CHILL_SHARE)
			status.marks.mark_boss(enemy)
