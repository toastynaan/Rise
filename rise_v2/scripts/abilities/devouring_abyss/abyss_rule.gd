class_name AbyssRule
extends TraitRule
## The rule of the Devouring Abyss Fusion (Void + Soul). Runs while the
## player has the "devouring_abyss" trait. See SoulRules.
##
## A HungryHole drifts after the player. The soul of a Marked enemy that dies
## near it goes through it on its way to the player, and widens it. Souls
## torn further off fly home as usual. So the player feeds it by leading it
## to where the killing is, and it shrinks when they leave it alone.
##
##   AbyssRule.find(self)       null without the Fusion
##   AbyssRule.get_hole(self)   its HungryHole, or null
##   rule.swallow(index)        a Fading normal enemy falls in and is
##                              executed. False if it cannot, or if ten have
##                              gone in this second
##   rule.touch(place, radius)  what the hole does to everybody on it

const GROUP: String = "abyss_rule"
const SOURCE: StringName = &"devouring_abyss"
## Souls torn within this many meters of the hole go through it.
const REACH: float = 5.0
const EXECUTIONS: int = 10
const _HEAVY_FOOD: int = 3

var hole: HungryHole
var falls: AbyssFalls
## Counted for tests.
var fed_count: int = 0

var _limit: PerSecond = PerSecond.new(EXECUTIONS)
var _flights: AbyssSouls


static func find(node: Node) -> AbyssRule:
	return node.get_tree().get_first_node_in_group(GROUP) as AbyssRule


static func get_hole(node: Node) -> HungryHole:
	var rule: AbyssRule = find(node)
	return rule.hole if rule != null else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	falls = AbyssFalls.new(horde, SOURCE)
	hole = HungryHole.new()
	hole.rule = self
	hole.player = player
	hole.horde = horde
	Level.of(horde).add_child(hole)
	hole.begin()
	_flights = AbyssSouls.new()
	_flights.hole = hole
	_flights.arrived = _on_arrived
	Level.of(horde).add_child(_flights)
	player.souls.soul_takers.append(_keep)
	horde.status.marks.boss_drained.connect(_on_boss_drained)


func _step(delta: float) -> void:
	falls.step(delta)


func _end() -> void:
	player.souls.soul_takers.erase(_keep)
	if horde.status != null and horde.status.marks.boss_drained.is_connected(_on_boss_drained):
		horde.status.marks.boss_drained.disconnect(_on_boss_drained)
	if falls != null and horde.is_inside_tree():
		falls.give_up()
	for node: Node in [hole, _flights]:
		if is_instance_valid(node):
			node.queue_free()


func swallow(index: int) -> bool:
	if _limit.count() >= EXECUTIONS or not falls.can_fall(index):
		return false
	_limit.claim()
	falls.start(index, hole.global_position if hole.is_over(horde.agents.positions[index]) else horde.agents.positions[index])
	return true


## The Fading fall in, everybody else is Marked, and the tough are bitten.
func touch(place: Vector3, radius: float) -> void:
	var marks: MarkRules = horde.status.marks
	var flags: PackedInt32Array = horde.agents.body_flags
	for index in horde.query_circle(place, radius):
		if flags[index] & HordeSteering.IN_AIR:
			continue
		if marks.is_fading(index) and swallow(index):
			continue
		marks.mark(index)
		if horde.is_agent_heavy(index):
			marks.bite(index, SOURCE)
	for enemy in Hits.get_big_enemies(horde):
		if enemy.get_flat_distance_to(place) <= radius + enemy.radius:
			marks.mark_boss(enemy)
			marks.bite_boss(enemy, SOURCE)


## Souls asks this about each Marked enemy that dies.
func _keep(death: DeathInfo) -> bool:
	if not is_instance_valid(hole) or RiftSpots.flat_distance(death.position, hole.global_position) > REACH:
		return false
	return _flights.send(death)


func _on_arrived(death: DeathInfo) -> void:
	fed_count += 1
	hole.feed(_HEAVY_FOOD if death.body_scale > 1.2 else 1)
	death.position = hole.global_position
	player.souls.hand_back(death, _keep)


func _on_boss_drained(enemy: BigEnemy, souls: int) -> void:
	if is_instance_valid(hole) and enemy.get_flat_distance_to(hole.global_position) <= REACH:
		hole.feed(souls)
