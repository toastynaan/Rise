class_name SpiritStormRule
extends TraitRule
## The rule of the Spirit Storm Fusion (Lightning + Soul). Runs while the
## player has the "spirit_storm" trait. See LightningRules.
##
## The soul of a Marked enemy that dies stands where it fell for three
## seconds before it flies to the player. Lightning that jumps can go over
## standing souls as if they were bodies. They cost no jump, and each makes
## that lightning 10% stronger, up to double.
##
## Two things jump: Chain Lightning, through a SpiritCurrent, and shock arcs,
## through lead_arc(). A soul never makes a new arc. It only carries one
## further, or the arcs would drown out everything else.
##
##   SpiritStormRule.find(self)        null without the Fusion
##   SpiritStormRule.get_souls(self)   its StandingSouls, or null
##   rule.lead(from, reach, skip, used)  the souls a jump goes over next

const GROUP: String = "spirit_storm_rule"
const GAIN: float = 0.1
const MOST_GAIN: float = 1.0
## The most souls in one leap, from one enemy to the next.
const _MOST_HOPS: int = 8
## Arcs that may go over souls in a second. The others jump as usual.
const _LED_ARCS: int = 12
## A soul is worth a detour: it may be this much further than the enemy.
const _DETOUR: float = 1.7
const _CHEST: Vector3 = Vector3(0.0, 1.15, 0.0)

var souls: StandingSouls
## Counted for tests.
var crossed_count: int = 0

var _limit: PerSecond = PerSecond.new(_LED_ARCS)


static func find(node: Node) -> SpiritStormRule:
	return node.get_tree().get_first_node_in_group(GROUP) as SpiritStormRule


static func get_souls(node: Node) -> StandingSouls:
	var rule: SpiritStormRule = find(node)
	return rule.souls if rule != null else null


## What `count` souls multiply the damage by.
static func get_strength(count: int) -> float:
	return 1.0 + minf(count * GAIN, MOST_GAIN)


## A finished hit of the Fusion: a side effect that leaves its target
## Shocked and discharges nobody. `power` is the damage of the charge.
static func make_side_hit(owner_player: PlayerController, source: StringName, damage: float, seconds: float, power: float) -> HitInfo:
	var hit: HitInfo = owner_player.offense.make_hit(HitInfo.Kind.BLUNT, damage, 1.0, Schools.School.LIGHTNING)
	hit.source = source
	hit.is_secondary = true
	owner_player.offense.add_status(hit, Status.Kind.SHOCKED, seconds, power)
	return hit


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	souls = StandingSouls.new()
	souls.pay = _pay
	Level.of(horde).add_child(souls)
	player.souls.soul_takers.append(_keep)
	horde.status.shock.arcs.spirits = self


func _end() -> void:
	player.souls.soul_takers.erase(_keep)
	if horde.status != null:
		horde.status.shock.arcs.spirits = null
	if is_instance_valid(souls):
		souls.queue_free()


## Souls asks this about each Marked enemy that dies.
func _keep(death: DeathInfo) -> bool:
	return souls.add(death.position, death.yaw, death.body_scale, death) != null


func _pay(death: DeathInfo) -> void:
	player.souls.hand_back(death, _keep)


## The souls that lightning goes over from `from` before it strikes the next
## enemy. Empty if an enemy is much nearer than any soul, or if the souls lead to
## nobody. Their ids are written down in `used`.
func lead(from: Vector3, reach: float, skip: Dictionary, used: Dictionary) -> Array[StandingSoul]:
	var path: Array[StandingSoul] = []
	var good: int = 0
	var at: Vector3 = from
	for n in _MOST_HOPS + 1:
		var soul: StandingSoul = souls.nearest(at, reach, used)
		# Most jumps have no soul near and end here.
		if soul == null and path.is_empty():
			return path
		var foe: Foe = LightningTargets.nearest(horde, at, reach, skip)
		if foe != null:
			good = path.size()
		if soul == null or n == _MOST_HOPS:
			break
		if foe != null and at.distance_squared_to(foe.get_position()) * _DETOUR * _DETOUR <= at.distance_squared_to(soul.place):
			break
		used[soul.id] = true
		path.append(soul)
		at = soul.place
	for soul in path.slice(good):
		used.erase(soul.id)
	path.resize(good)
	return path


## Draws the current over a path of souls. Returns where it ends.
func cross(from: Vector3, path: Array[StandingSoul], width: float = 0.3) -> Vector3:
	var at: Vector3 = from
	for soul in path:
		LightningBolts.draw(souls, at + _CHEST, soul.place + _CHEST, width, 0.26, 0.4, StandingSouls.TINT)
		souls.light(soul)
		at = soul.place
	if not path.is_empty():
		LightningFx.sparks(souls, at + _CHEST)
		crossed_count += path.size()
	return at


## ShockArcs calls this before an arc looks for its target. The arc then
## starts from the last soul it went over.
func lead_arc(arc: ShockArc, reach: float, skip: Dictionary) -> void:
	if souls.all.is_empty() or _limit.count() >= _LED_ARCS:
		return
	var path: Array[StandingSoul] = lead(arc.place, reach, skip, {})
	if path.is_empty():
		return
	_limit.claim()
	arc.place = cross(arc.place, path, 0.2)
	arc.boost = get_strength(path.size())
