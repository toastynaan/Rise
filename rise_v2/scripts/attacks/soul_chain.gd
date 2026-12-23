class_name SoulChain
extends Node3D
## One chain of Soul Chains: a tough enemy, the anchor, and its prisoners.
## A share of the damage dealt to any of them reaches all the others a tick
## later, as a side effect that is never shared again.
##
## When the anchor dies, the toughest prisoner becomes the anchor. With
## `can_move` the chain first looks for a tough enemy further off and drags
## the prisoners there, once.
##
## Set the values and add it to the level.

const GROUP: String = "soul_chains"
const _SOURCE: StringName = &"soul_chains"
const _MOVE_REACH: float = 12.0
const _BOSS_SHARE: float = 0.5
## Meters a prisoner is pulled in a tick, by Dead Weight and by a soul.
const _PULL: float = 0.14
const _SOUL_PULL: float = 0.42
const _SOUL_LEASH: float = 1.3
const _DRAG_DOWN: float = 1.0
const _MARK_EVERY: int = 30
const _ICE_EVERY: int = 10
const _LINK_WIDTH: float = 0.2
## Where the shackles sit, at the neck of a body of normal size.
const _NECK: float = 1.56

var anchor: Foe
var most: int = 5
var share: float = 0.33
var seconds: float = 5.0
var reach: float = 5.0
var snaps_left: int = 0
var leash: float = 0.0
var can_move: bool = false
var has_one_fate: bool = false
## Frozen prisoners slow the anchor. See FrozenShackles.
var has_ice: bool = false
## The chain is bolted to the hole of the Devouring Abyss. Null without it.
var bolt: AnchorChain
## Loose Anchor: when the soul of the anchor is knocked out, the shackles
## hold on to it. See OutOfBodyRule.
var is_loose: bool = false
## Chain Gang: those who died in their shackles and got up. Null without it.
var gang: ChainGang
## The shackles as they close.
var hit: HitInfo

var _horde: HordeSim
var _marks: MarkRules
var _prisoners: Array[Foe] = []
var _keys: Dictionary = {}
## Damage suffered since the last tick, by key.
var _suffered: Dictionary = {}
var _is_doomed: bool = false
## What struck each of them last, by key.
var _last_sources: Dictionary = {}
var _tick: int = 0
## The keys of the Frozen prisoners.
var _iced: Dictionary = {}


## The keys of everybody on a chain now.
static func get_bound(source: Node) -> Dictionary:
	var bound: Dictionary = {}
	for node in source.get_tree().get_nodes_in_group(GROUP):
		bound.merge((node as SoulChain)._keys)
	return bound


func get_prisoners() -> Array[Foe]:
	return _prisoners


func _ready() -> void:
	add_to_group(GROUP)
	_horde = HordeSim.find(self)
	_marks = _horde.status.marks
	_marks.damage_listeners.append(_on_damage)
	_marks.boss_damage_listeners.append(_on_boss_damage)
	_marks.executed.connect(_on_executed)
	_horde.status.rift.settlers.append(_hold_close)
	_keys[anchor.get_key()] = true
	for n in most:
		if not _bind_next():
			break
	_marks.mark_foe(anchor)
	anchor.strike(hit, Vector3.ZERO)
	SoulFx.ring(self, anchor.get_position(), 1.6)


func _exit_tree() -> void:
	if bolt != null:
		bolt.release(anchor)
	if gang != null:
		gang.end()
	if not is_instance_valid(_horde) or _horde.status == null:
		return
	_marks.damage_listeners.erase(_on_damage)
	_marks.boss_damage_listeners.erase(_on_boss_damage)
	_marks.executed.disconnect(_on_executed)
	_horde.status.rift.settlers.erase(_hold_close)


## Shackles the enemy nearest to the anchor that no chain holds.
func _bind_next() -> bool:
	var foe: Foe = LightningTargets.nearest(self, anchor.get_position(), reach, get_bound(self))
	if foe == null:
		return false
	_prisoners.append(foe)
	_keys[foe.get_key()] = true
	_marks.mark_foe(foe)
	foe.strike(hit, Vector3.ZERO)
	return true


func _physics_process(delta: float) -> void:
	_tick += 1
	seconds -= delta
	_pass_on()
	if _is_doomed:
		_is_doomed = false
		has_one_fate = false
		_share_fate()
		# These deaths are not damage to share.
		_suffered.clear()
	_drop_dead()
	if not anchor.is_alive() and not _find_anchor():
		queue_free()
		return
	if seconds <= 0.0:
		queue_free()
		return
	if bolt != null and not bolt.is_ready():
		bolt = null
	if bolt != null:
		bolt.step(anchor, _is_tough(anchor))
	if gang != null:
		gang.step(self, anchor, seconds)
	if _tick % _MARK_EVERY == 0:
		_marks.mark_foe(anchor)
		for foe in _prisoners:
			_marks.mark_foe(foe)
	if has_ice and _tick % _ICE_EVERY == 0:
		_weigh()
	_draw()


func _weigh() -> void:
	var iced: Dictionary = FrozenShackles.weigh(self)
	for foe in _prisoners:
		if iced.has(foe.get_key()) and not _iced.has(foe.get_key()):
			FrozenShackles.show_anchor(self, foe, 2.0)
	_iced = iced


func _drop_dead() -> void:
	for n in range(_prisoners.size() - 1, -1, -1):
		if _prisoners[n].is_alive():
			continue
		if gang != null:
			gang.note_death(_prisoners[n].get_position(), _last_sources.get(_prisoners[n].get_key(), &""))
		_keys.erase(_prisoners[n].get_key())
		_prisoners.remove_at(n)
		if snaps_left > 0 and anchor.is_alive() and _bind_next():
			snaps_left -= 1


func _find_anchor() -> bool:
	_keys.erase(anchor.get_key())
	if can_move:
		var next: Foe = LightningTargets.toughest(self, anchor.get_position(), _MOVE_REACH, get_bound(self))
		if next != null:
			can_move = false
			_go_over(next)
			return true
	var best: Foe = null
	for foe in _prisoners:
		if best == null or _get_weight(foe) > _get_weight(best):
			best = foe
	if best == null:
		return false
	_prisoners.erase(best)
	anchor = best
	return true


func _get_weight(foe: Foe) -> float:
	if foe.get_index() == -1:
		return INF
	var weight: float = _horde.agents.healths[foe.get_index()]
	return weight + 1.0e6 if _horde.is_agent_heavy(foe.get_index()) else weight


## Next in Line. The prisoners are dragged to the new one.
func _go_over(next: Foe) -> void:
	anchor = next
	_keys[anchor.get_key()] = true
	var center: Vector3 = anchor.get_position()
	for n in _prisoners.size():
		var index: int = _prisoners[n].get_index()
		if index != -1:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _prisoners.size())
			_horde.status.rift.fold(index, center + way * 1.6, 0.2)
	_marks.mark_foe(anchor)
	anchor.strike(hit, Vector3.ZERO)
	SoulFx.implode(self, center, 3.0)
	SoulFx.ring(self, center, 1.6)
	Sfx.play(&"impact", -6.0)


# --- Sharing ----------------------------------------------------------------

func _on_damage(index: int, dealt: HitInfo, amount: float) -> void:
	var key: int = _horde.agents.serials[index]
	if gang != null and _keys.has(key):
		_last_sources[key] = dealt.source
	if not dealt.is_secondary and _keys.has(key):
		_suffered[key] = float(_suffered.get(key, 0.0)) + amount


func _on_boss_damage(enemy: BigEnemy, dealt: HitInfo, amount: float) -> void:
	var key: int = -enemy.get_instance_id()
	if not dealt.is_secondary and _keys.has(key):
		_suffered[key] = float(_suffered.get(key, 0.0)) + amount


func _pass_on() -> void:
	if _suffered.is_empty():
		return
	var total: float = 0.0
	for key: int in _suffered:
		total += _suffered[key]
	var everybody: Array[Foe] = _prisoners.duplicate()
	everybody.append(anchor)
	for foe in everybody:
		var amount: float = (total - float(_suffered.get(foe.get_key(), 0.0))) * share
		if foe.get_boss() != null:
			amount *= _BOSS_SHARE
		if amount > 0.0 and foe.is_alive():
			foe.strike(_make_side_hit(amount), Vector3.ZERO)
	_suffered.clear()


func _make_side_hit(amount: float) -> HitInfo:
	var side: HitInfo = HitInfo.new()
	side.damage = amount
	side.school = Schools.School.SOUL
	side.source = _SOURCE
	side.is_secondary = true
	return side


func _on_executed(serial: int, _place: Vector3, _source: StringName) -> void:
	if has_one_fate and _keys.has(serial):
		_is_doomed = true


## One Fate. Everybody on the chain dies, and a tough one is bitten.
func _share_fate() -> void:
	var everybody: Array[Foe] = _prisoners.duplicate()
	everybody.append(anchor)
	for foe in everybody:
		if not foe.is_alive() or _marks.bite_foe(foe, _SOURCE):
			continue
		if foe.get_index() != -1 and not _horde.is_agent_heavy(foe.get_index()):
			_marks.kill(foe.get_index(), _SOURCE)
	SoulFx.ring(self, anchor.get_position(), reach)
	SoulFx.flash(self, anchor.get_position(), 7.0)
	Sfx.play(&"judgement", -8.0)


# --- Dead Weight ------------------------------------------------------------

## Runs after everybody has moved.
func _hold_close(_delta: float) -> void:
	if bolt != null and bolt.is_ready():
		_drag_all()
		return
	var is_dragged: bool = _find_loose_soul() != null
	if (leash <= 0.0 and not is_dragged) or not anchor.is_alive():
		return
	var center: Vector3 = _get_hold()
	var length: float = _SOUL_LEASH if is_dragged else leash
	var pull: float = _SOUL_PULL if is_dragged else _PULL
	var agents: HordeAgents = _horde.agents
	for foe in _prisoners:
		var index: int = foe.get_index()
		if index == -1 or _horde.is_agent_heavy(index) or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		var offset: Vector3 = RiftSpots.flat(agents.positions[index] - center)
		var distance: float = offset.length()
		if distance <= length:
			continue
		if is_dragged:
			_horde.bodies.put_down(index, _DRAG_DOWN)
		# Pulled in a little each tick, so that nobody jumps.
		var place: Vector3 = agents.positions[index] - offset / distance * minf(distance - length, pull)
		if _horde.nav.is_walkable_at(place):
			place.y = _horde.nav.height_at(place)
			agents.positions[index] = place


## Anchor Chain: everybody normal is dragged along behind the hole.
func _drag_all() -> void:
	for foe: Foe in _prisoners + [anchor]:
		var index: int = foe.get_index()
		if index != -1 and not _horde.is_agent_heavy(index) and _horde.agents.body_flags[index] & HordeSteering.IN_AIR == 0:
			bolt.drag(_horde, index)


func _is_tough(foe: Foe) -> bool:
	return foe.get_boss() != null or (foe.get_index() != -1 and _horde.is_agent_heavy(foe.get_index()))


## The soul the shackles hold on to, or null.
func _find_loose_soul() -> LooseSoul:
	var rule: OutOfBodyRule = OutOfBodyRule.find(self) if is_loose else null
	return rule.get_soul(anchor.get_key()) if rule != null else null


func _get_hold() -> Vector3:
	var soul: LooseSoul = _find_loose_soul()
	return soul.place if soul != null else anchor.get_position()


func _draw() -> void:
	var threads: SoulThreads = SoulThreads.of(self)
	var from: Vector3 = _get_hold() + Vector3.UP * _NECK * _get_size(anchor)
	if bolt != null and bolt.is_ready():
		var hole: Vector3 = bolt.get_place() + Vector3.DOWN * 0.3
		threads.draw(get_instance_id() * 31 + anchor.get_key(), hole, from, _LINK_WIDTH, true)
		from = hole
	for foe in _prisoners:
		threads.draw(get_instance_id() * 31 + foe.get_key(), from, foe.get_position() + Vector3.UP * _NECK * _get_size(foe), _LINK_WIDTH * (1.7 if _iced.has(foe.get_key()) else 1.0), true)
	if gang != null:
		for summon in gang.gang:
			threads.draw(get_instance_id() * 37 + summon.get_instance_id(), from, summon.position + Vector3.UP * _NECK * summon.size, _LINK_WIDTH, true)


func _get_size(foe: Foe) -> float:
	if foe.get_boss() != null:
		return foe.get_boss().body_scale
	return _horde.enemy_types[_horde.agents.type_ids[foe.get_index()]].body_scale if foe.get_index() != -1 else 1.0
