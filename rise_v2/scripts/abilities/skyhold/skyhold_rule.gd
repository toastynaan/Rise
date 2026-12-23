class_name SkyholdRule
extends TraitRule
## The rule of the Skyhold Fusion (Lightning + Force). Runs while the player
## has the "skyhold" trait. See LightningRules.
##
## A Shocked enemy that is off the ground, held or thrown, is a piece of
## thundercloud: three times a second it strikes the enemy beneath it. At
## most 12 pieces strike at once, and nobody is struck more than three times
## a second. The strikes are side effects: they discharge nobody.
##
##   var sky: SkyholdRule = SkyholdRule.find(self)    null without the Fusion
##   sky.hold_piece(key, place)   call every tick: something else that hangs
##                                there strikes as well (Hanging Stones)
##   sky.room()                   how many more light enemies may be lifted.
##                                40 off the ground at most

const GROUP: String = "skyhold_rule"
const SOURCE: StringName = &"skyhold"
const MOST_PIECES: int = 12
const MOST_ALOFT: int = 40
const MOST_ON_ONE: int = 3
const _GAP_TICKS: int = 20
const _LOWEST: float = 0.8
const _REACH: float = 2.4
## The cloud sits round the middle of a body.
const _PUFF_LIFT: float = 0.9
const _DAMAGE: float = 4.0
const _POWER: float = 5.0
const _OFF_GROUND: int = HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING

## Strikes since the level began.
var strike_count: int = 0

## The tick in which each piece strikes next, by key.
var _next: Dictionary = {}
## Where things that are no enemy hang, by key, and since which tick.
var _held: Dictionary = {}
var _held_ticks: Dictionary = {}
## How often each enemy was struck, by key.
var _struck: Dictionary = {}
var _aloft: int = 0


static func find(node: Node) -> SkyholdRule:
	return node.get_tree().get_first_node_in_group(GROUP) as SkyholdRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func hold_piece(key: int, place: Vector3) -> void:
	_held[key] = place
	_held_ticks[key] = Engine.get_physics_frames()


func room() -> int:
	return maxi(MOST_ALOFT - _aloft, 0)


## `count` enemies were just lifted. They are counted properly in the next
## tick.
func note_lifted(count: int) -> void:
	_aloft += count


func get_piece_count() -> int:
	return _next.size()


func _step(_delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	for key: int in _held.keys():
		if now - int(_held_ticks[key]) > 1:
			_held.erase(key)
			_held_ticks.erase(key)
	var pieces: Dictionary = _find_pieces()
	for key: int in _next.keys():
		if not pieces.has(key):
			_next.erase(key)
	for key: int in pieces:
		if _next.size() >= MOST_PIECES:
			break
		if not _next.has(key):
			_next[key] = now + 2 + _next.size() % 5
	var puffs: StormPuffs = StormPuffs.of(self)
	for key: int in _next:
		puffs.show_at(key, pieces[key] + Vector3.UP * _PUFF_LIFT, 1.5)
		if now >= int(_next[key]):
			_next[key] = now + _GAP_TICKS
			_strike_below(pieces[key], key)
	if _struck.size() > 300:
		_struck.clear()


## Where every body and stone is that could strike, by key.
func _find_pieces() -> Dictionary:
	var agents: HordeAgents = horde.agents
	var shock: ShockRules = horde.status.shock
	var pieces: Dictionary = _held.duplicate()
	_aloft = 0
	for index in agents.count:
		if agents.body_flags[index] & _OFF_GROUND == 0 or agents.healths[index] <= 0.0:
			continue
		if not horde.is_agent_heavy(index):
			_aloft += 1
		var place: Vector3 = agents.positions[index]
		if shock.is_shocked(index) and place.y - horde.nav.height_at(place) > _LOWEST:
			pieces[agents.serials[index]] = place
	return pieces


func _strike_below(from: Vector3, key: int) -> void:
	var foe: Foe = _find_below(from)
	if foe == null:
		return
	strike_count += 1
	var hit: HitInfo = LightningRules.make_hit(player, SOURCE, _DAMAGE, 0.0, _POWER)
	hit.is_secondary = true
	var place: Vector3 = foe.get_position() + Vector3.UP
	foe.strike(hit, Vector3.ZERO)
	LightningBolts.draw(self, from, place, 0.34, 0.2, 0.5)
	LightningFx.sparks(self, place)
	StormPuffs.of(self).light_up(key)
	if strike_count % 4 == 0:
		Sfx.play(&"bolt", -16.0)


## The nearest one that stands on the floor under `from` and may be struck
## again already.
func _find_below(from: Vector3) -> Foe:
	var agents: HordeAgents = horde.agents
	var best: Foe = null
	var best_distance: float = INF
	for index in horde.query_circle(from, _REACH):
		var place: Vector3 = agents.positions[index]
		var distance: float = Vector2(place.x - from.x, place.z - from.z).length()
		if distance >= best_distance or place.y > from.y - 0.5 or agents.body_flags[index] & _OFF_GROUND or not _may_strike(agents.serials[index]):
			continue
		best = Foe.from_swarm(horde, index)
		best_distance = distance
	for enemy in Hits.get_big_enemies(self):
		var distance: float = enemy.get_flat_distance_to(from) - enemy.radius
		if distance <= _REACH and distance < best_distance and _may_strike(-enemy.get_instance_id()):
			best = Foe.from_boss(enemy)
			best_distance = distance
	if best != null:
		_struck.get_or_add(best.get_key(), PerSecond.new(MOST_ON_ONE)).claim()
	return best


func _may_strike(key: int) -> bool:
	var limit: PerSecond = _struck.get(key)
	return limit == null or limit.count() < MOST_ON_ONE
